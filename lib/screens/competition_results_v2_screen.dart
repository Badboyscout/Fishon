import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/competition_v2.dart';
import '../models/participant_v2.dart';
import '../models/fish_type.dart';
import '../models/catch_record.dart';
import '../services/storage_service.dart';
import '../services/competition_service.dart';
import '../services/participant_service.dart';
import '../services/fish_type_service.dart';
import '../services/catch_record_service.dart';

/// Экран результатов соревнования для организатора
/// Показывает таблицу очков участников и детальные результаты
class CompetitionResultsV2Screen extends StatefulWidget {
  final String competitionId;

  const CompetitionResultsV2Screen({
    super.key,
    required this.competitionId,
  });

  @override
  State<CompetitionResultsV2Screen> createState() =>
      _CompetitionResultsV2ScreenState();
}

class _CompetitionResultsV2ScreenState
    extends State<CompetitionResultsV2Screen> {
  StorageService? _storageService;
  CompetitionService? _competitionService;
  ParticipantService? _participantService;
  FishTypeService? _fishTypeService;
  CatchRecordService? _catchRecordService;
  bool _isInitialized = false;

  bool _showDetailed = false;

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
      _fishTypeService = FishTypeService(_storageService!);
      _catchRecordService = CatchRecordService(_storageService!);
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
        appBar: AppBar(title: const Text('Результаты')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Результаты соревнования'),
        actions: [
          IconButton(
            icon: Icon(_showDetailed ? Icons.view_list : Icons.view_module),
            tooltip: _showDetailed
                ? 'Показать общую таблицу'
                : 'Показать детальные результаты',
            onPressed: () {
              setState(() {
                _showDetailed = !_showDetailed;
              });
            },
          ),
        ],
      ),
      body: ValueListenableBuilder<Box<Competition>>(
        valueListenable: _storageService!.competitionsBox.listenable(),
        builder: (context, competitionsBox, _) {
          final competition = competitionsBox.get(widget.competitionId);
          if (competition == null) {
            return const Center(child: Text('Соревнование не найдено'));
          }

          return _showDetailed
              ? _buildDetailedResults(competition)
              : _buildSummaryTable(competition);
        },
      ),
    );
  }

  Widget _buildSummaryTable(Competition competition) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _calculateResults(competition),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final results = snapshot.data!;
        final participantsData = results['participants'] as List<Map<String, dynamic>>;

        if (participantsData.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.emoji_events, size: 64, color: Colors.grey[400]),
                const SizedBox(height: 16),
                Text(
                  'Нет участников',
                  style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                ),
              ],
            ),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Информация о соревновании
              Card(
                color: Colors.blue[50],
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        competition.name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Chip(
                            label: Text(
                              competition.isActive ? 'Активно' : 'Завершено',
                            ),
                            backgroundColor: competition.isActive
                                ? Colors.green[100]
                                : Colors.grey[300],
                          ),
                          const SizedBox(width: 8),
                          Chip(
                            label: Text(
                              'Участников: ${participantsData.length}',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Таблица результатов
              Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      color: Colors.blue[100],
                      child: const Row(
                        children: [
                          Icon(Icons.emoji_events, color: Colors.blue),
                          SizedBox(width: 8),
                          Text(
                            'Таблица результатов',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    DataTable(
                      columns: const [
                        DataColumn(label: Text('Место')),
                        DataColumn(label: Text('Участник')),
                        DataColumn(label: Text('Очки'), numeric: true),
                        DataColumn(label: Text('Уловов'), numeric: true),
                      ],
                      rows: participantsData.asMap().entries.map((entry) {
                        final index = entry.key;
                        final data = entry.value;
                        final place = index + 1;
                        final participant = data['participant'] as Participant;
                        final totalPoints = data['totalPoints'] as double;
                        final catchesCount = data['catchesCount'] as int;

                        Color? rowColor;
                        if (place == 1) {
                          rowColor = Colors.amber[50];
                        } else if (place == 2) {
                          rowColor = Colors.grey[200];
                        } else if (place == 3) {
                          rowColor = Colors.brown[50];
                        }

                        return DataRow(
                          color: WidgetStateProperty.all(rowColor),
                          cells: [
                            DataCell(
                              Row(
                                children: [
                                  if (place == 1)
                                    Icon(Icons.emoji_events,
                                        color: Colors.amber[700], size: 20),
                                  if (place == 2)
                                    Icon(Icons.emoji_events,
                                        color: Colors.grey[600], size: 20),
                                  if (place == 3)
                                    Icon(Icons.emoji_events,
                                        color: Colors.brown[700], size: 20),
                                  if (place > 3) const SizedBox(width: 20),
                                  Text(
                                    place.toString(),
                                    style: TextStyle(
                                      fontWeight: place <= 3
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            DataCell(
                              Text(
                                participant.fullName,
                                style: TextStyle(
                                  fontWeight: place <= 3
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            ),
                            DataCell(
                              Text(
                                totalPoints.toString(),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: place == 1
                                      ? Colors.amber[900]
                                      : place == 2
                                          ? Colors.grey[800]
                                          : place == 3
                                              ? Colors.brown[900]
                                              : null,
                                ),
                              ),
                            ),
                            DataCell(Text(catchesCount.toString())),
                          ],
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailedResults(Competition competition) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _calculateDetailedResults(competition),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final results = snapshot.data!;
        final participantsData =
            results['participants'] as List<Map<String, dynamic>>;

        if (participantsData.isEmpty) {
          return const Center(child: Text('Нет участников'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: participantsData.length,
          itemBuilder: (context, index) {
            final data = participantsData[index];
            final place = index + 1;
            final participant = data['participant'] as Participant;
            final totalPoints = data['totalPoints'] as double;
            final catches = data['catches'] as List<Map<String, dynamic>>;

            Color? cardColor;
            if (place == 1) {
              cardColor = Colors.amber[50];
            } else if (place == 2) {
              cardColor = Colors.grey[200];
            } else if (place == 3) {
              cardColor = Colors.brown[50];
            }

            return Card(
              color: cardColor,
              margin: const EdgeInsets.only(bottom: 16),
              child: ExpansionTile(
                leading: CircleAvatar(
                  backgroundColor: place == 1
                      ? Colors.amber[100]
                      : place == 2
                          ? Colors.grey[300]
                          : place == 3
                              ? Colors.brown[100]
                              : Colors.blue[100],
                  child: place == 1
                      ? Icon(Icons.emoji_events, color: Colors.amber[900])
                      : place == 2
                          ? Icon(Icons.emoji_events, color: Colors.grey[700])
                          : place == 3
                              ? Icon(Icons.emoji_events, color: Colors.brown[900])
                              : Text(
                                  place.toString(),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue[900],
                                  ),
                                ),
                ),
                title: Text(
                  participant.fullName,
                  style: TextStyle(
                    fontWeight: place <= 3 ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                subtitle: Text(
                  'Место: $place | Очки: ${totalPoints.toString()} | Уловов: ${catches.length}',
                  style: TextStyle(
                    fontWeight: place <= 3 ? FontWeight.bold : FontWeight.normal,
                    color: place == 1
                        ? Colors.amber[900]
                        : place == 2
                            ? Colors.grey[800]
                            : place == 3
                                ? Colors.brown[900]
                                : null,
                  ),
                ),
                children: [
                  if (catches.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Нет уловов'),
                    )
                  else
                    DataTable(
                      columns: const [
                        DataColumn(label: Text('Вид рыбы')),
                        DataColumn(label: Text('Кол-во (шт)'), numeric: true),
                        DataColumn(label: Text('Очки'), numeric: true),
                        DataColumn(label: Text('Время')),
                      ],
                      rows: catches.map((catchData) {
                        return DataRow(
                          cells: [
                            DataCell(Text(catchData['fishTypeName'] as String)),
                            DataCell(Text(
                              (catchData['quantity'] as int).toString(),
                            )),
                            DataCell(Text(
                              (catchData['points'] as int).toString(),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            )),
                            DataCell(Text(
                              DateFormat('dd.MM HH:mm')
                                  .format(catchData['caughtAt'] as DateTime),
                            )),
                          ],
                        );
                      }).toList(),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<Map<String, dynamic>> _calculateResults(Competition competition) async {
    if (_participantService == null ||
        _catchRecordService == null ||
        _fishTypeService == null) {
      return {'participants': <Map<String, dynamic>>[]};
    }

    final participants = await _participantService!.getAll();
    final competitionParticipants = participants
        .where((p) => competition.participantIds.contains(p.id))
        .toList();

    final allCatches =
        await _catchRecordService!.getByCompetition(competition.id);
    final fishTypes = await _fishTypeService!.getAll();
    final fishTypesMap = {for (var ft in fishTypes) ft.id: ft};

    final List<Map<String, dynamic>> participantsData = [];

    for (final participant in competitionParticipants) {
      final participantCatches = allCatches
          .where((c) => c.participantId == participant.id)
          .toList();

      int totalPoints = 0;
      for (final catchRecord in participantCatches) {
        final fishType = fishTypesMap[catchRecord.fishTypeId];
        if (fishType != null) {
          totalPoints += catchRecord.quantity * fishType.pointsPerPiece;
        }
      }

      participantsData.add({
        'participant': participant,
        'totalPoints': totalPoints,
        'catchesCount': participantCatches.length,
      });
    }

    // Сортируем по очкам (от большего к меньшему)
    participantsData.sort((a, b) =>
        (b['totalPoints'] as int).compareTo(a['totalPoints'] as int));

    return {'participants': participantsData};
  }

  Future<Map<String, dynamic>> _calculateDetailedResults(
      Competition competition) async {
    if (_participantService == null ||
        _catchRecordService == null ||
        _fishTypeService == null) {
      return {'participants': <Map<String, dynamic>>[]};
    }

    final participants = await _participantService!.getAll();
    final competitionParticipants = participants
        .where((p) => competition.participantIds.contains(p.id))
        .toList();

    final allCatches =
        await _catchRecordService!.getByCompetition(competition.id);
    final fishTypes = await _fishTypeService!.getAll();
    final fishTypesMap = {for (var ft in fishTypes) ft.id: ft};

    final List<Map<String, dynamic>> participantsData = [];

    for (final participant in competitionParticipants) {
      final participantCatches = allCatches
          .where((c) => c.participantId == participant.id)
          .toList();

      // Сортируем уловы по времени (новые первые)
      participantCatches.sort((a, b) => b.caughtAt.compareTo(a.caughtAt));

      int totalPoints = 0;
      final List<Map<String, dynamic>> catchesData = [];

      for (final catchRecord in participantCatches) {
        final fishType = fishTypesMap[catchRecord.fishTypeId];
        if (fishType != null) {
          final points = catchRecord.quantity * fishType.pointsPerPiece;
          totalPoints += points;
          catchesData.add({
            'fishTypeName': fishType.name,
            'quantity': catchRecord.quantity,
            'points': points,
            'caughtAt': catchRecord.caughtAt,
          });
        }
      }

      participantsData.add({
        'participant': participant,
        'totalPoints': totalPoints,
        'catches': catchesData,
      });
    }

    // Сортируем по очкам (от большего к меньшему)
    participantsData.sort((a, b) =>
        (b['totalPoints'] as double).compareTo(a['totalPoints'] as double));

    return {'participants': participantsData};
  }
}
