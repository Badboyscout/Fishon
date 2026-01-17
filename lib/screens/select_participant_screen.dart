import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/competition_v2.dart';
import '../models/participant_v2.dart';
import '../services/storage_service.dart';
import '../services/competition_service.dart';
import '../services/participant_service.dart';
import 'participant_catch_screen.dart';

/// Экран выбора участника для просмотра/ввода уловов
class SelectParticipantScreen extends StatefulWidget {
  final String competitionId;

  const SelectParticipantScreen({
    super.key,
    required this.competitionId,
  });

  @override
  State<SelectParticipantScreen> createState() => _SelectParticipantScreenState();
}

class _SelectParticipantScreenState extends State<SelectParticipantScreen> {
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
        appBar: AppBar(title: const Text('Выбор участника')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Выберите участника'),
      ),
      body: ValueListenableBuilder<Box<Competition>>(
        valueListenable: _storageService!.competitionsBox.listenable(),
        builder: (context, competitionsBox, _) {
          final competition = competitionsBox.get(widget.competitionId);
          if (competition == null) {
            return const Center(child: Text('Соревнование не найдено'));
          }

          return ValueListenableBuilder<Box<Participant>>(
            valueListenable: _storageService!.participantsBox.listenable(),
            builder: (context, participantsBox, _) {
              final allParticipants = participantsBox.values.toList();
              final participants = allParticipants
                  .where((p) => competition.participantIds.contains(p.id))
                  .toList();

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
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: participants.length,
                itemBuilder: (context, index) {
                  final participant = participants[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: CircleAvatar(
                        child: Text(participant.name[0].toUpperCase()),
                      ),
                      title: Text(
                        participant.fullName,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: participant.contactInfo != null
                          ? Text(participant.contactInfo!)
                          : null,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ParticipantCatchScreen(
                              competitionId: widget.competitionId,
                              participantId: participant.id,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
