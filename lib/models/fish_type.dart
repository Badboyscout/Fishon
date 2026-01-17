import 'package:hive/hive.dart';

part 'fish_type.g.dart';

/// Модель вида рыбы с количеством очков
/// Используется для определения стоимости каждого вида рыбы в соревновании
@HiveType(typeId: 3)
class FishType extends HiveObject {
  /// Уникальный идентификатор вида рыбы
  @HiveField(0)
  String id;

  /// Название вида рыбы (например: "Окунь", "Щука", "Лещ")
  @HiveField(1)
  String name;

  /// Количество очков за 1 штуку этой рыбы
  /// Например: 5 означает 5 очков за штуку, 10 означает 10 очков за штуку
  @HiveField(2)
  int pointsPerPiece;

  /// Дата создания записи
  @HiveField(3)
  DateTime createdAt;

  FishType({
    required this.id,
    required this.name,
    required this.pointsPerPiece,
    required this.createdAt,
  });

  /// Создать копию объекта с измененными полями
  FishType copyWith({
    String? id,
    String? name,
    int? pointsPerPiece,
    DateTime? createdAt,
  }) {
    return FishType(
      id: id ?? this.id,
      name: name ?? this.name,
      pointsPerPiece: pointsPerPiece ?? this.pointsPerPiece,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Сериализация в JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'pointsPerPiece': pointsPerPiece,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Десериализация из JSON
  factory FishType.fromJson(Map<String, dynamic> json) {
    return FishType(
      id: json['id'] as String,
      name: json['name'] as String,
      pointsPerPiece: (json['pointsPerPiece'] as num).toInt(),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
