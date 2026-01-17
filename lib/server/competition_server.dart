import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';
import '../models/network_models.dart';

/// HTTP сервер для соревнований по рыбалке
/// 
/// Сервер работает в режиме организатора и принимает запросы от участников:
/// - POST /join - присоединение участника
/// - POST /catch - отправка улова
/// - GET /results - получение текущих результатов
class CompetitionServer {
  final int port;
  final String competitionId;
  final String competitionName;
  final String? pin; // PIN-код для безопасности
  HttpServer? _server;
  
  // Состояние соревнования в памяти
  final Map<String, NetworkParticipant> _participants = {};
  final List<NetworkFishCatch> _catches = [];
  final Map<String, FishTypeInfo> _fishTypes = {}; // Виды рыб с баллами
  final bool _isActive = true;

  CompetitionServer({
    required this.port,
    required this.competitionId,
    required this.competitionName,
    this.pin,
  });

  /// Запуск сервера
  Future<void> start() async {
    final router = Router();

    // Добавляем CORS заголовки для всех запросов
    final handler = Pipeline()
        .addMiddleware(_corsHeaders())
        .addMiddleware(_logRequests())
        .addHandler(router);

    // POST /join - присоединение участника
    router.post('/join', _handleJoin);

    // POST /catch - отправка улова
    router.post('/catch', _handleCatch);

    // GET /results - получение результатов
    router.get('/results', _handleResults);

    // GET /status - проверка статуса сервера
    router.get('/status', _handleStatus);

    // Запускаем сервер
    _server = await shelf_io.serve(
      handler,
      InternetAddress.anyIPv4,
      port,
    );

    final localIP = await _getLocalIP();
    debugPrint('✅ Сервер запущен на http://$localIP:$port');
    debugPrint('📋 Соревнование: $competitionName');
    debugPrint('🔑 PIN: ${pin ?? "не установлен"}');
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

  /// CORS middleware для разрешения запросов из браузера/приложения
  Middleware _corsHeaders() {
    return (Handler innerHandler) {
      return (Request request) async {
        final response = await innerHandler(request);
        return response.change(
          headers: {
            'Access-Control-Allow-Origin': '*',
            'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
            'Access-Control-Allow-Headers': 'Content-Type',
          },
        );
      };
    };
  }

  /// Middleware для логирования запросов
  Middleware _logRequests() {
    return (Handler innerHandler) {
      return (Request request) async {
        debugPrint('📥 ${request.method} ${request.url.path}');
        final response = await innerHandler(request);
        debugPrint('📤 ${response.statusCode}');
        return response;
      };
    };
  }

  /// Обработчик присоединения участника
  Future<Response> _handleJoin(Request request) async {
    try {
      final body = await request.readAsString();
      final json = jsonDecode(body) as Map<String, dynamic>;
      final joinRequest = JoinRequest.fromJson(json);

      // Проверка PIN-кода
      if (pin != null && joinRequest.pin != pin) {
        return Response.forbidden(
          jsonEncode(ServerResponse(
            success: false,
            message: 'Неверный PIN-код',
          ).toJson()),
          headers: {'Content-Type': 'application/json'},
        );
      }

      // Проверка на дубликат
      if (_participants.containsKey(joinRequest.participantId)) {
        return Response.badRequest(
          body: jsonEncode(ServerResponse(
            success: false,
            message: 'Участник уже зарегистрирован',
          ).toJson()),
          headers: {'Content-Type': 'application/json'},
        );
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

      return Response.ok(
        jsonEncode(ServerResponse(
          success: true,
          message: 'Успешно присоединились к соревнованию',
          data: participant.toJson(),
        ).toJson()),
        headers: {'Content-Type': 'application/json'},
      );
    } catch (e) {
      return Response.badRequest(
        body: jsonEncode(ServerResponse(
          success: false,
          message: 'Ошибка обработки запроса: $e',
        ).toJson()),
        headers: {'Content-Type': 'application/json'},
      );
    }
  }

  /// Обработчик отправки улова
  Future<Response> _handleCatch(Request request) async {
    try {
      final body = await request.readAsString();
      final json = jsonDecode(body) as Map<String, dynamic>;
      final catchRequest = CatchRequest.fromJson(json);

      // Проверка существования участника
      if (!_participants.containsKey(catchRequest.participantId)) {
        return Response.badRequest(
          body: jsonEncode(ServerResponse(
            success: false,
            message: 'Участник не найден. Сначала присоединитесь к соревнованию.',
          ).toJson()),
          headers: {'Content-Type': 'application/json'},
        );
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

      return Response.ok(
        jsonEncode(ServerResponse(
          success: true,
          message: 'Улов успешно зарегистрирован',
          data: fishCatch.toJson(),
        ).toJson()),
        headers: {'Content-Type': 'application/json'},
      );
    } catch (e) {
      return Response.badRequest(
        body: jsonEncode(ServerResponse(
          success: false,
          message: 'Ошибка обработки улова: $e',
        ).toJson()),
        headers: {'Content-Type': 'application/json'},
      );
    }
  }

  /// Обработчик получения результатов
  Future<Response> _handleResults(Request request) async {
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

      return Response.ok(
        jsonEncode(state.toJson()),
        headers: {'Content-Type': 'application/json'},
      );
    } catch (e) {
      return Response.internalServerError(
        body: jsonEncode(ServerResponse(
          success: false,
          message: 'Ошибка получения результатов: $e',
        ).toJson()),
        headers: {'Content-Type': 'application/json'},
      );
    }
  }

  /// Обработчик проверки статуса
  Future<Response> _handleStatus(Request request) async {
    return Response.ok(
      jsonEncode({
        'status': 'running',
        'competitionId': competitionId,
        'competitionName': competitionName,
        'participantsCount': _participants.length,
        'catchesCount': _catches.length,
      }),
      headers: {'Content-Type': 'application/json'},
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
