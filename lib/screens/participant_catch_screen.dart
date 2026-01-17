import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/competition_v2.dart';
import '../models/participant_v2.dart';
import '../models/fish_type.dart';
import '../models/catch_record.dart';
import '../services/storage_service.dart';
import '../services/competition_service.dart';
import '../services/fish_type_service.dart';
import '../services/catch_record_service.dart';

/// Экран для участника соревнования
/// Позволяет вводить уловы, видеть таблицу своих уловов и общую сумму очков
class ParticipantCatchScreen extends StatefulWidget {
  final String competitionId;
  final String participantId;

  const ParticipantCatchScreen({
    super.key,
    required this.competitionId,
    required this.participantId,
  });

  @override
  State<ParticipantCatchScreen> createState() => _ParticipantCatchScreenState();
}

class _ParticipantCatchScreenState extends State<ParticipantCatchScreen> {
  StorageService? _storageService;
  CompetitionService? _competitionService;
  FishTypeService? _fishTypeService;
  CatchRecordService? _catchRecordService;
  bool _isInitialized = false;

  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  final _notesController = TextEditingController();

  FishType? _selectedFishType;
  DateTime _selectedDateTime = DateTime.now();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _initializeServices() async {
    try {
      _storageService = StorageService();
      await _storageService!.init();
      _competitionService = CompetitionService(_storageService!);
      _fishTypeService = FishTypeService(_storageService!);
      _catchRecordService = CatchRecordService(_storageService!);
      setState(() {
        _isInitialized = true;
      });
    } catch (e) {
      debugPrint('Ошибка инициализации: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка инициализации: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized || _storageService == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Мои уловы')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Мои уловы'),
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
              final participant = participantsBox.get(widget.participantId);
              if (participant == null) {
                return const Center(child: Text('Участник не найден'));
              }

              return ValueListenableBuilder<Box<CatchRecord>>(
                valueListenable: _storageService!.catchRecordsBox.listenable(),
                builder: (context, catchRecordsBox, _) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Информация об участнике
                        Card(
                          color: Colors.blue[50],
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                Text(
                                  participant.fullName,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Соревнование: ${competition.name}',
                                  style: TextStyle(color: Colors.grey[700]),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        // Форма добавления улова
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const Text(
                                    'Добавить улов',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  FutureBuilder<List<FishType>>(
                                    future: _getAllowedFishTypes(competition),
                                    builder: (context, snapshot) {
                                      if (!snapshot.hasData) {
                                        return const CircularProgressIndicator();
                                      }
                                      final fishTypes = snapshot.data!;
                                      if (fishTypes.isEmpty) {
                                        return const Text(
                                          'Нет доступных видов рыб',
                                          style: TextStyle(color: Colors.grey),
                                        );
                                      }
                                      return DropdownButtonFormField<FishType>(
                                        value: _selectedFishType,
                                        decoration: const InputDecoration(
                                          labelText: 'Вид рыбы *',
                                          border: OutlineInputBorder(),
                                          prefixIcon: Icon(Icons.set_meal),
                                        ),
                                        items: fishTypes.map((fishType) {
                                          return DropdownMenuItem<FishType>(
                                            value: fishType,
                                            child: Text(
                                              '${fishType.name} (${fishType.pointsPerPiece} очков/шт)',
                                            ),
                                          );
                                        }).toList(),
                                        onChanged: (fishType) {
                                          setState(() {
                                            _selectedFishType = fishType;
                                          });
                                        },
                                        validator: (value) {
                                          if (value == null) {
                                            return 'Выберите вид рыбы';
                                          }
                                          return null;
                                        },
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 16),
                                  TextFormField(
                                    controller: _quantityController,
                                    decoration: const InputDecoration(
                                      labelText: 'Количество (штук) *',
                                      border: OutlineInputBorder(),
                                      prefixIcon: Icon(Icons.numbers),
                                      suffixText: 'шт',
                                    ),
                                    keyboardType: TextInputType.number,
                                    validator: (value) {
                                      if (value == null || value.trim().isEmpty) {
                                        return 'Введите количество';
                                      }
                                      final quantity = int.tryParse(value.trim());
                                      if (quantity == null || quantity <= 0) {
                                        return 'Введите корректное количество';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 16),
                                  InkWell(
                                    onTap: () => _selectDateTime(),
                                    child: InputDecorator(
                                      decoration: const InputDecoration(
                                        labelText: 'Время улова *',
                                        border: OutlineInputBorder(),
                                        prefixIcon: Icon(Icons.access_time),
                                      ),
                                      child: Text(
                                        DateFormat('dd.MM.yyyy HH:mm')
                                            .format(_selectedDateTime),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  TextFormField(
                                    controller: _notesController,
                                    decoration: const InputDecoration(
                                      labelText: 'Заметки',
                                      border: OutlineInputBorder(),
                                      prefixIcon: Icon(Icons.note),
                                    ),
                                    maxLines: 2,
                                  ),
                                  const SizedBox(height: 16),
                                  // Предварительный расчет очков
                                  if (_selectedFishType != null &&
                                      _quantityController.text.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.green[50],
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: Colors.green[200]!),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          const Text(
                                            'Очки за этот улов:',
                                            style: TextStyle(fontWeight: FontWeight.bold),
                                          ),
                                          Text(
                                            _calculatePoints().toString(),
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.green[700],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  const SizedBox(height: 16),
                                  ElevatedButton.icon(
                                    onPressed: _isLoading ? null : _addCatch,
                                    icon: _isLoading
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Icon(Icons.add),
                                    label: Text(_isLoading ? 'Сохранение...' : 'Добавить улов'),
                                    style: ElevatedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(vertical: 16),
                                      backgroundColor: Colors.green,
                                      foregroundColor: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        // Таблица уловов
                        _buildCatchesTable(competition, participant),
                      ],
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

  Future<List<FishType>> _getAllowedFishTypes(Competition competition) async {
    if (_fishTypeService == null) return [];
    final allFishTypes = await _fishTypeService!.getAll();
    if (competition.allowedFishTypeIds.isEmpty) {
      return allFishTypes;
    }
    return allFishTypes
        .where((ft) => competition.allowedFishTypeIds.contains(ft.id))
        .toList();
  }

  int _calculatePoints() {
    if (_selectedFishType == null || _quantityController.text.isEmpty) {
      return 0;
    }
    final quantity = int.tryParse(_quantityController.text.trim());
    if (quantity == null || quantity <= 0) {
      return 0;
    }
    return quantity * _selectedFishType!.pointsPerPiece;
  }

  Future<void> _selectDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDateTime,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (date == null) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDateTime),
    );
    if (time == null) return;

    setState(() {
      _selectedDateTime = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _addCatch() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedFishType == null || _catchRecordService == null) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final quantity = int.parse(_quantityController.text.trim());
      final catchId = DateTime.now().millisecondsSinceEpoch.toString();

      final catchRecord = CatchRecord(
        id: catchId,
        participantId: widget.participantId,
        fishTypeId: _selectedFishType!.id,
        quantity: quantity,
        caughtAt: _selectedDateTime,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        competitionId: widget.competitionId,
      );

      await _catchRecordService!.create(catchRecord);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Улов добавлен! Очки: ${_calculatePoints()}',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }

      // Очищаем форму
      _quantityController.clear();
      _notesController.clear();
      setState(() {
        _selectedFishType = null;
        _selectedDateTime = DateTime.now();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка добавления улова: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildCatchesTable(Competition competition, Participant participant) {
    return FutureBuilder<List<CatchRecord>>(
      future: _catchRecordService!.getByParticipantAndCompetition(
        widget.participantId,
        widget.competitionId,
      ),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final catches = snapshot.data!;
        if (catches.isEmpty) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(Icons.set_meal, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'Пока нет уловов',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // Получаем виды рыб для расчета очков
        return FutureBuilder<Map<String, FishType>>(
          future: _getFishTypesMap(),
          builder: (context, fishTypesSnapshot) {
            if (!fishTypesSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final fishTypesMap = fishTypesSnapshot.data!;
            int totalPoints = 0;

            // Сортируем уловы по времени (новые первые)
            final sortedCatches = List<CatchRecord>.from(catches)
              ..sort((a, b) => b.caughtAt.compareTo(a.caughtAt));

            return Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(Icons.table_chart, color: Colors.blue),
                        const SizedBox(width: 8),
                        const Text(
                          'Мои уловы',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green[100],
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            'Итого: ${_calculateTotalPoints(sortedCatches, fishTypesMap)} очков',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.green[900],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  DataTable(
                    columns: const [
                      DataColumn(label: Text('Вид рыбы')),
                      DataColumn(label: Text('Кол-во (шт)'), numeric: true),
                      DataColumn(label: Text('Очки'), numeric: true),
                      DataColumn(label: Text('Время')),
                    ],
                    rows: sortedCatches.map((catchRecord) {
                      final fishType = fishTypesMap[catchRecord.fishTypeId];
                      final points = catchRecord.quantity *
                          (fishType?.pointsPerPiece ?? 0);
                      totalPoints += points;

                      return DataRow(
                        cells: [
                          DataCell(Text(fishType?.name ?? 'Неизвестно')),
                          DataCell(Text(catchRecord.quantity.toString())),
                          DataCell(Text(
                            points.toString(),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          )),
                          DataCell(Text(
                            DateFormat('dd.MM HH:mm').format(catchRecord.caughtAt),
                          )),
                        ],
                      );
                    }).toList(),
                  ),
                  const Divider(height: 1),
                  Container(
                    padding: const EdgeInsets.all(16),
                    color: Colors.green[50],
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Общая сумма очков:',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          totalPoints.toString(),
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.green[900],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<Map<String, FishType>> _getFishTypesMap() async {
    if (_fishTypeService == null) return {};
    final fishTypes = await _fishTypeService!.getAll();
    return {for (var ft in fishTypes) ft.id: ft};
  }

  int _calculateTotalPoints(
    List<CatchRecord> catches,
    Map<String, FishType> fishTypesMap,
  ) {
    int total = 0;
    for (final catchRecord in catches) {
      final fishType = fishTypesMap[catchRecord.fishTypeId];
      if (fishType != null) {
        total += catchRecord.quantity * fishType.pointsPerPiece;
      }
    }
    return total;
  }
}
