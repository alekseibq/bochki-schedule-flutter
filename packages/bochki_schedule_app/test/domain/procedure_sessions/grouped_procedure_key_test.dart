import 'package:bochki_schedule_app/src/domain/procedure_sessions/grouped_procedure_participants.dart';
import 'package:bochki_schedule_app/src/domain/procedure_sessions/procedure_session_raw.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('group lookup uses day, start, kind and leader independently', () {
    final session = ProcedureSessionRaw(
      id: '1',
      dayId: '2',
      startTime: '09:00',
      procedureKindId: '3',
      companionId: '4',
      clientId: '5',
    );
    final key = GroupedProcedureKey.fromSession(session);
    final keys = {key};
    final otherClient = session.copyWith(id: '6', clientId: '7');
    expect(keys.contains(GroupedProcedureKey.fromSession(otherClient)), isTrue);
    for (final other in [
      session.copyWith(dayId: '8'),
      session.copyWith(startTime: '09:01'),
      session.copyWith(procedureKindId: '9'),
      session.copyWith(companionId: '10'),
      session.copyWith(clearCompanionId: true),
    ]) {
      expect(keys.contains(GroupedProcedureKey.fromSession(other)), isFalse);
      expect(key.matches(other), isFalse);
    }
  });
}
