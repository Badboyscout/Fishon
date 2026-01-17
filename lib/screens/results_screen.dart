import 'package:flutter/material.dart';
import '../models/competition.dart';
import '../models/participant.dart';

class ResultsScreen extends StatelessWidget {
  final Competition competition;

  const ResultsScreen({super.key, required this.competition});

  @override
  Widget build(BuildContext context) {
    if (competition.participants.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Результаты')),
        body: const Center(child: Text('Нет участников')),
      );
    }

    // Сортируем участников по очкам (больше очков - выше)
    final sortedParticipants = List<Participant>.from(competition.participants)
      ..sort((a, b) {
        final scoreA = competition.getParticipantScore(a.id);
        final scoreB = competition.getParticipantScore(b.id);
        return scoreB.compareTo(scoreA);
      });

    final winner = competition.getWinner();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Результаты'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (winner != null) ...[
            Card(
              color: Colors.amber[50],
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(
                      Icons.emoji_events,
                      size: 64,
                      color: Colors.amber[700],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Победитель!',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.amber[900],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      winner.name,
                      style: TextStyle(
                        fontSize: 20,
                        color: Colors.amber[800],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${competition.getParticipantScore(winner.id).toStringAsFixed(1)} г',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.amber[700],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
          const Text(
            'Таблица результатов',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ...sortedParticipants.asMap().entries.map((entry) {
            final index = entry.key;
            final participant = entry.value;
            final score = competition.getParticipantScore(participant.id);
            final catches = competition.getParticipantCatches(participant.id);

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              color: index == 0 ? Colors.amber[50] : null,
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: index == 0
                      ? Colors.amber[200]
                      : index == 1
                          ? Colors.grey[300]
                          : index == 2
                              ? Colors.brown[200]
                              : Colors.blue[100],
                  child: index == 0
                      ? Icon(Icons.emoji_events, color: Colors.amber[900])
                      : index == 1
                          ? Icon(Icons.looks_two, color: Colors.grey[700])
                          : index == 2
                              ? Icon(Icons.looks_3, color: Colors.brown[700])
                              : Text(
                                  '${index + 1}',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                ),
                title: Text(
                  participant.name,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: index == 0 ? Colors.amber[900] : null,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Уловов: ${catches.length}'),
                    if (catches.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      ...catches.take(3).map((c) => Text(
                            '• ${c.fishType} - ${c.weight.toStringAsFixed(1)} г',
                            style: const TextStyle(fontSize: 12),
                          )),
                      if (catches.length > 3)
                        Text(
                          '... и еще ${catches.length - 3}',
                          style: TextStyle(
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                            color: Colors.grey[600],
                          ),
                        ),
                    ],
                  ],
                ),
                trailing: Text(
                  '${score.toStringAsFixed(1)} г',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: index == 0 ? Colors.amber[800] : null,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
