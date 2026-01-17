import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'dart:math';
import '../models/competition_v2.dart';
import '../models/participant_v2.dart';
import '../models/fish_type.dart';
import '../services/storage_service.dart';
import '../services/competition_service.dart';
import '../services/participant_service.dart';
import 'participant_catch_screen.dart';
import 'competition_results_v2_screen.dart';
import 'competition_qr_screen.dart';
import 'create_competition_v2_screen.dart';

/// Экран деталей соревнования (v2 модель)
/// Показывает информацию о соревновании, участниках и кнопки управления
class CompetitionDetailV2Screen extends StatefulWidget {
  final String competitionId;

  const CompetitionDetailV2Screen({
    super.key,
    required this.competitionId,
  });

  @override
  State<CompetitionDetailV2Screen> createState() => _CompetitionDetailV2ScreenState();
}

class _CompetitionDetailV2ScreenState extends State<CompetitionDetailV2Screen> {
  StorageService? _storageService;
  CompetitionService? _competitionService;
  ParticipantService? _participantService;
  bool _isInitialized = false;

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
      _participantService = ParticipantService(_storageService!);
      setState(() {
        _isInitialized = true;
      });
    } catch (e) {
      debugPrint('Ошибка инициализации: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized || _storageService == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Загрузка...')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Детали соревнования'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Редактировать информацию',
            onPressed: () => _editCompetition(),
          ),
          IconButton(
            icon: const Icon(Icons.qr_code),
            tooltip: 'QR-код соревнования',
            onPressed: () => _showQRCode(),
          ),
          IconButton(
            icon: const Icon(Icons.emoji_events),
            tooltip: 'Результаты',
            onPressed: () => _showResults(),
          ),
          IconButton(
            icon: const Icon(Icons.cancel_outlined),
            tooltip: 'Отменить соревнование',
            onPressed: () => _showCancelCompetitionDialog(),
          ),
        ],
      ),
      body: ValueListenableBuilder<Box<Competition>>(
        valueListenable: _storageService!.competitionsBox.listenable(),
        builder: (context, box, _) {
          final competition = box.get(widget.competitionId);
          if (competition == null) {
            return const Center(child: Text('Соревнование не найдено'));
          }

          return Column(
            children: [
              // Информация о соревновании
              Container(
                padding: const EdgeInsets.all(16),
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      competition.name,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Место проведения
                    Row(
                      children: [
                        Icon(Icons.location_on, size: 18, color: Colors.grey[600]),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            competition.location ?? 'Место не указано',
                            style: TextStyle(
                              fontSize: 16,
                              color: competition.location != null
                                  ? null
                                  : Colors.grey[600],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Дисциплина
                    Row(
                      children: [
                        Icon(Icons.sports, size: 18, color: Colors.grey[600]),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            competition.discipline ?? 'Дисциплина не указана',
                            style: TextStyle(
                              fontSize: 16,
                              color: competition.discipline != null
                                  ? null
                                  : Colors.grey[600],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Дата начала
                    Row(
                      children: [
                        Icon(Icons.access_time, size: 18, color: Colors.grey[600]),
                        const SizedBox(width: 8),
                        Text(
                          'Начало: ${DateFormat('dd.MM.yyyy HH:mm').format(competition.startDate)}',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                    if (competition.endDate != null)
                      Text(
                        'Дата окончания: ${DateFormat('dd.MM.yyyy HH:mm').format(competition.endDate!)}',
                        style: const TextStyle(fontSize: 14),
                      ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Chip(
                          label: Text(competition.isActive ? 'Активно' : 'Завершено'),
                          backgroundColor: competition.isActive
                              ? Colors.green[100]
                              : Colors.grey[300],
                        ),
                        const SizedBox(width: 8),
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
              ),
              // Секция с видами рыб и баллами
              if (competition.allowedFishTypeIds.isNotEmpty)
                ValueListenableBuilder<Box<FishType>>(
                  valueListenable: _storageService!.fishTypesBox.listenable(),
                  builder: (context, fishTypesBox, _) {
                    final allFishTypes = fishTypesBox.values.toList();
                    final competitionFishTypes = allFishTypes
                        .where((ft) => competition.allowedFishTypeIds.contains(ft.id))
                        .toList();

                    if (competitionFishTypes.isEmpty) {
                      return const SizedBox.shrink();
                    }

                    return Container(
                      padding: const EdgeInsets.all(16),
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.set_meal, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                'Виды рыб и баллы',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ...competitionFishTypes.map((fishType) => Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: Colors.blue[100],
                                    child: const Icon(Icons.set_meal, color: Colors.blue),
                                  ),
                                  title: Text(
                                    fishType.name,
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  trailing: Text(
                                    '${fishType.pointsPerPiece} ${fishType.pointsPerPiece == 1 ? 'балл' : fishType.pointsPerPiece >= 2 && fishType.pointsPerPiece <= 4 ? 'балла' : 'баллов'}/шт',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blue[700],
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                              )),
                        ],
                      ),
                    );
                  },
                ),
              // Кнопки управления регистрацией и жеребьевкой
              if (competition.isActive)
                ValueListenableBuilder<Box<Competition>>(
                  valueListenable: _storageService!.competitionsBox.listenable(),
                  builder: (context, competitionsBox, _) {
                    // Получаем актуальное соревнование из box
                    final currentCompetition = competitionsBox.get(widget.competitionId);
                    if (currentCompetition == null || !currentCompetition.isActive) {
                      return const SizedBox.shrink();
                    }
                    
                    return ValueListenableBuilder<Box<Participant>>(
                      valueListenable: _storageService!.participantsBox.listenable(),
                      builder: (context, participantsBox, _) {
                        // Получаем участников из box
                        final allParticipants = participantsBox.values.toList();
                        final participants = allParticipants
                            .where((p) => currentCompetition.participantIds.contains(p.id))
                            .toList();
                        
                        if (participants.isEmpty) {
                          return const SizedBox.shrink();
                        }

                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          color: Theme.of(context).colorScheme.surfaceContainerHighest,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              if (currentCompetition.isRegistrationOpen)
                                ElevatedButton.icon(
                                  onPressed: () => _closeRegistration(currentCompetition),
                                  icon: const Icon(Icons.lock),
                                  label: const Text('Закончить регистрацию'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ElevatedButton.icon(
                                onPressed: participants.any((p) => p.drawPlace != null)
                                    ? () => _showDrawResults(currentCompetition, participants)
                                    : () => _performDraw(currentCompetition, participants),
                                icon: Icon(participants.any((p) => p.drawPlace != null)
                                    ? Icons.visibility
                                    : Icons.shuffle),
                                label: Text(participants.any((p) => p.drawPlace != null)
                                    ? 'Результаты жеребьевки'
                                    : 'Жеребьевка'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.purple,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              // Заголовок секции участников
              Container(
                padding: const EdgeInsets.all(16),
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: Row(
                  children: [
                    const Icon(Icons.people),
                    const SizedBox(width: 8),
                    Text(
                      'Участники',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ],
                ),
              ),
              // Содержимое участников
              Expanded(
                child: ValueListenableBuilder<Box<Participant>>(
                  valueListenable: _storageService!.participantsBox.listenable(),
                  builder: (context, participantsBox, _) {
                    // Получаем участников из box
                    final allParticipants = participantsBox.values.toList();
                    final participants = allParticipants
                        .where((p) => competition.participantIds.contains(p.id))
                        .toList();
                    return _buildParticipantsTab(competition, participants);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }


  Widget _buildParticipantsTab(Competition competition, List<Participant> participants) {
    if (participants.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Нет участников',
              style: TextStyle(fontSize: 18, color: Colors.grey[600]),
            ),
            if (competition.isRegistrationOpen && competition.isActive) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () {
                  // TODO: Добавить экран добавления участников
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Функция добавления участников будет добавлена')),
                  );
                },
                icon: const Icon(Icons.person_add),
                label: const Text('Добавить участников'),
              ),
            ],
          ],
        ),
      );
    }

    // Сортируем участников: сначала по месту в жеребьевке, если есть
    final sortedParticipants = List<Participant>.from(participants)
      ..sort((a, b) {
        if (a.drawPlace != null && b.drawPlace != null) {
          return a.drawPlace!.compareTo(b.drawPlace!);
        }
        if (a.drawPlace != null) return -1;
        if (b.drawPlace != null) return 1;
        return a.name.compareTo(b.name);
      });

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: sortedParticipants.length,
      itemBuilder: (context, index) {
        final participant = sortedParticipants[index];
        final drawPlace = participant.drawPlace;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: drawPlace == 1
                  ? Colors.amber[100]
                  : drawPlace != null && drawPlace <= 3
                      ? Colors.blue[100]
                      : Colors.grey[200],
              child: drawPlace == 1
                  ? Icon(Icons.emoji_events, color: Colors.amber[700])
                  : drawPlace != null
                      ? Text(
                          drawPlace.toString(),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: drawPlace <= 3 ? Colors.blue[700] : Colors.grey[700],
                          ),
                        )
                      : Text(participant.name[0].toUpperCase()),
            ),
            title: Text(
              participant.fullName,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: drawPlace != null
                ? Text(
                    'Место в жеребьевке: $drawPlace',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: drawPlace == 1
                          ? Colors.amber[700]
                          : drawPlace <= 3
                              ? Colors.blue[700]
                              : Colors.grey[600],
                    ),
                  )
                : null,
            trailing: IconButton(
              icon: const Icon(Icons.set_meal),
              tooltip: 'Мои уловы',
              onPressed: () => _openParticipantCatches(participant.id),
            ),
          ),
        );
      },
    );
  }

  void _editCompetition() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateCompetitionV2Screen(
          competitionId: widget.competitionId,
        ),
      ),
    ).then((updated) {
      if (updated == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Информация о соревновании обновлена'),
            backgroundColor: Colors.green,
          ),
        );
      }
    });
  }

  void _showQRCode() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CompetitionQRScreen(
          competitionId: widget.competitionId,
        ),
      ),
    );
  }

  void _showResults() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CompetitionResultsV2Screen(
          competitionId: widget.competitionId,
        ),
      ),
    );
  }

  void _openParticipantCatches(String participantId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ParticipantCatchScreen(
          competitionId: widget.competitionId,
          participantId: participantId,
        ),
      ),
    );
  }

  /// Показывает диалог подтверждения отмены соревнования
  Future<void> _showCancelCompetitionDialog() async {
    final competition = await _competitionService!.getById(widget.competitionId);
    if (competition == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Отменить соревнование?'),
        content: const Text('Вы действительно хотите отменить соревнование?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Нет'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Да'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      if (mounted) {
        await _cancelCompetition();
      }
    }
  }

  /// Отменяет соревнование (удаляет его)
  Future<void> _cancelCompetition() async {
    if (_competitionService == null) return;

    try {
      final deleted = await _competitionService!.delete(widget.competitionId);
      if (deleted && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Соревнование отменено'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Не удалось отменить соревнование'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка при отмене соревнования: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _closeRegistration(Competition competition) {
    if (_competitionService == null) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Закончить регистрацию?'),
        content: const Text(
            'После закрытия регистрации новые участники не смогут зарегистрироваться на соревнование.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () async {
              final updated = competition.copyWith(isRegistrationOpen: false);
              await _competitionService!.update(updated);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Регистрация закрыта'),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Закрыть регистрацию'),
          ),
        ],
      ),
    );
  }

  void _performDraw(Competition competition, List<Participant> participants) {
    if (participants.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Нет участников для жеребьевки')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Провести жеребьевку?'),
        content: Text('Будет проведена жеребьевка мест среди ${participants.length} участников.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              if (context.mounted) {
                Navigator.pop(context);
                _executeDraw(competition, participants);
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.purple),
            child: const Text('Провести жеребьевку'),
          ),
        ],
      ),
    );
  }

  Future<void> _executeDraw(Competition competition, List<Participant> participants) async {
    if (_participantService == null) return;

    // Создаем список участников и перемешиваем его
    final shuffled = List<Participant>.from(participants)..shuffle(Random());

    // Назначаем места и обновляем участников
    for (int i = 0; i < shuffled.length; i++) {
      final participant = shuffled[i];
      final updated = participant.copyWith(drawPlace: i + 1);
      await _participantService!.update(updated);
    }

    // Показываем результаты после небольшой задержки, чтобы UI успел обновиться
    if (mounted) {
      await Future.delayed(const Duration(milliseconds: 100));
      // Получаем обновленных участников из box
      final allParticipants = _storageService!.participantsBox.values.toList();
      final updatedParticipants = allParticipants
          .where((p) => competition.participantIds.contains(p.id))
          .toList();
      _showDrawResults(competition, updatedParticipants);
    }
  }

  void _showDrawResults(Competition competition, List<Participant> participants) {
    // Сортируем участников по месту в жеребьевке
    final sortedParticipants = List<Participant>.from(participants)
      ..sort((a, b) {
        final placeA = a.drawPlace ?? 999;
        final placeB = b.drawPlace ?? 999;
        return placeA.compareTo(placeB);
      });

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Результаты жеребьевки'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: sortedParticipants.length,
            itemBuilder: (context, index) {
              final participant = sortedParticipants[index];
              final place = participant.drawPlace ?? 0;

              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: place == 1
                        ? Colors.amber[100]
                        : place <= 3
                            ? Colors.blue[100]
                            : Colors.grey[200],
                    child: Text(
                      place.toString(),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: place == 1
                            ? Colors.amber[900]
                            : place <= 3
                                ? Colors.blue[900]
                                : Colors.grey[700],
                      ),
                    ),
                  ),
                  title: Text(
                    participant.fullName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  trailing: Text(
                    'Место $place',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: place == 1
                          ? Colors.amber[700]
                          : place <= 3
                              ? Colors.blue[700]
                              : Colors.grey[600],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Закрыть'),
          ),
          if (!participants.any((p) => p.drawPlace != null))
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _executeDraw(competition, participants);
              },
              style: TextButton.styleFrom(foregroundColor: Colors.purple),
              child: const Text('Повторить жеребьевку'),
            ),
        ],
      ),
    );
  }
}
