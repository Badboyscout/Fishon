import 'package:flutter/material.dart';
import '../models/competition.dart';
import '../models/participant.dart';
import '../services/competition_service_old.dart';

class CreateCompetitionScreen extends StatefulWidget {
  final Competition? competition;

  const CreateCompetitionScreen({super.key, this.competition});

  @override
  State<CreateCompetitionScreen> createState() => _CreateCompetitionScreenState();
}

class _CreateCompetitionScreenState extends State<CreateCompetitionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _participantController = TextEditingController();
  final CompetitionServiceOld _competitionService = CompetitionServiceOld();
  final List<Participant> _participants = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.competition != null) {
      _nameController.text = widget.competition!.name;
      _participants.addAll(widget.competition!.participants);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _participantController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.competition == null 
            ? 'Новое соревнование' 
            : 'Редактировать'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Название соревнования',
                hintText: 'Например: Рыбалка на озере',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.event),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Введите название';
                }
                return null;
              },
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 24),
            const Text(
              'Участники',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _participantController,
                    decoration: const InputDecoration(
                      labelText: 'Имя участника',
                      hintText: 'Введите имя',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                    ),
                    textCapitalization: TextCapitalization.words,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _addParticipant,
                  icon: const Icon(Icons.add_circle),
                  style: IconButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                  ),
                  tooltip: 'Добавить участника',
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_participants.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue[700]),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text('Добавьте участников соревнования'),
                      ),
                    ],
                  ),
                ),
              )
            else
              ..._participants.map((participant) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        child: Text(participant.name[0].toUpperCase()),
                      ),
                      title: Text(participant.name),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _removeParticipant(participant.id),
                      ),
                    ),
                  )),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isLoading ? null : _saveCompetition,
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
                  : Text(widget.competition == null ? 'Создать' : 'Сохранить'),
            ),
          ],
        ),
      ),
    );
  }

  void _addParticipant() {
    final name = _participantController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введите имя участника')),
      );
      return;
    }

    if (_participants.any((p) => p.name.toLowerCase() == name.toLowerCase())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Участник с таким именем уже добавлен')),
      );
      return;
    }

    setState(() {
      _participants.add(Participant(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
      ));
      _participantController.clear();
    });
  }

  void _removeParticipant(String id) {
    setState(() {
      _participants.removeWhere((p) => p.id == id);
    });
  }

  Future<void> _saveCompetition() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_participants.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Добавьте хотя бы одного участника')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      if (widget.competition == null) {
        final competition = Competition(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          name: _nameController.text.trim(),
          startDate: DateTime.now(),
          participants: _participants,
          isRegistrationOpen: true,
        );
        await _competitionService.addCompetition(competition);
      } else {
        final updatedCompetition = Competition(
          id: widget.competition!.id,
          name: _nameController.text.trim(),
          startDate: widget.competition!.startDate,
          endDate: widget.competition!.endDate,
          isActive: widget.competition!.isActive,
          participants: _participants,
          catches: widget.competition!.catches,
          isRegistrationOpen: widget.competition!.isRegistrationOpen,
        );
        await _competitionService.updateCompetition(updatedCompetition);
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
