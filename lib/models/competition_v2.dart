import 'package:hive/hive.dart';

part 'competition_v2.g.dart';

/// Модель соревнования по рыбалке
/// Содержит информацию о соревновании, участниках и правилах подсчета очков
@HiveType(typeId: 5)
class Competition extends HiveObject {
  /// Уникальный идентификатор соревнования
  @HiveField(0)
  String id;

  /// Название соревнования (например: "Рыбалка на озере", "Зимний турнир")
  @HiveField(1)
  String name;

  /// Описание соревнования (необязательно)
  /// Может содержать правила, место проведения и другую информацию
  @HiveField(2)
  String? description;

  /// Дата и время начала соревнования
  @HiveField(3)
  DateTime startDate;

  /// Дата и время окончания соревнования (null если соревнование еще активно)
  @HiveField(4)
  DateTime? endDate;

  /// Статус соревнования: true - активно, false - завершено
  @HiveField(5)
  bool isActive;

  /// Место проведения соревнования (необязательно)
  /// Например: "Озеро Байкал", "Река Волга"
  @HiveField(6)
  String? location;

  /// Список ID участников соревнования
  /// Связь с участниками через их ID
  @HiveField(7)
  List<String> participantIds;

  /// Список ID видов рыб, разрешенных в этом соревновании
  /// Если пустой список - разрешены все виды рыб
  @HiveField(8)
  List<String> allowedFishTypeIds;

  /// Дата создания записи о соревновании
  @HiveField(9)
  DateTime createdAt;

  /// Статус регистрации: true - регистрация открыта, false - закрыта
  @HiveField(10)
  bool isRegistrationOpen;

  /// Дисциплина соревнования (необязательно)
  /// Например: "Фидер", "Матч", "Мах", "Спининг", "Поплавок"
  @HiveField(11)
  String? discipline;

  Competition({
    required this.id,
    required this.name,
    this.description,
    required this.startDate,
    this.endDate,
    this.isActive = true,
    this.location,
    List<String>? participantIds,
    List<String>? allowedFishTypeIds,
    required this.createdAt,
    this.isRegistrationOpen = true,
    this.discipline,
  })  : participantIds = participantIds ?? [],
        allowedFishTypeIds = allowedFishTypeIds ?? [];

  /// Создать копию объекта с измененными полями
  Competition copyWith({
    String? id,
    String? name,
    String? description,
    DateTime? startDate,
    DateTime? endDate,
    bool? isActive,
    String? location,
    List<String>? participantIds,
    List<String>? allowedFishTypeIds,
    DateTime? createdAt,
    bool? isRegistrationOpen,
    String? discipline,
  }) {
    return Competition(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      isActive: isActive ?? this.isActive,
      location: location ?? this.location,
      participantIds: participantIds ?? this.participantIds,
      allowedFishTypeIds: allowedFishTypeIds ?? this.allowedFishTypeIds,
      createdAt: createdAt ?? this.createdAt,
      isRegistrationOpen: isRegistrationOpen ?? this.isRegistrationOpen,
      discipline: discipline ?? this.discipline,
    );
  }

  /// Сериализация в JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'isActive': isActive,
      'location': location,
      'participantIds': participantIds,
      'allowedFishTypeIds': allowedFishTypeIds,
      'createdAt': createdAt.toIso8601String(),
      'isRegistrationOpen': isRegistrationOpen,
      'discipline': discipline,
    };
  }

  /// Десериализация из JSON
  factory Competition.fromJson(Map<String, dynamic> json) {
    return Competition(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: json['endDate'] != null
          ? DateTime.parse(json['endDate'] as String)
          : null,
      isActive: json['isActive'] as bool? ?? true,
      location: json['location'] as String?,
      participantIds: (json['participantIds'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      allowedFishTypeIds: (json['allowedFishTypeIds'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      createdAt: DateTime.parse(json['createdAt'] as String),
      isRegistrationOpen: json['isRegistrationOpen'] as bool? ?? true,
      discipline: json['discipline'] as String?,
    );
  }
}
