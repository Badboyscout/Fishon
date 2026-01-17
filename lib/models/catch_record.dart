import 'package:hive/hive.dart';

part 'catch_record.g.dart';

/// Модель записи о пойманной рыбе
/// Связывает участника, вид рыбы, вес и время улова
@HiveType(typeId: 4)
class CatchRecord extends HiveObject {
  /// Уникальный идентификатор записи
  @HiveField(0)
  String id;

  /// ID участника, который поймал рыбу
  @HiveField(1)
  String participantId;

  /// ID вида рыбы из справочника FishType
  @HiveField(2)
  String fishTypeId;

  /// Количество пойманной рыбы (штук)
  @HiveField(3)
  int quantity;

  /// Дата и время улова
  @HiveField(4)
  DateTime caughtAt;

  /// Дополнительные заметки (необязательно)
  /// Например: "Поймана на воблер", "Очень крупный экземпляр"
  @HiveField(5)
  String? notes;

  /// ID соревнования, к которому относится этот улов
  @HiveField(6)
  String competitionId;

  CatchRecord({
    required this.id,
    required this.participantId,
    required this.fishTypeId,
    required this.quantity,
    required this.caughtAt,
    this.notes,
    required this.competitionId,
  });

  /// Создать копию объекта с измененными полями
  CatchRecord copyWith({
    String? id,
    String? participantId,
    String? fishTypeId,
    int? quantity,
    DateTime? caughtAt,
    String? notes,
    String? competitionId,
  }) {
    return CatchRecord(
      id: id ?? this.id,
      participantId: participantId ?? this.participantId,
      fishTypeId: fishTypeId ?? this.fishTypeId,
      quantity: quantity ?? this.quantity,
      caughtAt: caughtAt ?? this.caughtAt,
      notes: notes ?? this.notes,
      competitionId: competitionId ?? this.competitionId,
    );
  }

  /// Сериализация в JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'participantId': participantId,
      'fishTypeId': fishTypeId,
      'quantity': quantity,
      'caughtAt': caughtAt.toIso8601String(),
      'notes': notes,
      'competitionId': competitionId,
    };
  }

  /// Десериализация из JSON
  factory CatchRecord.fromJson(Map<String, dynamic> json) {
    return CatchRecord(
      id: json['id'] as String,
      participantId: json['participantId'] as String,
      fishTypeId: json['fishTypeId'] as String,
      quantity: (json['quantity'] as num).toInt(),
      caughtAt: DateTime.parse(json['caughtAt'] as String),
      notes: json['notes'] as String?,
      competitionId: json['competitionId'] as String,
    );
  }
}
