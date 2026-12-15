import '../../app_services.dart';
import '../../domain/humans/human.dart';
import '../../domain/procedure_sessions/procedure_session_raw.dart';

final class DayPermutationsSnapshot {
  const DayPermutationsSnapshot(
      {required this.dayName, required this.humans, required this.widths});
  final String dayName;
  final List<Human> humans;
  final List<double> widths;
}

abstract interface class DayPermutationsOperations {
  Future<DayPermutationsSnapshot> load(String dayId);
  Future<List<String>> preview(String dayId, Map<String, String> participants,
      Map<String, String> trainers);
  Future<void> apply();
  Future<void> flush();
  Future<void> saveWidths(List<double> widths);
}

/// The prepared batch is held in the main engine, not sent back from the UI.
final class DirectDayPermutationsOperations
    implements DayPermutationsOperations {
  DirectDayPermutationsOperations(this.services);
  final AppServices services;
  List<ProcedureSessionRaw>? _prepared;
  String? _dayId;
  Map<String, String>? _participants;
  Map<String, String>? _trainers;
  List<String>? _conflicts;

  @override
  Future<DayPermutationsSnapshot> load(String dayId) async {
    final day = (await services.listWorkdaysUseCase.execute())
        .firstWhere((d) => d.id == dayId);
    return DayPermutationsSnapshot(
        dayName: day.name,
        humans: await services.listHumansUseCase.execute(),
        widths:
            services.uiSettingsRepository.settings.dayPermutationsColumnWidths);
  }

  @override
  Future<List<String>> preview(String dayId, Map<String, String> participants,
      Map<String, String> trainers) async {
    _prepared = null;
    final changes = await services.dayPermutationsUseCase!
        .prepare(dayId: dayId, participants: participants, trainers: trainers);
    final conflicts =
        await services.dayPermutationConflictsUseCase!.execute(dayId, changes);
    _prepared = changes;
    _dayId = dayId;
    _participants = Map.of(participants);
    _trainers = Map.of(trainers);
    _conflicts = List.of(conflicts);
    return conflicts;
  }

  @override
  Future<void> apply() async {
    final changes = _prepared;
    if (changes == null) throw StateError('Перестановки не подготовлены.');
    final current = await services.dayPermutationsUseCase!.prepare(
        dayId: _dayId!, participants: _participants!, trainers: _trainers!);
    final conflicts = await services.dayPermutationConflictsUseCase!
        .execute(_dayId!, current);
    String fingerprint(List<ProcedureSessionRaw> values) => (values
            .map((s) => [
                  s.id,
                  s.dayId,
                  s.clientId,
                  s.companionId,
                  s.startTime,
                  s.procedureKindId
                ].join('|'))
            .toList()
          ..sort())
        .join('\n');
    if (fingerprint(current) != fingerprint(changes) ||
        conflicts.join('\n') != _conflicts!.join('\n')) {
      _prepared = null;
      throw StateError('Расписание изменилось. Повторите сохранение.');
    }
    await services.dayPermutationsUseCase!.apply(current);
    _prepared = null;
  }

  @override
  Future<void> flush() => services.flushPending();
  @override
  Future<void> saveWidths(List<double> widths) => services.uiSettingsRepository
      .update(services.uiSettingsRepository.settings
          .copyWith(dayPermutationsColumnWidths: widths));
}

final class IpcDayPermutationsOperations implements DayPermutationsOperations {
  IpcDayPermutationsOperations(this.invoke);
  final Future<Object?> Function(String, Object?) invoke;
  @override
  Future<DayPermutationsSnapshot> load(String dayId) async {
    final data = Map<String, dynamic>.from(
        await invoke('dayPermutationsLoad', dayId) as Map);
    return DayPermutationsSnapshot(
        dayName: data['dayName'] as String,
        humans: (data['humans'] as List).map((value) {
          final m = Map<String, dynamic>.from(value as Map);
          return Human(
              id: m['id'] as String,
              name: m['name'] as String,
              isAssistant: m['isAssistant'] as bool);
        }).toList(),
        widths: (data['widths'] as List)
            .whereType<num>()
            .map((v) => v.toDouble())
            .toList());
  }

  @override
  Future<List<String>> preview(String dayId, Map<String, String> participants,
          Map<String, String> trainers) async =>
      (await invoke('dayPermutationsPreview', {
        'dayId': dayId,
        'participants': participants,
        'trainers': trainers
      }) as List)
          .cast<String>();
  @override
  Future<void> apply() async {
    await invoke('dayPermutationsApply', null);
  }

  @override
  Future<void> flush() async {
    await invoke('dayPermutationsFlush', null);
  }

  @override
  Future<void> saveWidths(List<double> widths) async {
    await invoke('dayPermutationsWidths', widths);
  }
}
