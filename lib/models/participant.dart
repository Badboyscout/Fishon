import 'package:hive/hive.dart';

part 'participant.g.dart';

@HiveType(typeId: 1)
class Participant extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  int? drawPlace;

  Participant({
    required this.id,
    required this.name,
    this.drawPlace,
  });

  Participant copyWith({
    String? id,
    String? name,
    int? drawPlace,
  }) {
    return Participant(
      id: id ?? this.id,
      name: name ?? this.name,
      drawPlace: drawPlace ?? this.drawPlace,
    );
  }
}
