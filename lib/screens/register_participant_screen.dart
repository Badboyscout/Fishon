import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:intl/intl.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/competition_v2.dart';
import '../models/participant_v2.dart';
import '../models/fish_type.dart';
import '../services/storage_service.dart';
import '../services/competition_service.dart';
import '../services/participant_service.dart';
import '../services/fish_type_service.dart';

/// Экран регистрации участника на соревнование
/// Позволяет:
/// - Сканировать QR-код соревнования
/// - Выбрать соревнование из списка
/// - Зарегистрироваться как участник
class RegisterParticipantScreen extends StatefulWidget {
  const RegisterParticipantScreen({super.key});

  @override
  State<RegisterParticipantScreen> createState() => _RegisterParticipantScreenState();
}

class _RegisterParticipantScreenState extends State<RegisterParticipantScreen> {
  StorageService? _storageService;
  CompetitionService? _competitionService;
  ParticipantService? _participantService;
  FishTypeService? _fishTypeService;
  bool _isInitialized = false;

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _surnameController = TextEditingController();
  final _participantNumberController = TextEditingController();
  final _contactInfoController = TextEditingController();
  final _notesController = TextEditingController();

  Competition? _selectedCompetition;
  bool _isLoading = false;
  bool _isScanning = false;
  bool _canRegister = false;

  @override
  void initState() {
    super.initState();
    _initializeServices();
    // Добавляем слушатели для проверки заполненности полей
    _nameController.addListener(_checkCanRegister);
    _surnameController.addListener(_checkCanRegister);
  }

