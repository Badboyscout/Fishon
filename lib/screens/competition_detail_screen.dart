import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import '../models/competition.dart';
import '../models/participant.dart';
import '../models/catch.dart';
import '../services/competition_service_old.dart';
import 'add_catch_screen.dart';
import 'results_screen.dart';
import 'create_competition_screen.dart';

class CompetitionDetailScreen extends StatefulWidget {
  final Competition competition;

  const CompetitionDetailScreen({super.key, required this.competition});

  @override
  State<CompetitionDetailScreen> createState() => _CompetitionDetailScreenState();
}

class _CompetitionDetailScreenState extends State<CompetitionDetailScreen> {
  final CompetitionServiceOld _competitionService = CompetitionServiceOld();
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.competition.name),
        actions: [
          if (widget.competition.isActive)
            IconButton(
              icon: const Icon(Icons.emoji_events),
              tooltip: 'Результаты',
              onPressed: () => _showResults(),
            ),
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Редактировать',
            onPressed: () => _editCompetition(),
          ),
        ],
      ),
      body: ValueListenableBuilder<Box<Competition>>(
        valueListenable: Hive.box<Competition>('competitions').listenable(),
        builder: (context, box, _) {
          final competition = box.get(widget.competition.id);
          if (competition == null) {
            return const Center(child: Text('Соревнование не найдено'));
          }

          return Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Дата начала: ${DateFormat('dd.MM.yyyy HH:mm').format(competition.startDate)}',
                            style: const TextStyle(fontSize: 14),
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
                                label: Text(competition.isRegistrationOpen ? 'Регистрация открыта' : 'Регистрация закрыта'),
                                backgroundColor: competition.isRegistrationOpen 
                                    ? Colors.blue[100] 
                                    : Colors.red[100],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (competition.isActive)
                      ElevatedButton.icon(
                        onPressed: () => _finishCompetition(),
                        icon: const Icon(Icons.stop),
                        label: const Text('Завершить'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.white,
                        ),
                      ),
                  ],
                ),
              ),
              // Кнопки управления регистрацией и жеребьевкой
              if (competition.isActive && competition.participants.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      if (competition.isRegistrationOpen)
                        ElevatedButton.icon(
                          onPressed: () => _closeRegistration(competition),
                          icon: const Icon(Icons.lock),
                          label: const Text('Закончить регистрацию'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ElevatedButton.icon(
                        onPressed: competition.participants.any((p) => p.drawPlace != null)
                            ? () => _showDrawResults(competition)
                            : () => _performDraw(competition),
                        icon: Icon(competition.participants.any((p) => p.drawPlace != null)
                            ? Icons.visibility
                            : Icons.shuffle),
                        label: Text(competition.participants.any((p) => p.drawPlace != null)
                            ? 'Результаты жеребьевки'
                            : 'Жеребьевка'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.purple,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              TabBar(
                tabs: const [
                  Tab(text: 'Уловы', icon: Icon(Icons.set_meal)),
                  Tab(text: 'Участники', icon: Icon(Icons.people)),
                ],
                onTap: (index) {
                  setState(() {
                    _selectedTab = index;
                  });
                },
              ),
              Expanded(
                child: _selectedTab == 0 ? _buildCatchesTab(competition) : _buildParticipantsTab(competition),
              ),
            ],
          );
        },
      ),
      floatingActionButton: widget.competition.isActive
          ? FloatingActionButton.extended(
              onPressed: () => _addCatch(),
              icon: const Icon(Icons.add),
              label: const Text('Добавить улов'),
            )
          : null,
    );
  }

  Widget _buildCatchesTab(Competition competition) {
    if (competition.catches.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.set_meal, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Пока нет уловов',
              style: TextStyle(fontSize: 18, color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    // Сортируем уловы по времени (новые сверху)
    final sortedCatches = List<Catch>.from(competition.catches)
      ..sort((a, b) => b.caughtAt.compareTo(a.caughtAt));

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: sortedCatches.length,
      itemBuilder: (context, index) {
        final catchItem = sortedCatches[index];
        final participant = competition.participants
            .firstWhere((p) => p.id == catchItem.participantId);
        
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.blue[100],
              child: Icon(Icons.set_meal, color: Colors.blue[700]),
            ),
            title: Text(
              catchItem.fishType,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Участник: ${participant.name}'),
                Text('Вес: ${catchItem.weight.toStringAsFixed(1)} г'),
                Text('Время: ${DateFormat('HH:mm').format(catchItem.caughtAt)}'),
                if (catchItem.notes != null && catchItem.notes!.isNotEmpty)
                  Text('Заметки: ${catchItem.notes}'),
              ],
            ),
            trailing: widget.competition.isActive
                ? PopupMenuButton(
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit, size: 20),
                            SizedBox(width: 8),
                            Text('Редактировать'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete, size: 20, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Удалить', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                    ],
                    onSelected: (value) {
                      if (value == 'edit') {
                        _editCatch(catchItem);
                      } else if (value == 'delete') {
                        _deleteCatch(catchItem.id);
                      }
                    },
                  )
                : null,
          ),
        );
      },
    );
  }

  Widget _buildParticipantsTab(Competition competition) {
    if (competition.participants.isEmpty) {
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
                onPressed: () => _editCompetition(),
                icon: const Icon(Icons.person_add),
                label: const Text('Добавить участников'),
              ),
            ],
          ],
        ),
      );
    }

    // Если есть результаты жеребьевки, сортируем по месту, иначе по очкам
    final sortedParticipants = List<Participant>.from(competition.participants)
      ..sort((a, b) {
        // Если у обоих есть место в жеребьевке, сортируем по месту
        if (a.drawPlace != null && b.drawPlace != null) {
          return a.drawPlace!.compareTo(b.drawPlace!);
        }
        // Иначе сортируем по очкам
        final scoreA = competition.getParticipantScore(a.id);
        final scoreB = competition.getParticipantScore(b.id);
        return scoreB.compareTo(scoreA);
      });

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: sortedParticipants.length,
      itemBuilder: (context, index) {
        final participant = sortedParticipants[index];
        final score = competition.getParticipantScore(participant.id);
        final catches = competition.getParticipantCatches(participant.id);
        final drawPlace = participant.drawPlace;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: drawPlace == 1 
                  ? Colors.amber[100] 
                  : drawPlace != null && drawPlace <= 3 
                      ? Colors.blue[100] 
                      : index == 0 && drawPlace == null
                          ? Colors.amber[100]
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
                      : index == 0 && drawPlace == null
                          ? Icon(Icons.emoji_events, color: Colors.amber[700])
                          : Text(participant.name[0].toUpperCase()),
            ),
            title: Text(
              participant.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (drawPlace != null)
                  Text(
                    'Место в жеребьевке: $drawPlace',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: drawPlace == 1 
                          ? Colors.amber[700] 
                          : drawPlace <= 3 
                              ? Colors.blue[700] 
                              : Colors.grey[600],
                    ),
                  ),
                Text(
                  'Уловов: ${catches.length} | Общий вес: ${score.toStringAsFixed(1)} г',
                ),
              ],
            ),
            trailing: Text(
              '${score.toStringAsFixed(1)} г',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: index == 0 && drawPlace == null ? Colors.amber[700] : null,
              ),
            ),
          ),
        );
      },
    );
  }

  void _addCatch() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddCatchScreen(
          competition: widget.competition,
        ),
      ),
    );
    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Улов добавлен')),
      );
    }
  }

  void _editCatch(Catch catchItem) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddCatchScreen(
          competition: widget.competition,
          catchItem: catchItem,
        ),
      ),
    );
    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Улов обновлен')),
      );
    }
  }

  void _deleteCatch(String catchId) {
    _competitionService.deleteCatch(widget.competition.id, catchId);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Улов удален')),
    );
  }

  void _editCompetition() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateCompetitionScreen(
          competition: widget.competition,
        ),
      ),
    );
    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Соревнование обновлено')),
      );
    }
  }

  void _finishCompetition() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Завершить соревнование?'),
        content: const Text('После завершения нельзя будет добавлять новые уловы.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              _competitionService.finishCompetition(widget.competition.id);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Соревнование завершено')),
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.orange),
            child: const Text('Завершить'),
          ),
        ],
      ),
    );
  }

  void _showResults() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ResultsScreen(competition: widget.competition),
      ),
    );
  }

  void _closeRegistration(Competition competition) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Закончить регистрацию?'),
        content: const Text('После закрытия регистрации новые участники не смогут зарегистрироваться на соревнование.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              final updated = Competition(
                id: competition.id,
                name: competition.name,
                startDate: competition.startDate,
                endDate: competition.endDate,
                isActive: competition.isActive,
                participants: competition.participants,
                catches: competition.catches,
                isRegistrationOpen: false,
              );
              _competitionService.updateCompetition(updated);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Регистрация закрыта')),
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

  void _performDraw(Competition competition) {
    if (competition.participants.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Нет участников для жеребьевки')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Провести жеребьевку?'),
        content: Text('Будет проведена жеребьевка мест среди ${competition.participants.length} участников.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              if (context.mounted) {
                Navigator.pop(context);
                _executeDraw(competition);
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.purple),
            child: const Text('Провести жеребьевку'),
          ),
        ],
      ),
    );
  }

  void _executeDraw(Competition competition) {
    // Создаем список участников и перемешиваем его
    final participants = List<Participant>.from(competition.participants);
    participants.shuffle();

    // Назначаем места
    final updatedParticipants = participants.asMap().entries.map((entry) {
      final index = entry.key;
      final participant = entry.value;
      return participant.copyWith(drawPlace: index + 1);
    }).toList();

    // Обновляем соревнование
    final updated = Competition(
      id: competition.id,
      name: competition.name,
      startDate: competition.startDate,
      endDate: competition.endDate,
      isActive: competition.isActive,
      participants: updatedParticipants,
      catches: competition.catches,
      isRegistrationOpen: competition.isRegistrationOpen,
    );

    _competitionService.updateCompetition(updated);

    // Показываем результаты
    if (mounted) {
      _showDrawResults(updated);
    }
  }

  void _showDrawResults(Competition competition) {
    // Сортируем участников по месту в жеребьевке
    final sortedParticipants = List<Participant>.from(competition.participants)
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
                    participant.name,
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
          if (!competition.participants.any((p) => p.drawPlace != null))
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _executeDraw(competition);
              },
              style: TextButton.styleFrom(foregroundColor: Colors.purple),
              child: const Text('Повторить жеребьевку'),
            ),
        ],
      ),
    );
  }
}
