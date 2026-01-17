import 'package:hive_flutter/hive_flutter.dart';
import '../models/competition_v2.dart';
import 'storage_service.dart';

/// Сервис для работы с соревнованиями
/// Предоставляет CRUD операции для управления соревнованиями
class CompetitionService {
  final StorageService _storageService;

  CompetitionService(this._storageService);

  /// Получить хранилище соревнований
  Box<Competition> get _box => _storageService.competitionsBox;

  // ========== CREATE ==========

  /// Создать новое соревнование
  /// 
  /// [competition] - объект соревнования для сохранения
  /// 
  /// Возвращает созданное соревнование
  Future<Competition> create(Competition competition) async {
    await _box.put(competition.id, competition);
    return competition;
  }

  // ========== READ ==========

  /// Получить все соревнования
  /// 
  /// [sortBy] - способ сортировки:
  /// - 'date' - по дате создания (новые первые)
  /// - 'name' - по названию (алфавитно)
  /// - 'startDate' - по дате начала
  /// 
  /// Возвращает список всех соревнований
  Future<List<Competition>> getAll({String sortBy = 'date'}) async {
    final competitions = _box.values.toList();

    switch (sortBy) {
      case 'name':
        competitions.sort((a, b) => a.name.compareTo(b.name));
        break;
      case 'startDate':
        competitions.sort((a, b) => b.startDate.compareTo(a.startDate));
        break;
      case 'date':
      default:
        competitions.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
    }

    return competitions;
  }

  /// Получить соревнование по ID
  /// 
  /// [id] - идентификатор соревнования
  /// 
  /// Возвращает соревнование или null, если не найдено
  Future<Competition?> getById(String id) async {
    return _box.get(id);
  }

  /// Получить активные соревнования
  /// 
  /// Возвращает список соревнований со статусом isActive = true
  Future<List<Competition>> getActive() async {
    return _box.values
        .where((competition) => competition.isActive)
        .toList()
      ..sort((a, b) => b.startDate.compareTo(a.startDate));
  }

  /// Получить завершенные соревнования
  /// 
  /// Возвращает список соревнований со статусом isActive = false
  Future<List<Competition>> getFinished() async {
    return _box.values
        .where((competition) => !competition.isActive)
        .toList()
      ..sort((a, b) => (b.endDate ?? b.startDate).compareTo(a.endDate ?? a.startDate));
  }

  // ========== UPDATE ==========

  /// Обновить соревнование
  /// 
  /// [competition] - обновленный объект соревнования
  /// 
  /// Возвращает обновленное соревнование или null, если не найдено
  Future<Competition?> update(Competition competition) async {
    if (!_box.containsKey(competition.id)) {
      return null;
    }
    await _box.put(competition.id, competition);
    return competition;
  }

  /// Завершить соревнование
  /// 
  /// [id] - идентификатор соревнования
  /// 
  /// Устанавливает isActive = false и endDate = текущая дата
  Future<bool> finish(String id) async {
    final competition = await getById(id);
    if (competition == null) return false;

    final updated = competition.copyWith(
      isActive: false,
      endDate: DateTime.now(),
    );
    await update(updated);
    return true;
  }

  /// Добавить участника в соревнование
  /// 
  /// [competitionId] - ID соревнования
  /// [participantId] - ID участника
  /// 
  /// Возвращает true, если операция успешна
  Future<bool> addParticipant(String competitionId, String participantId) async {
    final competition = await getById(competitionId);
    if (competition == null) return false;

    if (competition.participantIds.contains(participantId)) {
      return false; // Участник уже добавлен
    }

    final updated = competition.copyWith(
      participantIds: [...competition.participantIds, participantId],
    );
    await update(updated);
    return true;
  }

  /// Удалить участника из соревнования
  /// 
  /// [competitionId] - ID соревнования
  /// [participantId] - ID участника
  /// 
  /// Возвращает true, если операция успешна
  Future<bool> removeParticipant(String competitionId, String participantId) async {
    final competition = await getById(competitionId);
    if (competition == null) return false;

    final updated = competition.copyWith(
      participantIds: competition.participantIds.where((id) => id != participantId).toList(),
    );
    await update(updated);
    return true;
  }

  // ========== DELETE ==========

  /// Удалить соревнование
  /// 
  /// [id] - идентификатор соревнования
  /// 
  /// Возвращает true, если соревнование было удалено
  Future<bool> delete(String id) async {
    if (!_box.containsKey(id)) {
      return false;
    }
    await _box.delete(id);
    return true;
  }

  /// Удалить все соревнования
  /// 
  /// ВНИМАНИЕ: Удаляет все данные о соревнованиях!
  Future<void> deleteAll() async {
    await _box.clear();
  }

  // ========== STREAM ==========

  /// Получить поток изменений соревнований
  /// 
  /// Полезно для автоматического обновления UI при изменении данных
  Stream<BoxEvent> watch() {
    return _box.watch();
  }

  /// Получить поток изменений конкретного соревнования
  /// 
  /// [id] - идентификатор соревнования
  Stream<BoxEvent> watchById(String id) {
    return _box.watch(key: id);
  }
}
