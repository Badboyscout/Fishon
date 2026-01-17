import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../server/simple_http_server.dart';
import '../models/competition_v2.dart';
import '../models/network_models.dart';
import '../services/storage_service.dart';
import '../services/competition_service.dart';
import '../services/fish_type_service.dart';

/// Экран режима сервера (организатор)
/// Позволяет запустить HTTP сервер для соревнования
class ServerModeScreen extends StatefulWidget {
  final String competitionId;

  const ServerModeScreen({
    super.key,
    required this.competitionId,
  });

  @override
  State<ServerModeScreen> createState() => _ServerModeScreenState();
}

class _ServerModeScreenState extends State<ServerModeScreen> {
  SimpleHttpServer? _server;
  Competition? _competition;
  bool _isServerRunning = false;
  String? _serverUrl;
  String? _error;
  CompetitionState? _currentState;
  bool _isLoading = false;

  StorageService? _storageService;
  CompetitionService? _competitionService;
  FishTypeService? _fishTypeService;

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  Future<void> _initializeServices() async {
    try {
      _storageService = StorageService();
      await _storageService!.init();
      _competitionService = CompetitionService(_storageService!);
      _fishTypeService = FishTypeService(_storageService!);

      // Загружаем соревнование
      final competition = await _competitionService!.getById(widget.competitionId);
      if (competition != null) {
        setState(() {
          _competition = competition;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Ошибка инициализации: $e';
      });
    }
  }

  /// Запуск сервера
  Future<void> _startServer() async {
    if (_competition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Соревнование не найдено'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Создаем сервер
      _server = SimpleHttpServer(
        port: 8080,
        competitionId: _competition!.id,
        competitionName: _competition!.name,
        pin: null, // Можно добавить поле для PIN
      );

      // Загружаем виды рыб из соревнования
      if (_competition!.allowedFishTypeIds.isNotEmpty && _fishTypeService != null) {
        for (final fishTypeId in _competition!.allowedFishTypeIds) {
          final fishType = await _fishTypeService!.getById(fishTypeId);
          if (fishType != null) {
            _server!.addFishType(fishType.name, fishType.pointsPerPiece);
          }
        }
      }

      // Запускаем сервер
      await _server!.start();

      // Получаем URL сервера
      final localIP = await _getLocalIP();
      _serverUrl = 'http://$localIP:8080';

      setState(() {
        _isServerRunning = true;
        _isLoading = false;
      });

      // Начинаем периодическое обновление состояния
      _startPolling();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Сервер запущен на $_serverUrl'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _error = 'Ошибка запуска сервера: $e';
        _isLoading = false;
      });
    }
  }

  /// Остановка сервера
  Future<void> _stopServer() async {
    if (_server != null) {
      await _server!.stop();
      setState(() {
        _isServerRunning = false;
        _server = null;
        _serverUrl = null;
        _currentState = null;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Сервер остановлен'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  /// Получение локального IP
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

  /// Периодическое обновление состояния
  void _startPolling() {
    Future.delayed(const Duration(seconds: 2), () {
      if (_isServerRunning && _server != null && mounted) {
        setState(() {
          _currentState = _server!.getState();
        });
        _startPolling();
      }
    });
  }

  @override
  void dispose() {
    _stopServer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Режим сервера'),
        actions: [
          if (_isServerRunning)
            IconButton(
              icon: const Icon(Icons.stop),
              tooltip: 'Остановить сервер',
              onPressed: _stopServer,
            ),
        ],
      ),
      body: _competition == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Информация о соревновании
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _competition!.name,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 8),
                        if (_competition!.location != null)
                          Text('Место: ${_competition!.location}'),
                        if (_competition!.discipline != null)
                          Text('Дисциплина: ${_competition!.discipline}'),
                        Text(
                          'Начало: ${DateFormat('dd.MM.yyyy HH:mm').format(_competition!.startDate)}',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Статус сервера
                Card(
                  color: _isServerRunning ? Colors.green[50] : Colors.grey[200],
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _isServerRunning
                                    ? Colors.green
                                    : Colors.grey[400],
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _isServerRunning
                                    ? Icons.check_circle
                                    : Icons.cancel,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _isServerRunning
                                        ? 'Сервер запущен'
                                        : 'Сервер остановлен',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: _isServerRunning
                                              ? Colors.green[900]
                                              : Colors.grey[700],
                                        ),
                                  ),
                                  if (_isServerRunning && _serverUrl != null)
                                    Text(
                                      'Порт: 8080',
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (_serverUrl != null && _isServerRunning) ...[
                          const SizedBox(height: 12),
                          Divider(),
                          const SizedBox(height: 8),
                          Text(
                            'URL сервера:',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                          const SizedBox(height: 4),
                          SelectableText(
                            _serverUrl!,
                            style: TextStyle(
                              color: Colors.blue[700],
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    // Копирование в буфер обмена можно добавить позже
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('URL: $_serverUrl'),
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.share, size: 18),
                                  label: const Text('Поделиться URL'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.blue,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Кнопка запуска/остановки
                if (!_isServerRunning)
                  ElevatedButton.icon(
                    onPressed: _isLoading ? null : _startServer,
                    icon: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.play_arrow),
                    label: Text(_isLoading ? 'Запуск...' : 'Запустить сервер'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.all(16),
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),

                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Card(
                    color: Colors.red[50],
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        _error!,
                        style: TextStyle(color: Colors.red[900]),
                      ),
                    ),
                  ),
                ],

                // Текущее состояние
                if (_currentState != null) ...[
                  const SizedBox(height: 24),
                  Text(
                    'Текущее состояние',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Участников: ${_currentState!.participants.length}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            'Уловов: ${_currentState!.catches.length}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Таблица лидеров
                  if (_currentState!.leaderboard.isNotEmpty) ...[
                    Text(
                      'Таблица лидеров',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Card(
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('Место')),
                          DataColumn(label: Text('Участник')),
                          DataColumn(label: Text('Очки')),
                          DataColumn(label: Text('Уловы')),
                        ],
                        rows: _currentState!.leaderboard.asMap().entries.map((entry) {
                          final index = entry.key;
                          final score = entry.value;
                          return DataRow(
                            cells: [
                              DataCell(Text('${index + 1}')),
                              DataCell(Text(score.participantName)),
                              DataCell(Text('${score.totalPoints}')),
                              DataCell(Text('${score.totalCatches}')),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ],
              ],
            ),
    );
  }
}
