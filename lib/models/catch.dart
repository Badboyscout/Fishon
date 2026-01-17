import 'package:hive/hive.dart';

part 'catch.g.dart';

@HiveType(typeId: 2)
class Catch extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String participantId;

  @HiveField(2)
  String fishType;

  @HiveField(3)
  double weight; // вес в граммах

  @HiveField(4)
  DateTime caughtAt;

  @HiveField(5)
  String? notes;

  Catch({
    required this.id,
    required this.participantId,
    required this.fishType,
    required this.weight,
    required this.caughtAt,
    this.notes,
  });

  Catch copyWith({
    String? id,
    String? participantId,
    String? fishType,
    double? weight,
    DateTime? caughtAt,
    String? notes,
  }) {
    return Catch(
      id: id ?? this.id,
      participantId: participantId ?? this.participantId,
      fishType: fishType ?? this.fishType,
      weight: weight ?? this.weight,
      caughtAt: caughtAt ?? this.caughtAt,
      notes: notes ?? this.notes,
    );
  }
}
