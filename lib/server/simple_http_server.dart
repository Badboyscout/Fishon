import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/network_models.dart';

/// Простой HTTP сервер для Android/iOS
/// Использует только dart:io HttpServer без внешних зависимостей
class SimpleHttpServer {
  final int port;
  final String competitionId;
  final String competitionName;
  final String? pin;
  HttpServer? _server;
  
  // Состояние соревнования в памяти
  final Map<String, NetworkParticipant> _participants = {};
  final List<NetworkFishCatch> _catches = [];
  final Map<String, FishTypeInfo> _fishTypes = {};
  final bool _isActive = true;

  SimpleHttpServer({
    required this.port,
    required this.competitionId,
    required this.competitionName,
    this.pin,
  });

  /// Запуск сервера
  Future<void> start() async {
    try {
      // Для Android/iOS используем anyIPv4 или anyIPv6
      _server = await HttpServer.bind(
        InternetAddress.anyIPv4,
        port,
        shared: false,
      );

      final localIP = await _getLocalIP();
      debugPrint('✅ Сервер запущен на http://$localIP:$port');
      debugPrint('📋 Соревнование: $competitionName');
      debugPrint('🔑 PIN: ${pin ?? "не установлен"}');

      // Обрабатываем запросы
      _server!.listen(_handleRequest);

    } catch (e) {
      debugPrint('❌ Ошибка запуска сервера: $e');
      rethrow;
    }
  }

