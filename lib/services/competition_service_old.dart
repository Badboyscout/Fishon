import 'package:hive_flutter/hive_flutter.dart';
import '../models/competition.dart';

/// Старый сервис для работы с соревнованиями (для совместимости)
/// Использует старую модель Competition с встроенными списками участников и уловов
class CompetitionServiceOld {
  static const String _boxName = 'competitions';
  late Box<Competition> _box;

  CompetitionServiceOld() {
    _box = Hive.box<Competition>(_boxName);
  }

  List<Competition> getActiveCompetitions() {
    return _box.values
        .where((comp) => comp.isActive)
        .toList()
      ..sort((a, b) => b.startDate.compareTo(a.startDate));
  }

  List<Competition> getFinishedCompetitions() {
    return _box.values
        .where((comp) => !comp.isActive)
        .toList()
      ..sort((a, b) => (b.endDate ?? b.startDate).compareTo(a.endDate ?? a.startDate));
  }

  Future<void> addCompetition(Competition competition) async {
    await _box.put(competition.id, competition);
  }

  Future<void> updateCompetition(Competition competition) async {
    await _box.put(competition.id, competition);
  }

  Future<void> deleteCatch(String competitionId, String catchId) async {
    final competition = _box.get(competitionId);
    if (competition != null) {
      competition.catches.removeWhere((c) => c.id == catchId);
      await _box.put(competitionId, competition);
    }
  }

  Future<void> finishCompetition(String id) async {
    final competition = _box.get(id);
    if (competition != null) {
      competition.isActive = false;
      competition.endDate = DateTime.now();
      await _box.put(id, competition);
    }
  }

  Future<void> addCatch(String competitionId, dynamic catchItem) async {
    final competition = _box.get(competitionId);
    if (competition != null) {
      competition.catches.add(catchItem);
      await _box.put(competitionId, competition);
    }
  }

  Future<void> updateCatch(String competitionId, dynamic catchItem) async {
    final competition = _box.get(competitionId);
    if (competition != null) {
      final index = competition.catches.indexWhere((c) => c.id == catchItem.id);
      if (index != -1) {
        competition.catches[index] = catchItem;
        await _box.put(competitionId, competition);
      }
    }
  }
}