  void _checkCanRegister() {
    final canRegister = _nameController.text.trim().isNotEmpty &&
        _surnameController.text.trim().isNotEmpty &&
        _selectedCompetition != null;
    if (_canRegister != canRegister) {
      setState(() {
        _canRegister = canRegister;
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _surnameController.dispose();
    _participantNumberController.dispose();
    _contactInfoController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _initializeServices() async {
    try {
      _storageService = StorageService();
      await _storageService!.init();
      _competitionService = CompetitionService(_storageService!);
      _participantService = ParticipantService(_storageService!);
      _fishTypeService = FishTypeService(_storageService!);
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
        appBar: AppBar(title: const Text('Регистрация участника')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Регистрация участника'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Кнопка сканирования QR
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Icon(Icons.qr_code_scanner, size: 48, color: Colors.blue),
                      const SizedBox(height: 8),
                      const Text(
                        'Сканировать QR-код соревнования',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _isScanning ? null : _startQRScan,
                        icon: const Icon(Icons.qr_code_scanner),
                        label: const Text('Сканировать QR-код'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // Разделитель
              Row(
                children: [
                  Expanded(child: Divider(color: Colors.grey[300])),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'или',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ),
                  Expanded(child: Divider(color: Colors.grey[300])),
                ],
              ),
              const SizedBox(height: 24),
              // Выбор соревнования из списка
              const Text(
                'Выберите соревнование',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ValueListenableBuilder(
                valueListenable: _storageService!.competitionsBox.listenable(),
                builder: (context, box, _) {
                  return FutureBuilder<List<Competition>>(
                    future: _competitionService!.getActive(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final competitions = snapshot.data!;
                      if (competitions.isEmpty) {
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                Icon(Icons.event_busy, size: 48, color: Colors.grey[400]),
                                const SizedBox(height: 8),
                                Text(
                                  'Нет доступных соревнований',
                                  style: TextStyle(color: Colors.grey[600]),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                      return DropdownButtonFormField<Competition>(
                        value: _selectedCompetition,
                        decoration: const InputDecoration(
                          labelText: 'Соревнование',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.event),
                        ),
                        items: competitions.map((competition) {
                          return DropdownMenuItem<Competition>(
                            value: competition,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  competition.name,
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                if (competition.location != null)
                                  Text(
                                    competition.location!,
                                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                  ),
                                Text(
                                  'Дата: ${DateFormat('dd.MM.yyyy').format(competition.startDate)}',
                                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (competition) {
                          setState(() {
                            _selectedCompetition = competition;
                          });
                          _checkCanRegister();
                        },
                        validator: (value) {
                          if (value == null) {
                            return 'Выберите соревнование';
                          }
                          return null;
                        },
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 24),
              // Информация о выбранном соревновании
              if (_selectedCompetition != null) ...[
                Card(
                  color: Colors.blue[50],
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.info_outline, color: Colors.blue[700]),
                            const SizedBox(width: 8),
                            Text(
                              'Информация о соревновании',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.blue[900],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildInfoRow('Название', _selectedCompetition!.name),
                        if (_selectedCompetition!.location != null)
                          _buildInfoRow('Место', _selectedCompetition!.location!),
                        _buildInfoRow(
                          'Дата начала',
                          DateFormat('dd.MM.yyyy HH:mm').format(_selectedCompetition!.startDate),
                        ),
                        _buildInfoRow(
                          'Статус регистрации',
                          _selectedCompetition!.isRegistrationOpen
                              ? 'Открыта'
                              : 'Закрыта',
                        ),
                        if (!_selectedCompetition!.isRegistrationOpen)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              '⚠️ Регистрация закрыта. Вы не сможете зарегистрироваться.',
                              style: TextStyle(
                                color: Colors.red[700],
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
              // Форма регистрации участника
              const Text(
                'Данные участника',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Имя *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Введите имя';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _surnameController,
                decoration: const InputDecoration(
                  labelText: 'Фамилия *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Введите фамилию';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _participantNumberController,
                decoration: const InputDecoration(
                  labelText: 'Номер участника',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.numbers),
                  helperText: 'Необязательно',
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _contactInfoController,
                decoration: const InputDecoration(
                  labelText: 'Контактная информация',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.phone),
                  helperText: 'Телефон или email',
                ),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Заметки',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.note),
                  helperText: 'Дополнительная информация',
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 24),
              // Кнопка регистрации
              ElevatedButton.icon(
                onPressed: (_isLoading || !_canRegister) ? null : _registerParticipant,
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.person_add),
                label: Text(_isLoading ? 'Регистрация...' : 'Зарегистрироваться'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: _canRegister ? Colors.green : Colors.grey,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey,
                  disabledForegroundColor: Colors.grey[300],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey[700],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _startQRScan() {
    setState(() {
      _isScanning = true;
    });

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => QRScannerScreen(
          onQRCodeScanned: (qrData) async {
            Navigator.pop(context);
            await _loadCompetitionFromQR(qrData);
          },
          onCancel: () {
            Navigator.pop(context);
            setState(() {
              _isScanning = false;
            });
          },
        ),
      ),
    ).then((_) {
      setState(() {
        _isScanning = false;
      });
    });
  }

  Future<void> _loadCompetitionFromQR(String qrData) async {
    if (_competitionService == null) return;

    try {
      // Парсим JSON из QR-кода
      final data = jsonDecode(qrData) as Map<String, dynamic>;
      final competitionId = data['competitionId'] as String?;

      if (competitionId == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Неверный формат QR-кода'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // Пытаемся найти соревнование в локальной базе данных
      Competition? competition = await _competitionService!.getById(competitionId);

      // Если соревнование не найдено, создаем его из данных QR-кода
      if (competition == null) {
        competition = await _createCompetitionFromQRData(data);
        if (competition == null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Не удалось создать соревнование из QR-кода'),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }
      }

      if (!competition.isActive) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Соревнование завершено'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      // Показываем модальное окно с данными о соревновании
      if (mounted) {
        await _showCompetitionDialog(competition);
      }
    } catch (e) {
      debugPrint('Ошибка загрузки соревнования из QR: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка загрузки соревнования: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Создает соревнование из данных QR-кода
  /// QR-код содержит competitionId, name, createdAt, startDate и fishTypes
  /// Если соревнование не найдено в локальной БД, создается с данными из QR-кода
  Future<Competition?> _createCompetitionFromQRData(Map<String, dynamic> data) async {
    if (_competitionService == null || _fishTypeService == null) {
      return null;
    }

    try {
      final competitionId = data['competitionId'] as String;
      final name = data['name'] as String? ?? 'Соревнование $competitionId';
      final createdAtStr = data['createdAt'] as String?;
      final startDateStr = data['startDate'] as String?;
      final fishTypesData = data['fishTypes'] as List<dynamic>? ?? [];

      // Парсим дату создания
      final createdAt = createdAtStr != null
          ? DateTime.parse(createdAtStr)
          : DateTime.now();

      // Парсим дату и время начала
      final startDate = startDateStr != null
          ? DateTime.parse(startDateStr)
          : DateTime.now();

      // Создаем виды рыб из QR-кода
      final List<String> fishTypeIds = [];
      for (final fishTypeData in fishTypesData) {
        final fishTypeMap = fishTypeData as Map<String, dynamic>;
        final fishTypeName = fishTypeMap['name'] as String? ?? '';
        final pointsPerPiece = (fishTypeMap['pointsPerPiece'] as num?)?.toInt() ?? 0;

        if (fishTypeName.isEmpty) continue;

        // Проверяем, существует ли уже такой вид рыбы
        final existingFishTypes = await _fishTypeService!.getAll();
        FishType? existingFishType;
        try {
          existingFishType = existingFishTypes.firstWhere(
            (ft) => ft.name.toLowerCase() == fishTypeName.toLowerCase() &&
                    ft.pointsPerPiece == pointsPerPiece,
          );
        } catch (e) {
          existingFishType = null;
        }

        String fishTypeId;
        if (existingFishType != null) {
          // Используем существующий вид рыбы
          fishTypeId = existingFishType.id;
        } else {
          // Создаем новый вид рыбы
          fishTypeId = 'fish_${DateTime.now().millisecondsSinceEpoch}_${fishTypeIds.length}';
          final newFishType = FishType(
            id: fishTypeId,
            name: fishTypeName,
            pointsPerPiece: pointsPerPiece,
            createdAt: DateTime.now(),
          );
          await _fishTypeService!.create(newFishType);
        }

        fishTypeIds.add(fishTypeId);
      }

      // Если соревнование не найдено, создаем с данными из QR-кода
      final competition = Competition(
        id: competitionId,
        name: name,
        description: null,
        startDate: startDate,
        endDate: null,
        isActive: true,
        location: null,
        participantIds: [],
        allowedFishTypeIds: fishTypeIds,
        createdAt: createdAt,
        isRegistrationOpen: true,
        discipline: null,
      );

      // Сохраняем соревнование
      await _competitionService!.create(competition);

      return competition;
    } catch (e) {
      debugPrint('Ошибка создания соревнования из QR-кода: $e');
      return null;
    }
  }

  /// Показывает модальное окно с данными о соревновании
  Future<void> _showCompetitionDialog(Competition competition) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.event, color: Colors.blue[700]),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('Информация о соревновании'),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDialogInfoRow('Название', competition.name),
                if (competition.location != null)
                  _buildDialogInfoRow('Место', competition.location!),
                if (competition.discipline != null)
                  _buildDialogInfoRow('Дисциплина', competition.discipline!),
                _buildDialogInfoRow(
                  'Дата начала',
                  DateFormat('dd.MM.yyyy HH:mm').format(competition.startDate),
                ),
                _buildDialogInfoRow(
                  'Статус регистрации',
                  competition.isRegistrationOpen ? 'Открыта' : 'Закрыта',
                ),
                if (!competition.isRegistrationOpen) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange[200]!),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, color: Colors.orange[700], size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Регистрация закрыта. Вы не сможете зарегистрироваться.',
                            style: TextStyle(
                              color: Colors.orange[900],
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Отмена'),
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _selectedCompetition = competition;
                });
                _checkCanRegister();
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Соревнование "${competition.name}" выбрано'),
                    backgroundColor: Colors.green,
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
              child: const Text('Выбрать'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDialogInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey[700],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _registerParticipant() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedCompetition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Выберите соревнование'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (!_selectedCompetition!.isRegistrationOpen) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Регистрация на это соревнование закрыта'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_competitionService == null || _participantService == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Сервисы не инициализированы'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Создаем участника
      final participantId = DateTime.now().millisecondsSinceEpoch.toString();
      final participant = Participant(
        id: participantId,
        name: _nameController.text.trim(),
        surname: _surnameController.text.trim().isEmpty
            ? null
            : _surnameController.text.trim(),
        participantNumber: _participantNumberController.text.trim().isEmpty
            ? null
            : _participantNumberController.text.trim(),
        contactInfo: _contactInfoController.text.trim().isEmpty
            ? null
            : _contactInfoController.text.trim(),
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        createdAt: DateTime.now(),
      );

      // Сохраняем участника
      await _participantService!.create(participant);

      // Добавляем участника в соревнование
      final updatedParticipantIds = List<String>.from(_selectedCompetition!.participantIds)
        ..add(participantId);
      final updatedCompetition = _selectedCompetition!.copyWith(
        participantIds: updatedParticipantIds,
      );
      await _competitionService!.update(updatedCompetition);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Вы успешно зарегистрированы на соревнование "${_selectedCompetition!.name}"',
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );

        // Очищаем форму
        _nameController.clear();
        _surnameController.clear();
        _participantNumberController.clear();
        _contactInfoController.clear();
        _notesController.clear();
        setState(() {
          _selectedCompetition = null;
        });

        // Возвращаемся назад через небольшую задержку
        await Future.delayed(const Duration(seconds: 1));
        if (mounted) {
          Navigator.pop(context, true);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка регистрации: $e'),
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

/// Экран сканирования QR-кода
class QRScannerScreen extends StatefulWidget {
  final Function(String qrData) onQRCodeScanned;
  final VoidCallback onCancel;

  const QRScannerScreen({
    super.key,
    required this.onQRCodeScanned,
    required this.onCancel,
  });

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  final MobileScannerController _controller = MobileScannerController();
  bool _isProcessing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleQRCode(BarcodeCapture capture) {
    if (_isProcessing) return;

    final List<Barcode> barcodes = capture.barcodes;
    for (final barcode in barcodes) {
      if (barcode.rawValue == null) continue;

      final qrData = barcode.rawValue!;
      _processQRCode(qrData);
      break; // Обрабатываем только первый QR-код
    }
  }

  void _processQRCode(String qrData) async {
    if (_isProcessing) return;
    setState(() {
      _isProcessing = true;
    });

    try {
      // Проверяем, что это валидный JSON
      final data = jsonDecode(qrData) as Map<String, dynamic>;
      final competitionId = data['competitionId'] as String?;

      if (competitionId == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Неверный формат QR-кода'),
              backgroundColor: Colors.red,
            ),
          );
        }
        setState(() {
          _isProcessing = false;
        });
        return;
      }

      // Останавливаем сканер
      await _controller.stop();

      // Вызываем callback с полными данными QR-кода (JSON строка)
      widget.onQRCodeScanned(qrData);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка обработки QR-кода: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      setState(() {
        _isProcessing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Сканирование QR-кода'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () => _controller.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _handleQRCode,
          ),
          // Overlay с инструкциями
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(16),
              color: Colors.black54,
              child: const Text(
                'Наведите камеру на QR-код соревнования',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          // Кнопка отмены
          Positioned(
            bottom: 32,
            left: 0,
            right: 0,
            child: Center(
              child: ElevatedButton.icon(
                onPressed: widget.onCancel,
                icon: const Icon(Icons.close),
                label: const Text('Отмена'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
