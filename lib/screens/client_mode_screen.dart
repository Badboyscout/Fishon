import 'package:flutter/material.dart';
import '../client/competition_client.dart';
import '../client/server_discovery.dart';
import '../models/network_models.dart';

/// Экран режима клиента (участник)
/// Позволяет подключиться к серверу и отправлять уловы
class ClientModeScreen extends StatefulWidget {
  const ClientModeScreen({super.key});

  @override
  State<ClientModeScreen> createState() => _ClientModeScreenState();
}

class _ClientModeScreenState extends State<ClientModeScreen> {
  CompetitionClient? _client;
  String? _serverUrl;
  String? _participantId;
  String? _participantName;
  bool _isConnected = false;
  bool _isDiscovering = false;
  bool _isConnectedToServer = false;
  CompetitionState? _currentState;
  String? _error;

  final _serverUrlController = TextEditingController();
  final _pinController = TextEditingController();
  final _nameController = TextEditingController();
  final _surnameController = TextEditingController();

  @override
  void dispose() {
    _serverUrlController.dispose();
    _pinController.dispose();
    _nameController.dispose();
    _surnameController.dispose();
    super.dispose();
  }

  /// Автоматическое обнаружение сервера
  Future<void> _discoverServer() async {
    setState(() {
      _isDiscovering = true;
      _error = null;
    });

    try {
      // Используем автоопределение подсети для более точного поиска
      final serverUrl = await ServerDiscovery.discoverServerAuto();
      if (serverUrl != null) {
        setState(() {
          _serverUrl = serverUrl;
          _serverUrlController.text = serverUrl;
          _isDiscovering = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Сервер найден: $serverUrl'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        setState(() {
          _isDiscovering = false;
          _error = 'Сервер не найден в локальной сети (192.168.0.0/24, 192.168.1.0/24)';
        });
      }
    } catch (e) {
      setState(() {
        _isDiscovering = false;
        _error = 'Ошибка поиска сервера: $e';
      });
    }
  }

  /// Подключение к серверу
  Future<void> _connectToServer() async {
    final serverUrl = _serverUrlController.text.trim();
    if (serverUrl.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Введите URL сервера'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    setState(() {
      _error = null;
      _isConnectedToServer = false;
    });

    // Проверяем доступность сервера
    final isAvailable = await ServerDiscovery.checkServerUrl(serverUrl);
    if (!isAvailable) {
      setState(() {
        _error = 'Сервер недоступен. Проверьте URL и убедитесь, что сервер запущен.';
        _isConnectedToServer = false;
      });
      return;
    }

    setState(() {
      _error = null;
      _serverUrl = serverUrl;
      _isConnectedToServer = true;
      _client = CompetitionClient(
        serverUrl: serverUrl,
        pin: _pinController.text.trim().isEmpty ? null : _pinController.text.trim(),
      );
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Подключено к серверу: $serverUrl'),
          backgroundColor: Colors.green,
        ),
      );
    }

    // Начинаем обновление результатов
    _startPolling();
  }

  /// Присоединение к соревнованию
  Future<void> _joinCompetition() async {
    if (_client == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Сначала подключитесь к серверу'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Введите имя'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final participantId = DateTime.now().millisecondsSinceEpoch.toString();
    final response = await _client!.joinCompetition(
      participantId: participantId,
      name: name,
      surname: _surnameController.text.trim().isEmpty
          ? null
          : _surnameController.text.trim(),
    );

    if (response.success) {
      setState(() {
        _isConnected = true;
        _participantId = participantId;
        _participantName = name;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(response.message ?? 'Успешно присоединились'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(response.message ?? 'Ошибка присоединения'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Периодическое обновление результатов
  void _startPolling() {
    Future.delayed(const Duration(seconds: 2), () {
      if (_client != null && mounted) {
        _updateResults();
        _startPolling();
      }
    });
  }

  /// Обновление результатов
  Future<void> _updateResults() async {
    if (_client == null) return;

    try {
      final state = await _client!.getResults();
      if (state != null && mounted) {
        setState(() {
          _currentState = state;
        });
      }
    } catch (e) {
      debugPrint('Ошибка обновления результатов: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Режим участника'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Статус подключения
          Card(
            color: _isConnectedToServer ? Colors.green[50] : Colors.grey[200],
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    _isConnectedToServer ? Icons.check_circle : Icons.cancel,
                    color: _isConnectedToServer ? Colors.green : Colors.grey,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _isConnectedToServer
                          ? 'Подключено к серверу'
                          : 'Не подключено',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: _isConnectedToServer
                                ? Colors.green[900]
                                : Colors.grey[700],
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Подключение к серверу
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Подключение к серверу',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _serverUrlController,
                    decoration: const InputDecoration(
                      labelText: 'URL сервера',
                      hintText: 'http://192.168.1.100:8080',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.link),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _pinController,
                    decoration: const InputDecoration(
                      labelText: 'PIN-код (если требуется)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.lock),
                    ),
                    obscureText: true,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _isDiscovering ? null : _discoverServer,
                          icon: _isDiscovering
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.search),
                          label: Text(_isDiscovering ? 'Поиск...' : 'Найти сервер'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _connectToServer,
                          icon: const Icon(Icons.connect_without_contact),
                          label: const Text('Подключиться'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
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

          // Присоединение к соревнованию
          if (_client != null && !_isConnected) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Присоединение к соревнованию',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Имя *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.person),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _surnameController,
                      decoration: const InputDecoration(
                        labelText: 'Фамилия',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _joinCompetition,
                      icon: const Icon(Icons.person_add),
                      label: const Text('Присоединиться'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(16),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // Текущее состояние
          if (_currentState != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _currentState!.competitionName,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text('Участников: ${_currentState!.participants.length}'),
                    Text('Уловов: ${_currentState!.catches.length}'),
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
                    final isCurrentUser = score.participantId == _participantId;
                    return DataRow(
                      color: isCurrentUser
                          ? WidgetStateProperty.all(Colors.blue[50])
                          : null,
                      cells: [
                        DataCell(Text('${index + 1}')),
                        DataCell(Text(
                          score.participantName,
                          style: isCurrentUser
                              ? const TextStyle(fontWeight: FontWeight.bold)
                              : null,
                        )),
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
