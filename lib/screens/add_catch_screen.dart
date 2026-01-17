import 'package:flutter/material.dart';
import '../models/competition.dart';
import '../models/catch.dart';
import '../services/competition_service_old.dart';

class AddCatchScreen extends StatefulWidget {
  final Competition competition;
  final Catch? catchItem;

  const AddCatchScreen({
    super.key,
    required this.competition,
    this.catchItem,
  });

  @override
  State<AddCatchScreen> createState() => _AddCatchScreenState();
}

class _AddCatchScreenState extends State<AddCatchScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fishTypeController = TextEditingController();
  final _weightController = TextEditingController();
  final _notesController = TextEditingController();
  final CompetitionServiceOld _competitionService = CompetitionServiceOld();
  String? _selectedParticipantId;
  DateTime _selectedDateTime = DateTime.now();
  bool _isLoading = false;

  // Популярные виды рыб для быстрого выбора
  final List<String> _commonFishTypes = [
    'Окунь',
    'Щука',
    'Лещ',
    'Карась',
    'Плотва',
    'Судак',
    'Карп',
    'Сом',
    'Язь',
    'Голавль',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.catchItem != null) {
      _fishTypeController.text = widget.catchItem!.fishType;
      _weightController.text = widget.catchItem!.weight.toString();
      _notesController.text = widget.catchItem!.notes ?? '';
      _selectedParticipantId = widget.catchItem!.participantId;
      _selectedDateTime = widget.catchItem!.caughtAt;
    } else if (widget.competition.participants.isNotEmpty) {
      _selectedParticipantId = widget.competition.participants.first.id;
    }
  }

  @override
  void dispose() {
    _fishTypeController.dispose();
    _weightController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.catchItem == null ? 'Новый улов' : 'Редактировать улов'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              value: _selectedParticipantId,
              decoration: const InputDecoration(
                labelText: 'Участник',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
              items: widget.competition.participants.map((participant) {
                return DropdownMenuItem(
                  value: participant.id,
                  child: Text(participant.name),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedParticipantId = value;
                });
              },
              validator: (value) {
                if (value == null) {
                  return 'Выберите участника';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _fishTypeController,
              decoration: InputDecoration(
                labelText: 'Вид рыбы',
                hintText: 'Введите вид рыбы',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.set_meal),
                suffixIcon: PopupMenuButton<String>(
                  icon: const Icon(Icons.arrow_drop_down),
                  onSelected: (value) {
                    setState(() {
                      _fishTypeController.text = value;
                    });
                  },
                  itemBuilder: (context) => _commonFishTypes.map((fish) {
                    return PopupMenuItem(
                      value: fish,
                      child: Text(fish),
                    );
                  }).toList(),
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Введите вид рыбы';
                }
                return null;
              },
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _weightController,
              decoration: const InputDecoration(
                labelText: 'Вес (граммы)',
                hintText: 'Например: 500',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.scale),
                suffixText: 'г',
              ),
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Введите вес';
                }
                final weight = double.tryParse(value);
                if (weight == null || weight <= 0) {
                  return 'Введите корректный вес';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.access_time),
              title: const Text('Время улова'),
              subtitle: Text(
                '${_selectedDateTime.day}.${_selectedDateTime.month}.${_selectedDateTime.year} '
                '${_selectedDateTime.hour.toString().padLeft(2, '0')}:${_selectedDateTime.minute.toString().padLeft(2, '0')}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _selectDateTime(),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'Заметки (необязательно)',
                hintText: 'Дополнительная информация',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.note),
              ),
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isLoading ? null : _saveCatch,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(widget.catchItem == null ? 'Добавить' : 'Сохранить'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDateTime,
      firstDate: widget.competition.startDate,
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

  Future<void> _saveCatch() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final weight = double.parse(_weightController.text.trim());

      if (widget.catchItem == null) {
        final catchItem = Catch(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          participantId: _selectedParticipantId!,
          fishType: _fishTypeController.text.trim(),
          weight: weight,
          caughtAt: _selectedDateTime,
          notes: _notesController.text.trim().isEmpty 
              ? null 
              : _notesController.text.trim(),
        );
        await _competitionService.addCatch(widget.competition.id, catchItem);
      } else {
        final updatedCatch = widget.catchItem!.copyWith(
          participantId: _selectedParticipantId!,
          fishType: _fishTypeController.text.trim(),
          weight: weight,
          caughtAt: _selectedDateTime,
          notes: _notesController.text.trim().isEmpty 
              ? null 
              : _notesController.text.trim(),
        );
        await _competitionService.updateCatch(
          widget.competition.id,
          updatedCatch,
        );
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: $e')),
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
}
