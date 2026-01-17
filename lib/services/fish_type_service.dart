import 'package:hive_flutter/hive_flutter.dart';
import '../models/fish_type.dart';
import 'storage_service.dart';

/// Сервис для работы с видами рыб
/// Предоставляет CRUD операции для управления справочником видов рыб
class FishTypeService {
  final StorageService _storageService;

  FishTypeService(this._storageService);

  /// Получить хранилище видов рыб
  Box<FishType> get _box => _storageService.fishTypesBox;

  // ========== CREATE ==========

  /// Создать новый вид рыбы
  /// 
  /// [fishType] - объект вида рыбы для сохранения
  /// 
  /// Возвращает созданный вид рыбы
  Future<FishType> create(FishType fishType) async {
    await _box.put(fishType.id, fishType);
    return fishType;
  }

  /// Создать несколько видов рыб сразу
  /// 
  /// [fishTypes] - список видов рыб для сохранения
  /// 
  /// Возвращает список созданных видов рыб
  Future<List<FishType>> createMany(List<FishType> fishTypes) async {
    final Map<String, FishType> map = {};
    for (final fishType in fishTypes) {
      map[fishType.id] = fishType;
    }
    await _box.putAll(map);
    return fishTypes;
  }

  /// Инициализировать стандартные виды рыб
  /// 
  /// Создает базовый набор популярных видов рыб с очками
  /// 
  /// Возвращает список созданных видов рыб
  Future<List<FishType>> initDefaultFishTypes() async {
    final defaultFishTypes = [
      FishType(
        id: 'fish_1',
        name: 'Окунь',
        pointsPerPiece: 5,
        createdAt: DateTime.now(),
      ),
      FishType(
        id: 'fish_2',
        name: 'Щука',
        pointsPerPiece: 10,
        createdAt: DateTime.now(),
      ),
      FishType(
        id: 'fish_3',
        name: 'Лещ',
        pointsPerPiece: 8,
        createdAt: DateTime.now(),
      ),
      FishType(
        id: 'fish_4',
        name: 'Карась',
        pointsPerPiece: 3,
        createdAt: DateTime.now(),
      ),
      FishType(
        id: 'fish_5',
        name: 'Плотва',
        pointsPerPiece: 4,
        createdAt: DateTime.now(),
      ),
      FishType(
        id: 'fish_6',
        name: 'Судак',
        pointsPerPiece: 12,
        createdAt: DateTime.now(),
      ),
      FishType(
        id: 'fish_7',
        name: 'Карп',
        pointsPerPiece: 9,
        createdAt: DateTime.now(),
      ),
      FishType(
        id: 'fish_8',
        name: 'Сом',
        pointsPerPiece: 15,
        createdAt: DateTime.now(),
      ),
    ];

    return await createMany(defaultFishTypes);
  }

  // ========== READ ==========

  /// Получить все виды рыб
  /// 
  /// [sortBy] - способ сортировки:
  /// - 'name' - по названию (алфавитно)
  /// - 'points' - по очкам за штуку (больше первые)
  /// - 'date' - по дате создания
  /// 
  /// Возвращает список всех видов рыб
  Future<List<FishType>> getAll({String sortBy = 'name'}) async {
    final fishTypes = _box.values.toList();

    switch (sortBy) {
      case 'points':
        fishTypes.sort((a, b) => b.pointsPerPiece.compareTo(a.pointsPerPiece));
        break;
      case 'date':
        fishTypes.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case 'name':
      default:
        fishTypes.sort((a, b) => a.name.compareTo(b.name));
        break;
    }

    return fishTypes;
  }

  /// Получить вид рыбы по ID
  /// 
  /// [id] - идентификатор вида рыбы
  /// 
  /// Возвращает вид рыбы или null, если не найден
  Future<FishType?> getById(String id) async {
    return _box.get(id);
  }

  /// Найти виды рыб по названию
  /// 
  /// [query] - поисковый запрос
  /// 
  /// Возвращает список видов рыб, чьи названия содержат запрос
  Future<List<FishType>> searchByName(String query) async {
    final lowerQuery = query.toLowerCase();
    return _box.values
        .where((fishType) => fishType.name.toLowerCase().contains(lowerQuery))
        .toList();
  }

  // ========== UPDATE ==========

  /// Обновить вид рыбы
  /// 
  /// [fishType] - обновленный объект вида рыбы
  /// 
  /// Возвращает обновленный вид рыбы или null, если не найден
  Future<FishType?> update(FishType fishType) async {
    if (!_box.containsKey(fishType.id)) {
      return null;
    }
    await _box.put(fishType.id, fishType);
    return fishType;
  }

  // ========== DELETE ==========

  /// Удалить вид рыбы
  /// 
  /// [id] - идентификатор вида рыбы
  /// 
  /// Возвращает true, если вид рыбы был удален
  Future<bool> delete(String id) async {
    if (!_box.containsKey(id)) {
      return false;
    }
    await _box.delete(id);
    return true;
  }

  /// Удалить все виды рыб
  /// 
  /// ВНИМАНИЕ: Удаляет все данные о видах рыб!
  Future<void> deleteAll() async {
    await _box.clear();
  }

  // ========== STREAM ==========

  /// Получить поток изменений видов рыб
  /// 
  /// Полезно для автоматического обновления UI при изменении данных
  Stream<BoxEvent> watch() {
    return _box.watch();
  }

  /// Получить поток изменений конкретного вида рыбы
  /// 
  /// [id] - идентификатор вида рыбы
  Stream<BoxEvent> watchById(String id) {
    return _box.watch(key: id);
  }
}
