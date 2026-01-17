import 'package:flutter/material.dart';
import 'server_mode_screen.dart';
import 'client_mode_screen.dart';

/// Главный экран сетевого режима
/// Позволяет выбрать между режимом организатора и участника
class NetworkModeScreen extends StatefulWidget {
  const NetworkModeScreen({super.key});

  @override
  State<NetworkModeScreen> createState() => _NetworkModeScreenState();
}

class _NetworkModeScreenState extends State<NetworkModeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Сетевой режим'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(
              icon: Icon(Icons.cloud_upload),
              text: 'Организатор',
            ),
            Tab(
              icon: Icon(Icons.cloud_download),
              text: 'Участник',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Режим организатора
          const _OrganizerModeTab(),
          // Режим участника
          const _ParticipantModeTab(),
        ],
      ),
    );
  }
}

/// Вкладка режима организатора
class _OrganizerModeTab extends StatelessWidget {
  const _OrganizerModeTab();
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Информационная карточка
        Card(
          color: Colors.blue[50],
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue[700]),
                    const SizedBox(width: 8),
                    Text(
                      'Режим организатора',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.blue[900],
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Запустите сервер на вашем устройстве, чтобы участники могли подключиться и отправлять свои уловы. '
                  'Убедитесь, что все устройства находятся в одной локальной сети.',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Кнопка запуска сервера
        ElevatedButton.icon(
          onPressed: () => _openServerMode(context),
          icon: const Icon(Icons.play_arrow),
          label: const Text('Запустить сервер'),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.all(20),
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
            textStyle: const TextStyle(fontSize: 18),
          ),
        ),
        const SizedBox(height: 16),

        // Инструкция
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Как это работает:',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                _buildInstructionStep(
                  context,
                  '1',
                  'Выберите активное соревнование',
                  Icons.event,
                ),
                _buildInstructionStep(
                  context,
                  '2',
                  'Запустите сервер на порту 8080',
                  Icons.settings_ethernet,
                ),
                _buildInstructionStep(
                  context,
                  '3',
                  'Поделитесь IP адресом с участниками',
                  Icons.share,
                ),
                _buildInstructionStep(
                  context,
                  '4',
                  'Отслеживайте результаты в реальном времени',
                  Icons.trending_up,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInstructionStep(
    BuildContext context,
    String number,
    String text,
    IconData icon,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: Colors.blue[100],
            child: Text(
              number,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.blue[900],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Icon(icon, size: 20, color: Colors.grey[600]),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  void _openServerMode(BuildContext context) {
    // Открываем экран сервера
    // В реальной реализации здесь будет выбор соревнования
    // Пока перенаправляем на главный экран для выбора соревнования
    Navigator.pop(context); // Возвращаемся на главный экран
    // Пользователь может нажать на иконку сервера в AppBar главного экрана
    // для выбора конкретного соревнования
  }
}

/// Вкладка режима участника
class _ParticipantModeTab extends StatelessWidget {
  const _ParticipantModeTab();
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Информационная карточка
        Card(
          color: Colors.green[50],
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.green[700]),
                    const SizedBox(width: 8),
                    Text(
                      'Режим участника',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.green[900],
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Подключитесь к серверу организатора для участия в соревновании. '
                  'Вы можете автоматически найти сервер в локальной сети или ввести IP адрес вручную.',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Кнопка подключения
        ElevatedButton.icon(
          onPressed: () => _openClientMode(context),
          icon: const Icon(Icons.connect_without_contact),
          label: const Text('Присоединиться к соревнованию'),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.all(20),
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            textStyle: const TextStyle(fontSize: 18),
          ),
        ),
        const SizedBox(height: 16),

        // Инструкция
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Как подключиться:',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                _buildInstructionStep(
                  context,
                  '1',
                  'Нажмите "Присоединиться к соревнованию"',
                  Icons.touch_app,
                ),
                _buildInstructionStep(
                  context,
                  '2',
                  'Найдите сервер автоматически или введите IP',
                  Icons.search,
                ),
                _buildInstructionStep(
                  context,
                  '3',
                  'Введите PIN-код (если требуется)',
                  Icons.lock,
                ),
                _buildInstructionStep(
                  context,
                  '4',
                  'Введите свое имя и присоединитесь',
                  Icons.person_add,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInstructionStep(
    BuildContext context,
    String number,
    String text,
    IconData icon,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: Colors.green[100],
            child: Text(
              number,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.green[900],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Icon(icon, size: 20, color: Colors.grey[600]),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  void _openClientMode(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ClientModeScreen(),
      ),
    );
  }
}
