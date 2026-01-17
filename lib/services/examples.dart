/// Примеры использования сервисов хранения данных
/// 
/// Этот файл содержит примеры кода для работы с локальным хранилищем
/// Используйте эти примеры как справочник при разработке

import 'package:fishon/models/models_export.dart';
import 'package:fishon/services/services_export.dart';

// ========== ПРИМЕР 1: Инициализация хранилища ==========

/// Пример инициализации хранилища при запуске приложения
Future<void> exampleInitStorage() async {
  // Создаем сервис хранилища
  final storageService = StorageService();

  // Инициализируем хранилище (вызывать один раз при старте приложения)
  await storageService.init();

  // Создаем сервисы для работы с данными
  final competitionService = CompetitionService(storageService);
  final participantService = ParticipantService(storageService);
  final fishTypeService = FishTypeService(storageService);
  final catchRecordService = CatchRecordService(storageService);

  // Инициализируем стандартные виды рыб (если еще не созданы)
  final existingFishTypes = await fishTypeService.getAll();
  if (existingFishTypes.isEmpty) {
    await fishTypeService.initDefaultFishTypes();
  }
}

// ========== ПРИМЕР 2: Создание соревнования ==========

/// Пример создания нового соревнования
Future<Competition> exampleCreateCompetition() async {
  final storageService = StorageService();
  await storageService.init();
  final competitionService = CompetitionService(storageService);

  // Создаем новое соревнование
  final competition = Competition(
    id: DateTime.now().millisecondsSinceEpoch.toString(),
    name: 'Рыбалка на озере',
    description: 'Ежегодное соревнование на озере Байкал',
    startDate: DateTime.now(),
    isActive: true,
    location: 'Озеро Байкал',
    createdAt: DateTime.now(),
  );

  // Сохраняем в хранилище
  final created = await competitionService.create(competition);
  return created;
}

// ========== ПРИМЕР 3: Добавление участников ==========

/// Пример создания участников и добавления их в соревнование
Future<void> exampleAddParticipants() async {
  final storageService = StorageService();
  await storageService.init();
  final competitionService = CompetitionService(storageService);
  final participantService = ParticipantService(storageService);

  // Создаем участников
  final participant1 = Participant(
    id: 'participant_1',
    name: 'Иван',
    surname: 'Иванов',
    createdAt: DateTime.now(),
  );

  final participant2 = Participant(
    id: 'participant_2',
    name: 'Петр',
    surname: 'Петров',
    createdAt: DateTime.now(),
  );

  // Сохраняем участников
  await participantService.create(participant1);
  await participantService.create(participant2);

  // Добавляем участников в соревнование
  final competitionId = 'competition_1';
  await competitionService.addParticipant(competitionId, participant1.id);
  await competitionService.addParticipant(competitionId, participant2.id);
}

// ========== ПРИМЕР 4: Добавление улова ==========

/// Пример создания записи о пойманной рыбе
Future<void> exampleAddCatch() async {
  final storageService = StorageService();
  await storageService.init();
  final catchRecordService = CatchRecordService(storageService);
  final fishTypeService = FishTypeService(storageService);

  // Получаем вид рыбы (например, Окунь)
  final fishTypes = await fishTypeService.searchByName('Окунь');
  if (fishTypes.isEmpty) return;

  final okuenFishType = fishTypes.first;

  // Создаем запись улова
  final catchRecord = CatchRecord(
    id: DateTime.now().millisecondsSinceEpoch.toString(),
    participantId: 'participant_1',
    fishTypeId: okuenFishType.id,
    weight: 500.0, // 500 грамм
    caughtAt: DateTime.now(),
    notes: 'Пойман на воблер',
    competitionId: 'competition_1',
  );

  // Сохраняем улов
  await catchRecordService.create(catchRecord);
}

// ========== ПРИМЕР 5: Получение всех данных ==========

/// Пример получения всех данных для отображения
Future<void> exampleGetAllData() async {
  final storageService = StorageService();
  await storageService.init();

  final competitionService = CompetitionService(storageService);
  final participantService = ParticipantService(storageService);
  final catchRecordService = CatchRecordService(storageService);

  // Получаем все активные соревнования
  final activeCompetitions = await competitionService.getActive();

  // Для каждого соревнования получаем участников и уловы
  for (final competition in activeCompetitions) {
    // Получаем участников соревнования
    final participants = await participantService.getByIds(competition.participantIds);

    // Получаем все уловы в соревновании
    final catches = await catchRecordService.getByCompetition(competition.id);

    print('Соревнование: ${competition.name}');
    print('Участников: ${participants.length}');
    print('Уловов: ${catches.length}');
  }
}

// ========== ПРИМЕР 6: Подсчет очков участника ==========

/// Пример подсчета очков участника в соревновании
Future<int> exampleCalculateParticipantScore(
  String participantId,
  String competitionId,
) async {
  final storageService = StorageService();
  await storageService.init();

  final catchRecordService = CatchRecordService(storageService);
  final fishTypeService = FishTypeService(storageService);

  // Получаем все уловы участника в соревновании
  final catches = await catchRecordService.getByParticipantAndCompetition(
    participantId,
    competitionId,
  );

  int totalPoints = 0;

  // Для каждого улова получаем вид рыбы и считаем очки
  for (final catchRecord in catches) {
    final fishType = await fishTypeService.getById(catchRecord.fishTypeId);
    if (fishType != null) {
      // Очки = количество * очки за штуку
      totalPoints += catchRecord.quantity * fishType.pointsPerPiece;
    }
  }

  return totalPoints;
}

// ========== ПРИМЕР 7: Использование Stream для обновления UI ==========

/// Пример использования Stream для автоматического обновления UI
void exampleWatchCompetitions() {
  final storageService = StorageService();
  final competitionService = CompetitionService(storageService);

  // Подписываемся на изменения соревнований
  competitionService.watch().listen((event) {
    print('Соревнование изменено: ${event.key}');
    // Здесь можно обновить UI
  });
}

// ========== ПРИМЕР 8: Удаление данных ==========

/// Пример удаления соревнования и связанных данных
Future<void> exampleDeleteCompetition(String competitionId) async {
  final storageService = StorageService();
  await storageService.init();

  final competitionService = CompetitionService(storageService);
  final catchRecordService = CatchRecordService(storageService);

  // Удаляем все уловы в соревновании
  await catchRecordService.deleteByCompetition(competitionId);

  // Удаляем само соревнование
  await competitionService.delete(competitionId);
}

// ========== ПРИМЕР 9: Поиск данных ==========

/// Пример поиска участников и видов рыб
Future<void> exampleSearch() async {
  final storageService = StorageService();
  await storageService.init();

  final participantService = ParticipantService(storageService);
  final fishTypeService = FishTypeService(storageService);

  // Поиск участников по имени
  final participants = await participantService.searchByName('Иван');
  print('Найдено участников: ${participants.length}');

  // Поиск видов рыб
  final fishTypes = await fishTypeService.searchByName('Окунь');
  print('Найдено видов рыб: ${fishTypes.length}');
}

// ========== ПРИМЕР 10: Получение статистики ==========

/// Пример получения статистики участника
Future<void> exampleGetStats(String participantId, String competitionId) async {
  final storageService = StorageService();
  await storageService.init();

  final catchRecordService = CatchRecordService(storageService);

  // Получаем статистику
  final stats = await catchRecordService.getParticipantStats(
    participantId,
    competitionId,
  );

  print('Общий вес: ${stats['totalWeight']} г');
  print('Количество уловов: ${stats['totalCatches']}');
  print('Средний вес: ${stats['averageWeight']} г');
}