  /// Остановка сервера
  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
    debugPrint('🛑 Сервер остановлен');
  }

  /// Получить локальный IP адрес
  Future<String> _getLocalIP() async {
    try {
      final interfaces = await NetworkInterface.list();
      for (final interface in interfaces) {
        for (final addr in interface.addresses) {
          if (addr.type == InternetAddressType.IPv4 &&
              !addr.isLoopback &&
              addr.address.startsWith('192.168.')) {
            return addr.address;
          }
        }
      }
    } catch (e) {
      debugPrint('Ошибка получения IP: $e');
    }
    return 'localhost';
  }

  /// Обработка HTTP запросов
  Future<void> _handleRequest(HttpRequest request) async {
    try {
      // Добавляем CORS заголовки
      request.response.headers.add('Access-Control-Allow-Origin', '*');
      request.response.headers.add('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
      request.response.headers.add('Access-Control-Allow-Headers', 'Content-Type');

      // Обрабатываем OPTIONS запрос (preflight)
      if (request.method == 'OPTIONS') {
        request.response.statusCode = HttpStatus.ok;
        await request.response.close();
        return;
      }

      final path = request.uri.path;
      debugPrint('📥 ${request.method} $path');

      // Маршрутизация
      if (request.method == 'POST' && path == '/join') {
        await _handleJoin(request);
      } else if (request.method == 'POST' && path == '/catch') {
        await _handleCatch(request);
      } else if (request.method == 'GET' && path == '/results') {
        await _handleResults(request);
      } else if (request.method == 'GET' && path == '/status') {
        await _handleStatus(request);
      } else {
        _sendError(request.response, HttpStatus.notFound, 'Endpoint not found');
      }
    } catch (e) {
      debugPrint('Ошибка обработки запроса: $e');
      _sendError(request.response, HttpStatus.internalServerError, 'Internal server error: $e');
    }
  }

  /// Обработчик присоединения участника
  Future<void> _handleJoin(HttpRequest request) async {
    try {
      final body = await _readRequestBody(request);
      final json = jsonDecode(body) as Map<String, dynamic>;
      final joinRequest = JoinRequest.fromJson(json);

      // Проверка PIN-кода
      if (pin != null && joinRequest.pin != pin) {
        _sendResponse(
          request.response,
          HttpStatus.forbidden,
          ServerResponse(
            success: false,
            message: 'Неверный PIN-код',
          ).toJson(),
        );
        return;
      }

      // Проверка на дубликат
      if (_participants.containsKey(joinRequest.participantId)) {
        _sendResponse(
          request.response,
          HttpStatus.badRequest,
          ServerResponse(
            success: false,
            message: 'Участник уже зарегистрирован',
          ).toJson(),
        );
        return;
      }

      // Добавляем участника
      final participant = NetworkParticipant(
        id: joinRequest.participantId,
        name: joinRequest.name,
        surname: joinRequest.surname,
        participantNumber: joinRequest.participantNumber,
        joinedAt: DateTime.now(),
      );

      _participants[participant.id] = participant;
      debugPrint('✅ Участник присоединился: ${participant.name} (${participant.id})');

      _sendResponse(
        request.response,
        HttpStatus.ok,
        ServerResponse(
          success: true,
          message: 'Успешно присоединились к соревнованию',
          data: participant.toJson(),
        ).toJson(),
      );
    } catch (e) {
      _sendError(request.response, HttpStatus.badRequest, 'Ошибка обработки запроса: $e');
    }
  }

  /// Обработчик отправки улова
  Future<void> _handleCatch(HttpRequest request) async {
    try {
      final body = await _readRequestBody(request);
      final json = jsonDecode(body) as Map<String, dynamic>;
      final catchRequest = CatchRequest.fromJson(json);

      // Проверка существования участника
      if (!_participants.containsKey(catchRequest.participantId)) {
        _sendResponse(
          request.response,
          HttpStatus.badRequest,
          ServerResponse(
            success: false,
            message: 'Участник не найден. Сначала присоединитесь к соревнованию.',
          ).toJson(),
        );
        return;
      }

      // Создаем запись об улове
      final fishCatch = NetworkFishCatch(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        participantId: catchRequest.participantId,
        fishTypeName: catchRequest.fishTypeName,
        quantity: catchRequest.quantity,
        pointsPerPiece: catchRequest.pointsPerPiece,
        caughtAt: DateTime.now(),
        notes: catchRequest.notes,
      );

      _catches.add(fishCatch);

      // Сохраняем информацию о виде рыбы
      _fishTypes[catchRequest.fishTypeName] = FishTypeInfo(
        name: catchRequest.fishTypeName,
        pointsPerPiece: catchRequest.pointsPerPiece,
      );

      final participant = _participants[catchRequest.participantId]!;
      debugPrint('🐟 Улов: ${participant.name} - ${catchRequest.quantity}x ${catchRequest.fishTypeName} (${fishCatch.totalPoints} баллов)');

      _sendResponse(
        request.response,
        HttpStatus.ok,
        ServerResponse(
          success: true,
          message: 'Улов успешно зарегистрирован',
          data: fishCatch.toJson(),
        ).toJson(),
      );
    } catch (e) {
      _sendError(request.response, HttpStatus.badRequest, 'Ошибка обработки улова: $e');
    }
  }

  /// Обработчик получения результатов
  Future<void> _handleResults(HttpRequest request) async {
    try {
      // Вычисляем таблицу лидеров
      final leaderboard = _calculateLeaderboard();

      final state = CompetitionState(
        competitionId: competitionId,
        competitionName: competitionName,
        participants: _participants.values.toList(),
        catches: _catches,
        leaderboard: leaderboard,
        isActive: _isActive,
      );

      _sendResponse(request.response, HttpStatus.ok, state.toJson());
    } catch (e) {
      _sendError(request.response, HttpStatus.internalServerError, 'Ошибка получения результатов: $e');
    }
  }

  /// Обработчик проверки статуса
  Future<void> _handleStatus(HttpRequest request) async {
    final status = {
      'status': 'running',
      'competitionId': competitionId,
      'competitionName': competitionName,
      'participantsCount': _participants.length,
      'catchesCount': _catches.length,
    };
    _sendResponse(request.response, HttpStatus.ok, status);
  }

  /// Чтение тела запроса
  Future<String> _readRequestBody(HttpRequest request) async {
    final buffer = StringBuffer();
    await for (final chunk in request) {
      buffer.write(String.fromCharCodes(chunk));
    }
    return buffer.toString();
  }

  /// Отправка ответа
  void _sendResponse(HttpResponse response, int statusCode, Map<String, dynamic> data) {
    response.statusCode = statusCode;
    response.headers.contentType = ContentType.json;
    response.write(jsonEncode(data));
    response.close();
  }

  /// Отправка ошибки
  void _sendError(HttpResponse response, int statusCode, String message) {
    _sendResponse(
      response,
      statusCode,
      ServerResponse(
        success: false,
        message: message,
      ).toJson(),
    );
  }

  /// Вычисление таблицы лидеров
  List<ParticipantScore> _calculateLeaderboard() {
    final Map<String, int> pointsMap = {};
    final Map<String, int> catchesMap = {};

    // Подсчитываем очки и количество уловов для каждого участника
    for (final catchRecord in _catches) {
      pointsMap[catchRecord.participantId] =
          (pointsMap[catchRecord.participantId] ?? 0) + catchRecord.totalPoints;
      catchesMap[catchRecord.participantId] =
          (catchesMap[catchRecord.participantId] ?? 0) + catchRecord.quantity;
    }

    // Создаем список результатов
    final leaderboard = <ParticipantScore>[];
    for (final participant in _participants.values) {
      leaderboard.add(ParticipantScore(
        participantId: participant.id,
        participantName: participant.surname != null
            ? '${participant.name} ${participant.surname}'
            : participant.name,
        totalPoints: pointsMap[participant.id] ?? 0,
        totalCatches: catchesMap[participant.id] ?? 0,
      ));
    }

    // Сортируем по очкам (от большего к меньшему)
    leaderboard.sort((a, b) => b.totalPoints.compareTo(a.totalPoints));

    return leaderboard;
  }

  /// Добавить вид рыбы (для инициализации)
  void addFishType(String name, int pointsPerPiece) {
    _fishTypes[name] = FishTypeInfo(name: name, pointsPerPiece: pointsPerPiece);
  }

  /// Получить текущее состояние
  CompetitionState getState() {
    return CompetitionState(
      competitionId: competitionId,
      competitionName: competitionName,
      participants: _participants.values.toList(),
      catches: _catches,
      leaderboard: _calculateLeaderboard(),
      isActive: _isActive,
    );
  }
}

/// Информация о виде рыбы
class FishTypeInfo {
  final String name;
  final int pointsPerPiece;

  FishTypeInfo({required this.name, required this.pointsPerPiece});
}
