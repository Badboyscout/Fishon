# Сервисы локального хранения данных

## Обоснование выбора Hive

Выбран **Hive** вместо SQLite по следующим причинам:

1. **Производительность**: Hive быстрее для простых операций чтения/записи (NoSQL подход)
2. **Простота**: Не требует миграций схемы БД, проще в использовании
3. **Типизация**: Встроенная поддержка типизированных данных Dart
4. **Меньше кода**: Для базовых CRUD операций требуется меньше кода
5. **Офлайн приложение**: Идеально подходит для приложений без бэкенда

## Структура сервисов

### StorageService
Базовый сервис для инициализации и управления хранилищем.

### CompetitionService
CRUD операции для соревнований.

### ParticipantService
CRUD операции для участников.

### FishTypeService
CRUD операции для видов рыб.

### CatchRecordService
CRUD операции для записей уловов.

## Быстрый старт

```dart
// 1. Инициализация при запуске приложения
final storageService = StorageService();
await storageService.init();

// 2. Создание сервисов
final competitionService = CompetitionService(storageService);
final participantService = ParticipantService(storageService);
final fishTypeService = FishTypeService(storageService);
final catchRecordService = CatchRecordService(storageService);

// 3. Инициализация стандартных видов рыб
await fishTypeService.initDefaultFishTypes();
```

## Примеры использования

См. файл `examples.dart` для подробных примеров всех операций.

## API методы

### CompetitionService

- `create(Competition)` - создать соревнование
- `getAll({sortBy})` - получить все соревнования
- `getById(String)` - получить по ID
- `getActive()` - получить активные
- `getFinished()` - получить завершенные
- `update(Competition)` - обновить
- `finish(String)` - завершить соревнование
- `addParticipant(String, String)` - добавить участника
- `removeParticipant(String, String)` - удалить участника
- `delete(String)` - удалить
- `watch()` - поток изменений

### ParticipantService

- `create(Participant)` - создать участника
- `getAll({sortBy})` - получить всех
- `getById(String)` - получить по ID
- `getByIds(List<String>)` - получить по списку ID
- `searchByName(String)` - поиск по имени
- `update(Participant)` - обновить
- `delete(String)` - удалить
- `watch()` - поток изменений

### FishTypeService

- `create(FishType)` - создать вид рыбы
- `createMany(List<FishType>)` - создать несколько
- `initDefaultFishTypes()` - инициализировать стандартные виды
- `getAll({sortBy})` - получить все
- `getById(String)` - получить по ID
- `searchByName(String)` - поиск по названию
- `update(FishType)` - обновить
- `delete(String)` - удалить
- `watch()` - поток изменений

### CatchRecordService

- `create(CatchRecord)` - создать запись улова
- `getAll({sortBy})` - получить все
- `getById(String)` - получить по ID
- `getByParticipant(String)` - получить уловы участника
- `getByCompetition(String)` - получить уловы в соревновании
- `getByParticipantAndCompetition(String, String)` - получить уловы участника в соревновании
- `getByFishType(String)` - получить уловы по виду рыбы
- `getParticipantStats(String, String)` - получить статистику участника
- `update(CatchRecord)` - обновить
- `delete(String)` - удалить
- `deleteByParticipant(String)` - удалить все уловы участника
- `deleteByCompetition(String)` - удалить все уловы в соревновании
- `watch()` - поток изменений
- `watchByCompetition(String)` - поток изменений уловов в соревновании
