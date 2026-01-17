import 'package:hive_flutter/hive_flutter.dart';
import '../models/catch_record.dart';
import 'storage_service.dart';

/// Сервис для работы с записями уловов
/// Предоставляет CRUD операции для управления записями о пойманной рыбе
class CatchRecordService {
  final StorageService _storageService;

  CatchRecordService(this._storageService);

  /// Получить хранилище записей уловов
  Box<CatchRecord> get _box => _storageService.catchRecordsBox;

  // ========== CREATE ==========

  /// Создать новую запись улова
  /// 
  /// [catchRecord] - объект записи улова для сохранения
  /// 
  /// Возвращает созданную запись улова
  Future<CatchRecord> create(CatchRecord catchRecord) async {
    await _box.put(catchRecord.id, catchRecord);
    return catchRecord;
  }

  // ========== READ ==========

  /// Получить все записи уловов
  /// 
  /// [sortBy] - способ сортировки:
  /// - 'date' - по дате улова (новые первые)
  /// - 'quantity' - по количеству (больше первые)
  /// 
  /// Возвращает список всех записей уловов
  Future<List<CatchRecord>> getAll({String sortBy = 'date'}) async {
    final records = _box.values.toList();

    switch (sortBy) {
      case 'quantity':
        records.sort((a, b) => b.quantity.compareTo(a.quantity));
        break;
      case 'date':
      default:
        records.sort((a, b) => b.caughtAt.compareTo(a.caughtAt));
        break;
    }

    return records;
  }

  /// Получить запись улова по ID
  /// 
  /// [id] - идентификатор записи улова
  /// 
  /// Возвращает запись улова или null, если не найдена
  Future<CatchRecord?> getById(String id) async {
    return _box.get(id);
  }

  /// Получить все уловы участника
  /// 
  /// [participantId] - идентификатор участника
  /// 
  /// Возвращает список всех уловов участника, отсортированных по дате
  Future<List<CatchRecord>> getByParticipant(String participantId) async {
    return _box.values
        .where((record) => record.participantId == participantId)
        .toList()
      ..sort((a, b) => b.caughtAt.compareTo(a.caughtAt));
  }

  /// Получить все уловы в соревновании
  /// 
  /// [competitionId] - идентификатор соревнования
  /// 
  /// Возвращает список всех уловов в соревновании, отсортированных по дате
  Future<List<CatchRecord>> getByCompetition(String competitionId) async {
    return _box.values
        .where((record) => record.competitionId == competitionId)
        .toList()
      ..sort((a, b) => b.caughtAt.compareTo(a.caughtAt));
  }

  /// Получить уловы участника в конкретном соревновании
  /// 
  /// [participantId] - идентификатор участника
  /// [competitionId] - идентификатор соревнования
  /// 
  /// Возвращает список уловов участника в соревновании
  Future<List<CatchRecord>> getByParticipantAndCompetition(
    String participantId,
    String competitionId,
  ) async {
    return _box.values
        .where((record) =>
            record.participantId == participantId &&
            record.competitionId == competitionId)
        .toList()
      ..sort((a, b) => b.caughtAt.compareTo(a.caughtAt));
  }

  /// Получить уловы по виду рыбы
  /// 
  /// [fishTypeId] - идентификатор вида рыбы
  /// 
  /// Возвращает список всех уловов данного вида рыбы
  Future<List<CatchRecord>> getByFishType(String fishTypeId) async {
    return _box.values
        .where((record) => record.fishTypeId == fishTypeId)
        .toList()
      ..sort((a, b) => b.caughtAt.compareTo(a.caughtAt));
  }

  /// Получить статистику уловов участника в соревновании
  /// 
  /// [participantId] - идентификатор участника
  /// [competitionId] - идентификатор соревнования
  /// 
  /// Возвращает Map с статистикой:
  /// - 'totalQuantity' - общее количество пойманной рыбы (штук)
  /// - 'totalCatches' - количество уловов
  /// - 'averageQuantity' - среднее количество рыбы за улов
  Future<Map<String, dynamic>> getParticipantStats(
    String participantId,
    String competitionId,
  ) async {
    final catches = await getByParticipantAndCompetition(participantId, competitionId);

    if (catches.isEmpty) {
      return {
        'totalQuantity': 0,
        'totalCatches': 0,
        'averageQuantity': 0.0,
      };
    }

    final totalQuantity = catches.fold<int>(0, (sum, c) => sum + c.quantity);
    final totalCatches = catches.length;
    final averageQuantity = totalQuantity / totalCatches;

    return {
      'totalQuantity': totalQuantity,
      'totalCatches': totalCatches,
      'averageQuantity': averageQuantity,
    };
  }

  // ========== UPDATE ==========

  /// Обновить запись улова
  /// 
  /// [catchRecord] - обновленный объект записи улова
  /// 
  /// Возвращает обновленную запись улова или null, если не найдена
  Future<CatchRecord?> update(CatchRecord catchRecord) async {
    if (!_box.containsKey(catchRecord.id)) {
      return null;
    }
    await _box.put(catchRecord.id, catchRecord);
    return catchRecord;
  }

  // ========== DELETE ==========

  /// Удалить запись улова
  /// 
  /// [id] - идентификатор записи улова
  /// 
  /// Возвращает true, если запись была удалена
  Future<bool> delete(String id) async {
    if (!_box.containsKey(id)) {
      return false;
    }
    await _box.delete(id);
    return true;
  }

  /// Удалить все уловы участника
  /// 
  /// [participantId] - идентификатор участника
  /// 
  /// Возвращает количество удаленных записей
  Future<int> deleteByParticipant(String participantId) async {
    final records = await getByParticipant(participantId);
    for (final record in records) {
      await _box.delete(record.id);
    }
    return records.length;
  }

  /// Удалить все уловы в соревновании
  /// 
  /// [competitionId] - идентификатор соревнования
  /// 
  /// Возвращает количество удаленных записей
  Future<int> deleteByCompetition(String competitionId) async {
    final records = await getByCompetition(competitionId);
    for (final record in records) {
      await _box.delete(record.id);
    }
    return records.length;
  }

  /// Удалить все записи уловов
  /// 
  /// ВНИМАНИЕ: Удаляет все данные об уловах!
  Future<void> deleteAll() async {
    await _box.clear();
  }

  // ========== STREAM ==========

  /// Получить поток изменений записей уловов
  /// 
  /// Полезно для автоматического обновления UI при изменении данных
  Stream<BoxEvent> watch() {
    return _box.watch();
  }

  /// Получить поток изменений конкретной записи улова
  /// 
  /// [id] - идентификатор записи улова
  Stream<BoxEvent> watchById(String id) {
    return _box.watch(key: id);
  }

  /// Получить поток изменений уловов в соревновании
  /// 
  /// [competitionId] - идентификатор соревнования
  /// 
  /// Возвращает поток, который эмитит события при изменении уловов в соревновании
  Stream<List<CatchRecord>> watchByCompetition(String competitionId) async* {
    yield await getByCompetition(competitionId);
    await for (final event in _box.watch()) {
      yield await getByCompetition(competitionId);
    }
  }
}
