import 'package:hive_flutter/hive_flutter.dart';
import '../models/participant_v2.dart';
import 'storage_service.dart';

/// Сервис для работы с участниками
/// Предоставляет CRUD операции для управления участниками
class ParticipantService {
  final StorageService _storageService;

  ParticipantService(this._storageService);

  /// Получить хранилище участников
  Box<Participant> get _box => _storageService.participantsBox;

  // ========== CREATE ==========

  /// Создать нового участника
  /// 
  /// [participant] - объект участника для сохранения
  /// 
  /// Возвращает созданного участника
  Future<Participant> create(Participant participant) async {
    await _box.put(participant.id, participant);
    return participant;
  }

  // ========== READ ==========

  /// Получить всех участников
  /// 
  /// [sortBy] - способ сортировки:
  /// - 'name' - по имени (алфавитно)
  /// - 'date' - по дате создания (новые первые)
  /// 
  /// Возвращает список всех участников
  Future<List<Participant>> getAll({String sortBy = 'name'}) async {
    final participants = _box.values.toList();

    switch (sortBy) {
      case 'date':
        participants.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case 'name':
      default:
        participants.sort((a, b) => a.fullName.compareTo(b.fullName));
        break;
    }

    return participants;
  }

  /// Получить участника по ID
  /// 
  /// [id] - идентификатор участника
  /// 
  /// Возвращает участника или null, если не найден
  Future<Participant?> getById(String id) async {
    return _box.get(id);
  }

  /// Получить участников по списку ID
  /// 
  /// [ids] - список идентификаторов участников
  /// 
  /// Возвращает список участников (только существующие)
  Future<List<Participant>> getByIds(List<String> ids) async {
    final participants = <Participant>[];
    for (final id in ids) {
      final participant = await getById(id);
      if (participant != null) {
        participants.add(participant);
      }
    }
    return participants;
  }

  /// Найти участников по имени
  /// 
  /// [query] - поисковый запрос (поиск по имени и фамилии)
  /// 
  /// Возвращает список участников, чьи имена содержат запрос
  Future<List<Participant>> searchByName(String query) async {
    final lowerQuery = query.toLowerCase();
    return _box.values
        .where((participant) =>
            participant.name.toLowerCase().contains(lowerQuery) ||
            (participant.surname?.toLowerCase().contains(lowerQuery) ?? false))
        .toList();
  }

  // ========== UPDATE ==========

  /// Обновить участника
  /// 
  /// [participant] - обновленный объект участника
  /// 
  /// Возвращает обновленного участника или null, если не найден
  Future<Participant?> update(Participant participant) async {
    if (!_box.containsKey(participant.id)) {
      return null;
    }
    await _box.put(participant.id, participant);
    return participant;
  }

  // ========== DELETE ==========

  /// Удалить участника
  /// 
  /// [id] - идентификатор участника
  /// 
  /// Возвращает true, если участник был удален
  Future<bool> delete(String id) async {
    if (!_box.containsKey(id)) {
      return false;
    }
    await _box.delete(id);
    return true;
  }

  /// Удалить всех участников
  /// 
  /// ВНИМАНИЕ: Удаляет все данные об участниках!
  Future<void> deleteAll() async {
    await _box.clear();
  }

  // ========== STREAM ==========

  /// Получить поток изменений участников
  /// 
  /// Полезно для автоматического обновления UI при изменении данных
  Stream<BoxEvent> watch() {
    return _box.watch();
  }

  /// Получить поток изменений конкретного участника
  /// 
  /// [id] - идентификатор участника
  Stream<BoxEvent> watchById(String id) {
    return _box.watch(key: id);
  }
}
