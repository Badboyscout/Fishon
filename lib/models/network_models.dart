import 'dart:convert';

/// Модели данных для сетевого взаимодействия между сервером и клиентами

/// Участник для передачи по сети
class NetworkParticipant {
  final String id;
  final String name;
  final String? surname;
  final String? participantNumber;
  final DateTime joinedAt;

  NetworkParticipant({
    required this.id,
    required this.name,
    this.surname,
    this.participantNumber,
    required this.joinedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'surname': surname,
        'participantNumber': participantNumber,
        'joinedAt': joinedAt.toIso8601String(),
      };

  factory NetworkParticipant.fromJson(Map<String, dynamic> json) =>
      NetworkParticipant(
        id: json['id'] as String,
        name: json['name'] as String,
        surname: json['surname'] as String?,
        participantNumber: json['participantNumber'] as String?,
        joinedAt: DateTime.parse(json['joinedAt'] as String),
      );
}

/// Улов рыбы для передачи по сети
class NetworkFishCatch {
  final String id;
  final String participantId;
  final String fishTypeName;
  final int quantity;
  final int pointsPerPiece;
  final DateTime caughtAt;
  final String? notes;

  NetworkFishCatch({
    required this.id,
    required this.participantId,
    required this.fishTypeName,
    required this.quantity,
    required this.pointsPerPiece,
    required this.caughtAt,
    this.notes,
  });

  int get totalPoints => quantity * pointsPerPiece;

  Map<String, dynamic> toJson() => {
        'id': id,
        'participantId': participantId,
        'fishTypeName': fishTypeName,
        'quantity': quantity,
        'pointsPerPiece': pointsPerPiece,
        'totalPoints': totalPoints,
        'caughtAt': caughtAt.toIso8601String(),
        'notes': notes,
      };

  factory NetworkFishCatch.fromJson(Map<String, dynamic> json) =>
      NetworkFishCatch(
        id: json['id'] as String,
        participantId: json['participantId'] as String,
        fishTypeName: json['fishTypeName'] as String,
        quantity: json['quantity'] as int,
        pointsPerPiece: json['pointsPerPiece'] as int,
        caughtAt: DateTime.parse(json['caughtAt'] as String),
        notes: json['notes'] as String?,
      );
}

/// Состояние соревнования для передачи по сети
class CompetitionState {
  final String competitionId;
  final String competitionName;
  final List<NetworkParticipant> participants;
  final List<NetworkFishCatch> catches;
  final List<ParticipantScore> leaderboard;
  final bool isActive;

  CompetitionState({
    required this.competitionId,
    required this.competitionName,
    required this.participants,
    required this.catches,
    required this.leaderboard,
    required this.isActive,
  });

  Map<String, dynamic> toJson() => {
        'competitionId': competitionId,
        'competitionName': competitionName,
        'participants': participants.map((p) => p.toJson()).toList(),
        'catches': catches.map((c) => c.toJson()).toList(),
        'leaderboard': leaderboard.map((s) => s.toJson()).toList(),
        'isActive': isActive,
      };

  factory CompetitionState.fromJson(Map<String, dynamic> json) =>
      CompetitionState(
        competitionId: json['competitionId'] as String,
        competitionName: json['competitionName'] as String,
        participants: (json['participants'] as List)
            .map((p) => NetworkParticipant.fromJson(p as Map<String, dynamic>))
            .toList(),
        catches: (json['catches'] as List)
            .map((c) => NetworkFishCatch.fromJson(c as Map<String, dynamic>))
            .toList(),
        leaderboard: (json['leaderboard'] as List)
            .map((s) => ParticipantScore.fromJson(s as Map<String, dynamic>))
            .toList(),
        isActive: json['isActive'] as bool,
      );
}

/// Результат участника для таблицы лидеров
class ParticipantScore {
  final String participantId;
  final String participantName;
  final int totalPoints;
  final int totalCatches;

  ParticipantScore({
    required this.participantId,
    required this.participantName,
    required this.totalPoints,
    required this.totalCatches,
  });

  Map<String, dynamic> toJson() => {
        'participantId': participantId,
        'participantName': participantName,
        'totalPoints': totalPoints,
        'totalCatches': totalCatches,
      };

  factory ParticipantScore.fromJson(Map<String, dynamic> json) =>
      ParticipantScore(
        participantId: json['participantId'] as String,
        participantName: json['participantName'] as String,
        totalPoints: json['totalPoints'] as int,
        totalCatches: json['totalCatches'] as int,
      );
}

/// Запрос на присоединение к соревнованию
class JoinRequest {
  final String participantId;
  final String name;
  final String? surname;
  final String? participantNumber;
  final String? pin; // PIN-код для безопасности

  JoinRequest({
    required this.participantId,
    required this.name,
    this.surname,
    this.participantNumber,
    this.pin,
  });

  Map<String, dynamic> toJson() => {
        'participantId': participantId,
        'name': name,
        'surname': surname,
        'participantNumber': participantNumber,
        'pin': pin,
      };

  factory JoinRequest.fromJson(Map<String, dynamic> json) => JoinRequest(
        participantId: json['participantId'] as String,
        name: json['name'] as String,
        surname: json['surname'] as String?,
        participantNumber: json['participantNumber'] as String?,
        pin: json['pin'] as String?,
      );
}

/// Запрос на отправку улова
class CatchRequest {
  final String participantId;
  final String fishTypeName;
  final int quantity;
  final int pointsPerPiece;
  final String? notes;

  CatchRequest({
    required this.participantId,
    required this.fishTypeName,
    required this.quantity,
    required this.pointsPerPiece,
    this.notes,
  });

  Map<String, dynamic> toJson() => {
        'participantId': participantId,
        'fishTypeName': fishTypeName,
        'quantity': quantity,
        'pointsPerPiece': pointsPerPiece,
        'notes': notes,
      };

  factory CatchRequest.fromJson(Map<String, dynamic> json) => CatchRequest(
        participantId: json['participantId'] as String,
        fishTypeName: json['fishTypeName'] as String,
        quantity: json['quantity'] as int,
        pointsPerPiece: json['pointsPerPiece'] as int,
        notes: json['notes'] as String?,
      );
}

/// Ответ сервера
class ServerResponse {
  final bool success;
  final String? message;
  final Map<String, dynamic>? data;

  ServerResponse({
    required this.success,
    this.message,
    this.data,
  });

  Map<String, dynamic> toJson() => {
        'success': success,
        'message': message,
        'data': data,
      };

  factory ServerResponse.fromJson(Map<String, dynamic> json) =>
      ServerResponse(
        success: json['success'] as bool,
        message: json['message'] as String?,
        data: json['data'] as Map<String, dynamic>?,
      );
}
