import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/competition_v2.dart';
import '../models/participant_v2.dart';
import '../models/fish_type.dart';
import '../models/catch_record.dart';

/// Сервис для управления локальным хранилищем данных
/// Использует Hive для быстрого и эффективного хранения
/// 
/// Обоснование выбора Hive над SQLite:
/// 1. Быстрее для простых операций чтения/записи (NoSQL)
/// 2. Не требует миграций схемы БД
/// 3. Проще в использовании для офлайн приложений
/// 4. Меньше кода для базовых CRUD операций
/// 5. Встроенная поддержка типизированных данных
class StorageService {
  // Имена хранилищ (boxes) для каждой сущности
  // Используем префикс v2_ чтобы избежать конфликтов со старыми boxes
  static const String _competitionsBoxName = 'v2_competitions';
  static const String _participantsBoxName = 'v2_participants';
  static const String _fishTypesBoxName = 'v2_fish_types';
  static const String _catchRecordsBoxName = 'v2_catch_records';

  // Хранилища (boxes)
  late Box<Competition> _competitionsBox;
  late Box<Participant> _participantsBox;
  late Box<FishType> _fishTypesBox;
  late Box<CatchRecord> _catchRecordsBox;

  /// Инициализация хранилища
  /// Должен быть вызван перед использованием сервиса
  Future<void> init() async {
    try {
      // Регистрация адаптеров для сериализации (новая модель)
      // Проверяем и регистрируем только если еще не зарегистрированы
      if (!Hive.isAdapterRegistered(5)) {
        Hive.registerAdapter(CompetitionAdapter());
      }
      if (!Hive.isAdapterRegistered(6)) {
        Hive.registerAdapter(ParticipantAdapter());
      }
      if (!Hive.isAdapterRegistered(3)) {
        Hive.registerAdapter(FishTypeAdapter());
      }
      if (!Hive.isAdapterRegistered(4)) {
        Hive.registerAdapter(CatchRecordAdapter());
      }

      // Открытие хранилищ (если еще не открыты)
      // Используем разные имена для новых моделей, чтобы избежать конфликтов
      try {
        if (!Hive.isBoxOpen(_competitionsBoxName)) {
          _competitionsBox = await Hive.openBox<Competition>(_competitionsBoxName);
        } else {
          _competitionsBox = Hive.box<Competition>(_competitionsBoxName);
        }
      } catch (e) {
        // Если box уже открыт с другим типом, закрываем и открываем заново
        if (Hive.isBoxOpen(_competitionsBoxName)) {
          await Hive.deleteBoxFromDisk(_competitionsBoxName);
        }
        _competitionsBox = await Hive.openBox<Competition>(_competitionsBoxName);
      }

      try {
        if (!Hive.isBoxOpen(_participantsBoxName)) {
          _participantsBox = await Hive.openBox<Participant>(_participantsBoxName);
        } else {
          _participantsBox = Hive.box<Participant>(_participantsBoxName);
        }
      } catch (e) {
        if (Hive.isBoxOpen(_participantsBoxName)) {
          await Hive.deleteBoxFromDisk(_participantsBoxName);
        }
        _participantsBox = await Hive.openBox<Participant>(_participantsBoxName);
      }

      try {
        if (!Hive.isBoxOpen(_fishTypesBoxName)) {
          _fishTypesBox = await Hive.openBox<FishType>(_fishTypesBoxName);
        } else {
          _fishTypesBox = Hive.box<FishType>(_fishTypesBoxName);
        }
      } catch (e) {
        if (Hive.isBoxOpen(_fishTypesBoxName)) {
          await Hive.deleteBoxFromDisk(_fishTypesBoxName);
        }
        _fishTypesBox = await Hive.openBox<FishType>(_fishTypesBoxName);
      }

      try {
        if (!Hive.isBoxOpen(_catchRecordsBoxName)) {
          _catchRecordsBox = await Hive.openBox<CatchRecord>(_catchRecordsBoxName);
        } else {
          _catchRecordsBox = Hive.box<CatchRecord>(_catchRecordsBoxName);
        }
      } catch (e) {
        if (Hive.isBoxOpen(_catchRecordsBoxName)) {
          await Hive.deleteBoxFromDisk(_catchRecordsBoxName);
        }
        _catchRecordsBox = await Hive.openBox<CatchRecord>(_catchRecordsBoxName);
      }
    } catch (e, stackTrace) {
      // Логируем детальную ошибку
      debugPrint('Ошибка инициализации StorageService: $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Закрытие всех хранилищ
  /// Рекомендуется вызывать при завершении работы приложения
  Future<void> close() async {
    await _competitionsBox.close();
    await _participantsBox.close();
    await _fishTypesBox.close();
    await _catchRecordsBox.close();
  }

  /// Получить хранилище соревнований (для прямого доступа, если нужно)
  Box<Competition> get competitionsBox => _competitionsBox;

  /// Получить хранилище участников
  Box<Participant> get participantsBox => _participantsBox;

  /// Получить хранилище видов рыб
  Box<FishType> get fishTypesBox => _fishTypesBox;

  /// Получить хранилище записей уловов
  Box<CatchRecord> get catchRecordsBox => _catchRecordsBox;
}
