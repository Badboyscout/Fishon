import 'package:hive/hive.dart';

part 'participant_v2.g.dart';

/// Модель участника соревнования
/// Содержит информацию об участнике рыболовного соревнования
@HiveType(typeId: 6)
class Participant extends HiveObject {
  /// Уникальный идентификатор участника
  @HiveField(0)
  String id;

  /// Имя участника
  @HiveField(1)
  String name;

  /// Фамилия участника (необязательно)
  @HiveField(2)
  String? surname;

  /// Номер участника в соревновании (необязательно)
  /// Может использоваться для идентификации на месте
  @HiveField(3)
  String? participantNumber;

  /// Контактная информация (необязательно)
  /// Телефон или email для связи
  @HiveField(4)
  String? contactInfo;

  /// Дополнительные заметки об участнике (необязательно)
  @HiveField(5)
  String? notes;

  /// Дата создания записи об участнике
  @HiveField(6)
  DateTime createdAt;

  /// Место в жеребьевке (необязательно)
  @HiveField(7)
  int? drawPlace;

  Participant({
    required this.id,
    required this.name,
    this.surname,
    this.participantNumber,
    this.contactInfo,
    this.notes,
    required this.createdAt,
    this.drawPlace,
  });

  /// Получить полное имя участника
  String get fullName {
    if (surname != null && surname!.isNotEmpty) {
      return '$name $surname';
    }
    return name;
  }

  /// Создать копию объекта с измененными полями
  Participant copyWith({
    String? id,
    String? name,
    String? surname,
    String? participantNumber,
    String? contactInfo,
    String? notes,
    DateTime? createdAt,
    int? drawPlace,
  }) {
    return Participant(
      id: id ?? this.id,
      name: name ?? this.name,
      surname: surname ?? this.surname,
      participantNumber: participantNumber ?? this.participantNumber,
      contactInfo: contactInfo ?? this.contactInfo,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      drawPlace: drawPlace ?? this.drawPlace,
    );
  }

  /// Сериализация в JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'surname': surname,
      'participantNumber': participantNumber,
      'contactInfo': contactInfo,
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
      'drawPlace': drawPlace,
    };
  }

  /// Десериализация из JSON
  factory Participant.fromJson(Map<String, dynamic> json) {
    return Participant(
      id: json['id'] as String,
      name: json['name'] as String,
      surname: json['surname'] as String?,
      participantNumber: json['participantNumber'] as String?,
      contactInfo: json['contactInfo'] as String?,
      notes: json['notes'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      drawPlace: json['drawPlace'] as int?,
    );
  }
}
