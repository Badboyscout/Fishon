import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../models/competition_v2.dart';
import '../models/fish_type.dart';
import '../services/storage_service.dart';
import '../services/competition_service.dart';
import '../services/fish_type_service.dart';

/// Экран отображения QR-кода соревнования
/// 
/// QR-код содержит:
/// - ID соревнования
/// - Название соревнования
/// - Дата создания соревнования
/// - Время начала соревнования
/// - Виды рыб и баллы за них
/// 
/// Формат данных: JSON
/// {
///   "competitionId": "1234567890",
///   "name": "Рыбалка на озере",
///   "createdAt": "2024-01-15T10:30:00.000Z",
///   "startDate": "2024-01-20T08:00:00.000Z",
///   "fishTypes": [
///     {"name": "Окунь", "pointsPerPiece": 5},
///     {"name": "Щука", "pointsPerPiece": 10}
///   ]
/// }
class CompetitionQRScreen extends StatefulWidget {
  final String competitionId;

  const CompetitionQRScreen({
    super.key,
    required this.competitionId,
  });

  @override
  State<CompetitionQRScreen> createState() => _CompetitionQRScreenState();
}

class _CompetitionQRScreenState extends State<CompetitionQRScreen> {
  Competition? _competition;
  bool _isLoading = true;
  String? _qrData;
  String? _error;

  late StorageService _storageService;
  late CompetitionService _competitionService;
  late FishTypeService _fishTypeService;

  @override
  void initState() {
    super.initState();
    _loadCompetitionData();
  }

  /// Загрузка данных соревнования и генерация QR-кода
  Future<void> _loadCompetitionData() async {
    try {
      _storageService = StorageService();
      await _storageService.init();

      _competitionService = CompetitionService(_storageService);
      _fishTypeService = FishTypeService(_storageService);

      // Загружаем соревнование
      _competition = await _competitionService.getById(widget.competitionId);

      if (_competition == null) {
        setState(() {
          _error = 'Соревнование не найдено';
          _isLoading = false;
        });
        return;
      }

      // Генерируем данные для QR-кода
      _qrData = await _generateQRData();

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Ошибка загрузки данных: $e';
        _isLoading = false;
      });
    }
  }

  /// Генерация данных для QR-кода в формате JSON
  /// 
  /// Формат:
  /// {
  ///   "competitionId": "уникальный ID",
  ///   "name": "Название соревнования",
  ///   "createdAt": "ISO 8601 дата",
  ///   "startDate": "ISO 8601 дата и время начала",
  ///   "fishTypes": [
  ///     {"name": "Окунь", "pointsPerPiece": 5},
  ///     {"name": "Щука", "pointsPerPiece": 10}
  ///   ]
  /// }
  Future<String> _generateQRData() async {
    // Загружаем виды рыб для соревнования
    final List<Map<String, dynamic>> fishTypesData = [];
    if (_competition!.allowedFishTypeIds.isNotEmpty) {
      for (final fishTypeId in _competition!.allowedFishTypeIds) {
        final fishType = await _fishTypeService.getById(fishTypeId);
        if (fishType != null) {
          fishTypesData.add({
            'name': fishType.name,
            'pointsPerPiece': fishType.pointsPerPiece,
          });
        }
      }
    }

    final Map<String, dynamic> data = {
      'competitionId': _competition!.id,
      'name': _competition!.name,
      'createdAt': _competition!.createdAt.toIso8601String(),
      'startDate': _competition!.startDate.toIso8601String(),
      'fishTypes': fishTypesData,
    };

    // Конвертируем в JSON строку
    return jsonEncode(data);
  }

  /// Поделиться QR-кодом (текстовыми данными)
  Future<void> _shareQRCode() async {
    if (_qrData == null || _competition == null) return;

    // Создаем читаемый текст для шаринга
    final shareText = _generateShareText();

    try {
      await Share.share(
        shareText,
        subject: 'QR-код соревнования: ${_competition!.name}',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка при отправке: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Генерация читаемого текста для шаринга
  String _generateShareText() {
    final buffer = StringBuffer();
    buffer.writeln('🎣 Соревнование: ${_competition!.name}');
    buffer.writeln('ID: ${_competition!.id}');
    
    if (_competition!.location != null) {
      buffer.writeln('📍 Место: ${_competition!.location}');
    }
    
    buffer.writeln('\n📱 Отсканируйте QR-код для регистрации в соревновании');
    
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('QR-код соревнования'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Поделиться',
            onPressed: _shareQRCode,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                      const SizedBox(height: 16),
                      Text(
                        _error!,
                        style: TextStyle(color: Colors.red[700]),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Назад'),
                      ),
                    ],
                  ),
                )
              : _buildQRContent(),
    );
  }

  Widget _buildQRContent() {
    if (_competition == null || _qrData == null) {
      return const Center(child: Text('Нет данных'));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Информация о соревновании
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _competition!.name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_competition!.location != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                        const SizedBox(width: 4),
                        Text(
                          _competition!.location!,
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // QR-код
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: QrImageView(
              data: _qrData!,
              version: QrVersions.auto,
              size: 250.0,
              backgroundColor: Colors.white,
              errorCorrectionLevel: QrErrorCorrectLevel.M,
            ),
          ),
          const SizedBox(height: 24),

          // Информация о формате данных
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
                      const Text(
                        'О QR-коде',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'QR-код содержит ID соревнования и схему начисления очков '
                    'в формате JSON. Другие участники могут отсканировать код '
                    'для получения информации о соревновании.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Кнопка поделиться
          ElevatedButton.icon(
            onPressed: _shareQRCode,
            icon: const Icon(Icons.share),
            label: const Text('Поделиться'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
