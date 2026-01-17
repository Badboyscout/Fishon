import 'package:hive/hive.dart';
import 'participant.dart';
import 'catch.dart';

part 'competition.g.dart';

@HiveType(typeId: 0)
class Competition extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  DateTime startDate;

  @HiveField(3)
  DateTime? endDate;

  @HiveField(4)
  bool isActive;

  @HiveField(5)
  List<Participant> participants;

  @HiveField(6)
  List<Catch> catches;

  @HiveField(7)
  bool isRegistrationOpen;

  Competition({
    required this.id,
    required this.name,
    required this.startDate,
    this.endDate,
    this.isActive = true,
    List<Participant>? participants,
    List<Catch>? catches,
    this.isRegistrationOpen = true,
  })  : participants = participants ?? [],
        catches = catches ?? [];

  // Подсчет очков участника (по весу всех пойманных рыб)
  double getParticipantScore(String participantId) {
    return catches
        .where((c) => c.participantId == participantId)
        .fold(0.0, (sum, c) => sum + c.weight);
  }

  // Получить все уловы участника
  List<Catch> getParticipantCatches(String participantId) {
    return catches.where((c) => c.participantId == participantId).toList();
  }

  // Получить победителя
  Participant? getWinner() {
    if (participants.isEmpty || catches.isEmpty) return null;
    
    Participant? winner;
    double maxScore = 0;
    
    for (var participant in participants) {
      final score = getParticipantScore(participant.id);
      if (score > maxScore) {
        maxScore = score;
        winner = participant;
      }
    }
    
    return winner;
  }
}
