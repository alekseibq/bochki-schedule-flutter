import '../../domain/workdays/create_workday_from_source_use_case.dart';
import '../../domain/workdays/workday.dart';
import '../../domain/workdays/workdays_validation_exception.dart';
import 'workdays_operations.dart';

typedef WorkdaysIpcInvoker = Future<Object?> Function(
    String method, Object? arguments);

final class IpcWorkdaysOperations implements WorkdaysOperations {
  const IpcWorkdaysOperations(this._invoke);
  final WorkdaysIpcInvoker _invoke;

  @override
  Future<List<Workday>> list() async {
    final snapshot = Map<String, dynamic>.from(
      await _invoke('directorySnapshot', 'workdays') as Map,
    );
    return (snapshot['entries'] as List)
        .map((value) => _fromMap(Map<String, dynamic>.from(value as Map)))
        .toList(growable: false);
  }

  @override
  Future<WorkdayCopyPreview> prepareCopy(Workday day, String sourceId) async {
    final result =
        await _mutate('prepareCopy', id: sourceId, entry: _toMap(day));
    return WorkdayCopyPreview(
        result['token'] as int,
        _fromMap(Map<String, dynamic>.from(result['source'] as Map)),
        result['count'] as int,
        (result['problems'] as List).cast<String>());
  }

  @override
  Future<Workday> applyCopy(int token) async =>
      _fromMap(await _mutate('applyCopy', entry: {'token': token}));
  @override
  Future<Workday> create(Workday value) async {
    return _fromMap(await _mutate('create', entry: _toMap(value)));
  }

  @override
  Future<Workday> update(Workday value) async {
    return _fromMap(
        await _mutate('update', id: value.id, entry: _toMap(value)));
  }

  @override
  Future<int> countReferences(String id) async =>
      await _invoke('workdayReferences', id) as int? ?? 0;

  @override
  Future<void> delete(String id) async {
    await _mutate('delete', id: id);
  }

  @override
  Future<List<double>> loadColumnWidths() async {
    final snapshot = Map<String, dynamic>.from(
      await _invoke('directorySnapshot', 'workdays') as Map,
    );
    return (snapshot['workdaysColumnWidths'] as List? ?? const [])
        .whereType<num>()
        .map((value) => value.toDouble())
        .toList(growable: false);
  }

  @override
  Future<void> saveColumnWidths(List<double> widths) =>
      _invoke('updateWorkdaysColumnWidths', widths);

  Future<Map<String, dynamic>> _mutate(String action,
      {String? id, Map<String, dynamic>? entry}) async {
    final result = Map<String, dynamic>.from(await _invoke('directoryMutate', {
      'directory': 'workdays',
      'action': action,
      if (id != null) 'id': id,
      'entry': entry ?? const <String, dynamic>{},
    }) as Map);
    if (result['ok'] != true) {
      if (result['validation'] == true) {
        throw WorkdaysValidationException(result['error'] as String);
      }
      throw WorkdaysOperationException(
        result['error'] as String? ?? 'Не удалось сохранить изменения.',
        result['stackTrace'] as String?,
      );
    }
    return Map<String, dynamic>.from(result['entry'] as Map? ?? const {});
  }

  Workday _fromMap(Map<String, dynamic> map) => Workday(
        id: map['id'] as String,
        name: map['name'] as String,
        calendarDate: DateTime.parse(map['date'] as String),
      );
  Map<String, dynamic> _toMap(Workday value) => {
        'name': value.name,
        'date': value.calendarDate.toIso8601String().substring(0, 10),
      };
}
