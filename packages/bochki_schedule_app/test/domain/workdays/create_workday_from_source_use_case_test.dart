import 'package:bochki_schedule_app/bochki_schedule_app.dart';
import 'package:flutter_test/flutter_test.dart';

import '../procedure_sessions/day_permutation_conflicts_use_case_test.dart'
    show makeCase;
import '../procedure_sessions/day_permutations_use_case_test.dart'
    show DaysFake, SessionsFake;

class _Writer implements WorkdayCopyRepository {
  List<ProcedureSessionRaw>? copied;
  @override
  Workday createWithSessions(Workday day, List<ProcedureSessionRaw> sessions) {
    copied = sessions;
    return day.copyWith(id: '99');
  }
}

void main() {
  final day =
      Workday(id: 'new', name: 'Копия', calendarDate: DateTime(2026, 1, 2));
  late SessionsFake repo;
  late _Writer writer;
  late CreateWorkdayFromSourceUseCase copy;
  setUp(() {
    repo = SessionsFake();
    final fixtures = makeCase(repo);
    writer = _Writer();
    copy = CreateWorkdayFromSourceUseCase(
        ListWorkdaysUseCase(DaysFake()),
        ListProcedureSessionsWithConflictsUseCase(
            listRichProcedureSessionsUseCase: fixtures.sessions,
            getProgramSettingsUseCase: fixtures.settings),
        writer);
  });

  test('clean source excludes other days and applies only once', () async {
    final preview = await copy.prepare(day, '10');
    expect(preview.needsConfirmation, isFalse);
    expect(preview.count, 2);
    expect(writer.copied, isNull);
    await copy.apply(preview.token);
    expect(writer.copied!.map((s) => s.id), ['21', '22']);
    await expectLater(
        copy.apply(preview.token), throwsA(isA<WorkdaysValidationException>()));
  });

  test(
      'reports existing conflicts, missing assignments and self accompaniment in time order',
      () async {
    final first = repo.entries.first;
    repo.entries.addAll([
      first.copyWith(id: '30', companionId: '4'),
      first.copyWith(
          id: '31',
          startTime: '00:01',
          clearClientId: true,
          clearCompanionId: true),
      first.copyWith(
          id: '32', startTime: '13:00', clientId: '3', companionId: '3'),
      first.copyWith(
          id: '33', startTime: '14:00', clientId: '88', companionId: '89'),
    ]);
    final preview = await copy.prepare(day, '10');
    expect(preview.problems.first, startsWith('00:01'));
    final text = preview.problems.join('\n');
    for (final reason in [
      'раньше минимального',
      'Не назначен участник',
      'Не назначен сопровождающий',
      'занят с',
      'сопровождает себя',
      'Участник не найден',
      'Сопровождающий не найден'
    ]) {
      expect(text, contains(reason));
    }
    await copy.apply(preview.token);
    expect(writer.copied, hasLength(6));
  });

  test('empty source needs confirmation and stale previews never write',
      () async {
    final before = await copy.prepare(day, '10');
    repo.entries[0] = repo.entries[0].copyWith(startTime: '09:45');
    await expectLater(
        copy.apply(before.token), throwsA(isA<WorkdaysValidationException>()));
    repo.entries.clear();
    final empty = await copy.prepare(day, '10');
    expect(empty.needsConfirmation, isTrue);
    expect(empty.count, 0);
    expect(writer.copied, isNull);
    await copy.apply(empty.token);
    expect(writer.copied, isEmpty);
  });

  test('rejects missing source and duplicate name before writing', () async {
    await expectLater(
        copy.prepare(day, '404'), throwsA(isA<WorkdaysValidationException>()));
    await expectLater(copy.prepare(day.copyWith(name: 'День'), '10'),
        throwsA(isA<WorkdaysValidationException>()));
    expect(writer.copied, isNull);
  });
}
