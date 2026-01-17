import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/network_models.dart';

/// HTTP клиент для подключения к серверу соревнований
/// 
/// Используется участниками для:
/// - Присоединения к соревнованию
/// - Отправки уловов
/// - Получения результатов
class CompetitionClient {
  final String serverUrl;
  final String? pin;

  CompetitionClient({
    required this.serverUrl,
    this.pin,
  });

  /// Проверить доступность сервера
  Future<bool> checkServerStatus() async {
    try {
      final response = await http
          .get(
            Uri.parse('$serverUrl/status'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 3));

      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Присоединиться к соревнованию
  Future<ServerResponse> joinCompetition({
    required String participantId,
    required String name,
    String? surname,
    String? participantNumber,
  }) async {
    try {
      final joinRequest = JoinRequest(
        participantId: participantId,
        name: name,
        surname: surname,
        participantNumber: participantNumber,
        pin: pin,
      );

      final response = await http
          .post(
            Uri.parse('$serverUrl/join'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(joinRequest.toJson()),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200 || response.statusCode == 201) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        return ServerResponse.fromJson(json);
      } else {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        return ServerResponse.fromJson(json);
      }
    } catch (e) {
      return ServerResponse(
        success: false,
        message: 'Ошибка подключения к серверу: $e',
      );
    }
  }

  /// Отправить улов
  Future<ServerResponse> submitCatch({
    required String participantId,
    required String fishTypeName,
    required int quantity,
    required int pointsPerPiece,
    String? notes,
  }) async {
    try {
      final catchRequest = CatchRequest(
        participantId: participantId,
        fishTypeName: fishTypeName,
        quantity: quantity,
        pointsPerPiece: pointsPerPiece,
        notes: notes,
      );

      final response = await http
          .post(
            Uri.parse('$serverUrl/catch'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(catchRequest.toJson()),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200 || response.statusCode == 201) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        return ServerResponse.fromJson(json);
      } else {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        return ServerResponse.fromJson(json);
      }
    } catch (e) {
      return ServerResponse(
        success: false,
        message: 'Ошибка отправки улова: $e',
      );
    }
  }

  /// Получить текущие результаты
  Future<CompetitionState?> getResults() async {
    try {
      final response = await http
          .get(
            Uri.parse('$serverUrl/results'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        return CompetitionState.fromJson(json);
      } else {
        return null;
      }
    } catch (e) {
      return null;
    }
  }
}
