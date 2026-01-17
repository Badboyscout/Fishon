import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import '../models/competition_v2.dart';
import '../models/fish_type.dart';
import '../services/storage_service.dart';
import '../services/competition_service.dart';
import '../services/fish_type_service.dart';
import 'competition_qr_screen.dart';

/// Экран создания нового соревнования или редактирования существующего
/// Позволяет ввести название, место и настроить виды рыб с очками
class CreateCompetitionV2Screen extends StatefulWidget {
  final String? competitionId; // Если указан, то режим редактирования

  const CreateCompetitionV2Screen({
    super.key,
    this.competitionId,
  });

  @override
  State<CreateCompetitionV2Screen> createState() => _CreateCompetitionV2ScreenState();
}

class _CreateCompetitionV2ScreenState extends State<CreateCompetitionV2Screen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  String? _selectedDiscipline;
  DateTime? _selectedStartDateTime;

  // Сервисы
  StorageService? _storageService;
  CompetitionService? _competitionService;
  FishTypeService? _fishTypeService;

  // Список выбранных видов рыб с очками
  final List<FishTypeItem> _selectedFishTypes = [];
  
  // Доступные виды рыб из справочника
  List<FishType> _availableFishTypes = [];
  
  bool _isLoading = false;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  /// Инициализация сервисов
  Future<void> _initializeServices() async {
    try {
      debugPrint('Начало инициализации сервисов...');
      
      final storageService = StorageService();
      debugPrint('StorageService создан');
      
      // Инициализируем хранилище с обработкой ошибок
      try {
        await storageService.init();
        debugPrint('StorageService инициализирован');
      } catch (e) {
        debugPrint('Ошибка при init StorageService: $e');
        // Пробуем еще раз через небольшую задержку
        await Future.delayed(const Duration(milliseconds: 500));
        await storageService.init();
        debugPrint('StorageService инициализирован после повтора');
      }
      
      final competitionService = CompetitionService(storageService);
      final fishTypeService = FishTypeService(storageService);
      debugPrint('Сервисы созданы');

      // Загружаем доступные виды рыб
      var availableFishTypes = <FishType>[];
      try {
        availableFishTypes = await fishTypeService.getAll();
        debugPrint('Загружено видов рыб: ${availableFishTypes.length}');
      } catch (e) {
        debugPrint('Ошибка при загрузке видов рыб: $e');
        availableFishTypes = [];
      }
      
      // Если нет видов рыб, инициализируем стандартные
      if (availableFishTypes.isEmpty) {
        debugPrint('Инициализация стандартных видов рыб...');
        try {
          await fishTypeService.initDefaultFishTypes();
          availableFishTypes = await fishTypeService.getAll();
          debugPrint('Стандартные виды рыб созданы: ${availableFishTypes.length}');
        } catch (e) {
          debugPrint('Ошибка при создании стандартных видов рыб: $e');
          // Продолжаем без стандартных видов
        }
      }

      if (mounted) {
        setState(() {
          _storageService = storageService;
          _competitionService = competitionService;
          _fishTypeService = fishTypeService;
          _availableFishTypes = availableFishTypes;
          _isInitialized = true;
        });
        debugPrint('Инициализация завершена успешно');
        
        // Если передан competitionId, загружаем данные соревнования для редактирования
        if (widget.competitionId != null) {
          _loadCompetitionForEdit();
        }
      }
    } catch (e, stackTrace) {
      // В случае ошибки показываем сообщение и все равно показываем форму
      debugPrint('Критическая ошибка инициализации: $e');
      debugPrint('Stack trace: $stackTrace');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка инициализации: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Повторить',
              textColor: Colors.white,
              onPressed: () {
                _initializeServices();
              },
            ),
          ),
        );
        setState(() {
          // Показываем форму даже при ошибке, чтобы пользователь мог попробовать снова
          _isInitialized = true;
        });
      }
    }
  }

  /// Загрузка данных соревнования для редактирования
  Future<void> _loadCompetitionForEdit() async {
    if (widget.competitionId == null || _competitionService == null || _fishTypeService == null) {
      return;
    }

    try {
      final competition = await _competitionService!.getById(widget.competitionId!);
      if (competition == null) return;

      // Заполняем поля формы
      _nameController.text = competition.name;
      _locationController.text = competition.location ?? '';
      _descriptionController.text = competition.description ?? '';
      _selectedDiscipline = competition.discipline;
      _selectedStartDateTime = competition.startDate;

      // Загружаем виды рыб для соревнования
      final selectedFishTypeIds = competition.allowedFishTypeIds;
      final selectedFishTypes = _availableFishTypes
          .where((ft) => selectedFishTypeIds.contains(ft.id))
          .map((ft) => FishTypeItem(name: ft.name, pointsPerPiece: ft.pointsPerPiece))
          .toList();

      setState(() {
        _selectedFishTypes.clear();
        _selectedFishTypes.addAll(selectedFishTypes);
      });
    } catch (e) {
      debugPrint('Ошибка загрузки соревнования для редактирования: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка загрузки данных: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Выбор даты и времени начала соревнования
  Future<void> _selectStartDateTime() async {
    // Сначала выбираем дату
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedStartDateTime ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (pickedDate != null && mounted) {
      // Затем выбираем время
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: _selectedStartDateTime != null
            ? TimeOfDay.fromDateTime(_selectedStartDateTime!)
            : TimeOfDay.now(),
      );

      if (pickedTime != null && mounted) {
        setState(() {
          _selectedStartDateTime = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            pickedTime.hour,
            pickedTime.minute,
          );
        });
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.competitionId != null ? 'Редактировать соревнование' : 'Новое соревнование'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.competitionId != null ? 'Редактировать соревнование' : 'Новое соревнование'),
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            // Название соревнования
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Название соревнования *',
                hintText: 'Например: Рыбалка на озере',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.event),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Введите название соревнования';
                }
                return null;
              },
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 16),

            // Место ловли
            TextFormField(
              controller: _locationController,
              decoration: const InputDecoration(
                labelText: 'Место ловли *',
                hintText: 'Например: Озеро Байкал',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.location_on),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Введите место ловли';
                }
                return null;
              },
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 16),

            // Дисциплина
            DropdownButtonFormField<String>(
              value: _selectedDiscipline,
              decoration: const InputDecoration(
                labelText: 'Дисциплина',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.sports),
                helperText: 'Необязательно',
              ),
              items: const [
                DropdownMenuItem(value: 'Фидер', child: Text('Фидер')),
                DropdownMenuItem(value: 'Матч', child: Text('Матч')),
                DropdownMenuItem(value: 'Мах', child: Text('Мах')),
                DropdownMenuItem(value: 'Спининг', child: Text('Спининг')),
                DropdownMenuItem(value: 'Поплавок', child: Text('Поплавок')),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedDiscipline = value;
                });
              },
            ),
            const SizedBox(height: 16),

            // Время начала
            InkWell(
              onTap: () => _selectStartDateTime(),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Время начала *',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.access_time),
                  suffixIcon: _selectedStartDateTime != null
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            setState(() {
                              _selectedStartDateTime = null;
                            });
                          },
                        )
                      : null,
                ),
                child: Text(
                  _selectedStartDateTime != null
                      ? DateFormat('dd.MM.yyyy HH:mm').format(_selectedStartDateTime!)
                      : 'Выберите дату и время',
                  style: TextStyle(
                    color: _selectedStartDateTime != null
                        ? Theme.of(context).textTheme.bodyLarge?.color
                        : Theme.of(context).hintColor,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Описание (необязательно)
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Описание (необязательно)',
                hintText: 'Дополнительная информация о соревновании',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.description),
              ),
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 24),

            // Раздел с видами рыб
            Row(
              children: [
                const Text(
                  'Виды рыб и очки',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: _showAddFishTypeDialog,
                  icon: const Icon(Icons.add_circle),
                  tooltip: 'Добавить вид рыбы',
                  style: IconButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Список выбранных видов рыб
            if (_selectedFishTypes.isEmpty)
              Card(
                color: Colors.blue[50],
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue[700]),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Добавьте виды рыб, разрешенные в соревновании. '
                          'Для каждого вида укажите количество очков за штуку.',
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ..._selectedFishTypes.asMap().entries.map((entry) {
                final index = entry.key;
                final fishType = entry.value;
                return Card(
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
                    subtitle: Text(
                      '${fishType.pointsPerPiece} очков за штуку',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, size: 20),
                          onPressed: () => _editFishType(index),
                          tooltip: 'Редактировать',
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                          onPressed: () => _removeFishType(index),
                          tooltip: 'Удалить',
                        ),
                      ],
                    ),
                  ),
                );
              }),

            const SizedBox(height: 24),

            // Кнопка создания
            ElevatedButton(
              onPressed: (_isLoading || _selectedFishTypes.isEmpty) ? null : _createCompetition,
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
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check),
                        SizedBox(width: 8),
                        Text(
                          'Создать соревнование',
                          style: TextStyle(fontSize: 16),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  /// Показать диалог добавления вида рыбы
  void _showAddFishTypeDialog() {
    _showFishTypeDialog();
  }

  /// Показать диалог редактирования вида рыбы
  void _editFishType(int index) {
    _showFishTypeDialog(fishTypeIndex: index);
  }

  /// Диалог для добавления/редактирования вида рыбы
  void _showFishTypeDialog({int? fishTypeIndex}) {
    final isEditing = fishTypeIndex != null;
    final existingFishType = isEditing ? _selectedFishTypes[fishTypeIndex!] : null;

    final nameController = TextEditingController(
      text: existingFishType?.name ?? '',
    );
    final pointsController = TextEditingController(
      text: existingFishType?.pointsPerPiece.toString() ?? '5',
    );

    // Выбранный вид из справочника (если редактируем существующий)
    FishType? selectedFromCatalog;
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(isEditing ? 'Редактировать вид рыбы' : 'Добавить вид рыбы'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Выбор из справочника
                  DropdownButtonFormField<FishType>(
                    value: selectedFromCatalog,
                    decoration: const InputDecoration(
                      labelText: 'Выбрать из справочника',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.list),
                    ),
                    items: _availableFishTypes.map<DropdownMenuItem<FishType>>((fishType) {
                      return DropdownMenuItem<FishType>(
                        value: fishType,
                        child: Text('${fishType.name} (${fishType.pointsPerPiece} очков/шт)'),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() {
                          selectedFromCatalog = value;
                          nameController.text = value.name;
                          pointsController.text = value.pointsPerPiece.toString();
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  const Text('или введите вручную:'),
                  const SizedBox(height: 16),
                  // Название вида рыбы
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Название вида рыбы *',
                      hintText: 'Например: Окунь',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.set_meal),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Введите название';
                      }
                      return null;
                    },
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),
                  // Очки за штуку
                  TextFormField(
                    controller: pointsController,
                    decoration: const InputDecoration(
                      labelText: 'Очки за штуку *',
                      hintText: 'Например: 5',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.star),
                      suffixText: 'очков/шт',
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Введите количество очков';
                      }
                      final points = int.tryParse(value);
                      if (points == null || points <= 0) {
                        return 'Введите корректное целое число';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
            ElevatedButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) {
                  return;
                }

                final points = int.tryParse(pointsController.text);
                if (points == null || points <= 0) {
                  return;
                }

                final fishType = FishTypeItem(
                  name: nameController.text.trim(),
                  pointsPerPiece: points,
                );

                if (isEditing) {
                  setState(() {
                    _selectedFishTypes[fishTypeIndex!] = fishType;
                  });
                } else {
                  // Проверяем, не добавлен ли уже этот вид
                  if (_selectedFishTypes.any(
                    (f) => f.name.toLowerCase() == fishType.name.toLowerCase(),
                  )) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Вид рыбы "${fishType.name}" уже добавлен'),
                      ),
                    );
                    return;
                  }
                  setState(() {
                    _selectedFishTypes.add(fishType);
                  });
                }

                Navigator.pop(context);
              },
              child: Text(isEditing ? 'Сохранить' : 'Добавить'),
            ),
          ],
        ),
      ),
    );
  }

  /// Удалить вид рыбы из списка
  void _removeFishType(int index) {
    setState(() {
      _selectedFishTypes.removeAt(index);
    });
  }

  /// Создать соревнование
  Future<void> _createCompetition() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Проверяем, что выбраны виды рыб
    if (_selectedFishTypes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Необходимо добавить хотя бы один вид рыбы'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    // Проверяем, что сервисы инициализированы
    if (!_isInitialized || 
        _storageService == null || 
        _competitionService == null || 
        _fishTypeService == null) {
      // Если еще не инициализировано, ждем немного и проверяем снова
      await Future.delayed(const Duration(milliseconds: 500));
      
      if (!_isInitialized || 
          _storageService == null || 
          _competitionService == null || 
          _fishTypeService == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Пожалуйста, подождите. Идет инициализация...'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final bool isEditing = widget.competitionId != null;
      
      // Получаем существующее соревнование или создаем новое
      Competition competition;
      if (isEditing) {
        final existing = await _competitionService!.getById(widget.competitionId!);
        if (existing == null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Соревнование не найдено'),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }
        
        // Обновляем существующее соревнование
        competition = existing.copyWith(
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          location: _locationController.text.trim().isEmpty
              ? null
              : _locationController.text.trim(),
          discipline: _selectedDiscipline,
          startDate: _selectedStartDateTime ?? existing.startDate,
        );
      } else {
        // Проверяем, что выбрано время начала
        if (_selectedStartDateTime == null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Выберите время начала соревнования'),
                backgroundColor: Colors.orange,
              ),
            );
          }
          setState(() {
            _isLoading = false;
          });
          return;
        }

        // Создаем новое соревнование
        final competitionId = DateTime.now().millisecondsSinceEpoch.toString();
        competition = Competition(
          id: competitionId,
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          startDate: _selectedStartDateTime!,
          isActive: true,
          location: _locationController.text.trim().isEmpty
              ? null
              : _locationController.text.trim(),
          discipline: _selectedDiscipline,
          participantIds: [],
          allowedFishTypeIds: [],
          createdAt: DateTime.now(),
          isRegistrationOpen: true,
        );
        await _competitionService!.create(competition);
      }
      
      debugPrint('Соревнование ${isEditing ? "обновлено" : "создано"}: ${competition.id}, название: ${competition.name}');

      // Если были добавлены виды рыб, создаем их в справочнике
      // и добавляем ID в список разрешенных видов соревнования
      if (_selectedFishTypes.isNotEmpty) {
        final List<String> fishTypeIds = [];

        for (final fishTypeItem in _selectedFishTypes) {
          // Проверяем, существует ли уже такой вид рыбы с такими же параметрами
          FishType? existing;
          try {
            existing = _availableFishTypes.firstWhere(
              (f) =>
                  f.name.toLowerCase() == fishTypeItem.name.toLowerCase() &&
                  f.pointsPerPiece == fishTypeItem.pointsPerPiece,
            );
          } catch (e) {
            existing = null;
          }

          String fishTypeId;
          if (existing != null) {
            // Используем существующий
            fishTypeId = existing.id;
          } else {
            // Создаем новый вид рыбы
            final newFishType = FishType(
              id: 'fish_${DateTime.now().millisecondsSinceEpoch}_${_selectedFishTypes.indexOf(fishTypeItem)}',
              name: fishTypeItem.name,
              pointsPerPiece: fishTypeItem.pointsPerPiece,
              createdAt: DateTime.now(),
            );
            await _fishTypeService!.create(newFishType);
            fishTypeId = newFishType.id;
            // Обновляем список доступных видов
            _availableFishTypes.add(newFishType);
          }

          fishTypeIds.add(fishTypeId);
        }

        // Обновляем соревнование с разрешенными видами рыб
        competition = competition.copyWith(
          allowedFishTypeIds: fishTypeIds,
        );
      }
      
      // Обновляем соревнование (если редактируем или если были изменены виды рыб)
      await _competitionService!.update(competition);

      if (mounted) {
        if (isEditing) {
          // При редактировании просто возвращаемся назад
          Navigator.pop(context, true);
        } else {
          // При создании показываем диалог с опцией просмотра QR-кода
          final showQR = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Соревнование создано!'),
              content: const Text('Хотите посмотреть QR-код соревнования?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Позже'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Показать QR-код'),
                ),
              ],
            ),
          );

          if (showQR == true) {
            // Открываем экран QR-кода
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => CompetitionQRScreen(
                  competitionId: competition.id,
                ),
              ),
            );
          } else {
            Navigator.pop(context, true);
          }
        }
        
        if (!isEditing) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Соревнование успешно создано'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка при создании соревнования: $e'),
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
}

/// Вспомогательный класс для хранения вида рыбы с очками в форме
class FishTypeItem {
  final String name;
  final int pointsPerPiece;

  FishTypeItem({
    required this.name,
    required this.pointsPerPiece,
  });
}