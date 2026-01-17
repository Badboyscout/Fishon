import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import '../models/competition.dart';
import '../models/competition_v2.dart' as v2;
import '../services/competition_service_old.dart';
import '../services/storage_service.dart';
import '../services/competition_service.dart';
import '../widgets/competition_card.dart';
import 'create_competition_v2_screen.dart';
import 'competition_detail_screen.dart';
import 'competition_detail_v2_screen.dart';
import 'register_participant_screen.dart';
import 'select_participant_screen.dart';
import 'server_mode_screen.dart';
import 'client_mode_screen.dart';
import 'network_mode_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final CompetitionServiceOld _competitionService = CompetitionServiceOld();
  StorageService? _storageService;
  CompetitionService? _competitionServiceV2;
  bool _isInitialized = false;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _initializeV2Services();
  }

  Future<void> _initializeV2Services() async {
    try {
      _storageService = StorageService();
      await _storageService!.init();
      _competitionServiceV2 = CompetitionService(_storageService!);
      setState(() {
        _isInitialized = true;
      });
    } catch (e) {
      debugPrint('Ошибка инициализации v2 сервисов: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('FishOn'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.cloud),
            tooltip: 'Сетевой режим',
            onPressed: () => _openNetworkMode(),
          ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note),
            label: 'Активные',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'История',
          ),
        ],
      ),
      floatingActionButton: _selectedIndex == 0
          ? Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                FloatingActionButton.extended(
                  onPressed: () => _openParticipantCatches(),
                  icon: const Icon(Icons.set_meal),
                  label: const Text('Мои уловы'),
                  backgroundColor: Colors.orange,
                  heroTag: 'catches',
                ),
                const SizedBox(height: 16),
                FloatingActionButton.extended(
                  onPressed: () => _registerParticipant(),
                  icon: const Icon(Icons.person_add),
                  label: const Text('Регистрация'),
                  backgroundColor: Colors.green,
                  heroTag: 'register',
                ),
                const SizedBox(height: 16),
                FloatingActionButton.extended(
                  onPressed: () => _createCompetition(),
                  icon: const Icon(Icons.add),
                  label: const Text('Новое соревнование'),
                  heroTag: 'create',
                ),
              ],
            )
          : null,
    );
  }

  void _createCompetition() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CreateCompetitionV2Screen(),
      ),
    );
    if (result == true && mounted) {
      // Принудительно обновляем состояние, чтобы обновить список
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Соревнование создано')),
      );
    }
  }

  Widget _buildBody() {
    if (!_isInitialized || _storageService == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return ValueListenableBuilder<Box<Competition>>(
      valueListenable: Hive.box<Competition>('competitions').listenable(),
      builder: (context, oldBox, _) {
        return ValueListenableBuilder<Box<v2.Competition>>(
          valueListenable: _storageService!.competitionsBox.listenable(),
          builder: (context, v2Box, _) {
            final oldCompetitions = _selectedIndex == 0
                ? _competitionService.getActiveCompetitions()
                : _competitionService.getFinishedCompetitions();

            // Получаем v2 соревнования из box
            final allV2Competitions = v2Box.values.toList();
            debugPrint('Всего v2 соревнований в box: ${allV2Competitions.length}');
            final v2Competitions = _selectedIndex == 0
                ? allV2Competitions.where((c) => c.isActive).toList()
                : allV2Competitions.where((c) => !c.isActive).toList();
            
            debugPrint('Отфильтровано v2 соревнований: ${v2Competitions.length}');
            
            // Сортируем v2 соревнования по дате создания (новые первые)
            v2Competitions.sort((a, b) => b.createdAt.compareTo(a.createdAt));

            if (oldCompetitions.isEmpty && v2Competitions.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _selectedIndex == 0
                          ? Icons.event_note
                          : Icons.history,
                      size: 64,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _selectedIndex == 0
                          ? 'Нет активных соревнований'
                          : 'Нет завершенных соревнований',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _selectedIndex == 0
                          ? 'Создайте новое соревнование'
                          : 'История пуста',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: oldCompetitions.length + v2Competitions.length,
              itemBuilder: (context, index) {
                if (index < oldCompetitions.length) {
                  // Старые соревнования
                  final competition = oldCompetitions[index];
                  return CompetitionCard(
                    competition: competition,
                    onTap: () => _openCompetition(competition),
                  );
                } else {
                  // Новые соревнования v2
                  final competition = v2Competitions[index - oldCompetitions.length];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: competition.isActive
                            ? Colors.green[100]
                            : Colors.grey[300],
                        child: Icon(
                          competition.isActive ? Icons.event_note : Icons.history,
                          color: competition.isActive
                              ? Colors.green[700]
                              : Colors.grey[700],
                        ),
                      ),
                      title: Text(
                        competition.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (competition.location != null)
                            Text('Место: ${competition.location}'),
                          Text(
                            'Дата: ${DateFormat('dd.MM.yyyy').format(competition.startDate)}',
                          ),
                          Row(
                            children: [
                              Chip(
                                label: Text(competition.isActive ? 'Активно' : 'Завершено'),
                                backgroundColor: competition.isActive
                                    ? Colors.green[100]
                                    : Colors.grey[300],
                              ),
                              const SizedBox(width: 4),
                              Chip(
                                label: Text(competition.isRegistrationOpen
                                    ? 'Регистрация открыта'
                                    : 'Регистрация закрыта'),
                                backgroundColor: competition.isRegistrationOpen
                                    ? Colors.blue[100]
                                    : Colors.red[100],
                              ),
                            ],
                          ),
                        ],
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _openCompetitionV2(competition),
                    ),
                  );
                }
              },
            );
          },
        );
      },
    );
  }

  void _openCompetition(Competition competition) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CompetitionDetailScreen(competition: competition),
      ),
    );
  }

  void _openCompetitionV2(v2.Competition competition) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CompetitionDetailV2Screen(
          competitionId: competition.id,
        ),
      ),
    );
  }

  void _openServerMode() async {
    // Показываем диалог выбора соревнования для сервера
    if (_competitionServiceV2 == null || _storageService == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Сервисы не инициализированы'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    // Получаем активные соревнования
    final competitions = _storageService!.competitionsBox.values
        .where((c) => c.isActive)
        .toList();

    if (competitions.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Нет активных соревнований для запуска сервера'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    // Если одно соревнование - открываем сразу
    if (competitions.length == 1) {
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ServerModeScreen(
              competitionId: competitions.first.id,
            ),
          ),
        );
      }
    } else {
      // Показываем диалог выбора
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Выберите соревнование'),
            content: SizedBox(
              width: double.maxFinite,
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: competitions.length,
                itemBuilder: (context, index) {
                  final competition = competitions[index];
                  return ListTile(
                    title: Text(competition.name),
                    subtitle: competition.location != null
                        ? Text(competition.location!)
                        : null,
                    onTap: () {
                      Navigator.pop(context);
                      if (mounted) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ServerModeScreen(
                              competitionId: competition.id,
                            ),
                          ),
                        );
                      }
                    },
                  );
                },
              ),
            ),
          ),
        );
      }
    }
  }

  void _openNetworkMode() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const NetworkModeScreen(),
      ),
    );
  }

  void _openClientMode() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ClientModeScreen(),
      ),
    );
  }

  void _registerParticipant() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const RegisterParticipantScreen(),
      ),
    );
    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Участник зарегистрирован')),
      );
    }
  }

  void _openParticipantCatches() async {
    // Показываем диалог выбора соревнования
    if (!_isInitialized || _competitionServiceV2 == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Сервисы не инициализированы')),
      );
      return;
    }

    final competitions = await _competitionServiceV2!.getActive();
    if (competitions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Нет активных соревнований')),
      );
      return;
    }

    v2.Competition? selectedCompetition;
    if (competitions.length == 1) {
      selectedCompetition = competitions.first;
    } else {
      selectedCompetition = await showDialog<v2.Competition>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Выберите соревнование'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: competitions.length,
              itemBuilder: (context, index) {
                final competition = competitions[index];
                return ListTile(
                  title: Text(competition.name),
                  subtitle: competition.location != null
                      ? Text(competition.location!)
                      : null,
                  onTap: () => Navigator.pop(context, competition),
                );
              },
            ),
          ),
        ),
      );
    }

    if (selectedCompetition != null && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SelectParticipantScreen(
            competitionId: selectedCompetition!.id,
          ),
        ),
      );
    }
  }
}
