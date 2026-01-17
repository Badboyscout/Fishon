import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Сервис для обнаружения сервера в локальной сети
class ServerDiscovery {
  /// Попытка найти сервер в локальной сети
  /// 
  /// Сканирует IP адреса в диапазоне 192.168.0.0/24 (192.168.0.1 - 192.168.0.254)
  /// Проверяет доступность на порту 8080
  static Future<String?> discoverServer({
    int port = 8080,
    Duration timeout = const Duration(milliseconds: 500),
    String subnet = '192.168.0',
  }) async {
    debugPrint('🔍 Поиск сервера в подсети $subnet.0/24 на порту $port...');

    // Сканируем IP адреса от .1 до .254
    final futures = <Future<String?>>[];
    for (int i = 1; i <= 254; i++) {
      final ip = '$subnet.$i';
      futures.add(_checkServer(ip, port, timeout));
    }

    // Ждем первый успешный результат
    final results = await Future.wait(futures);
    for (final result in results) {
      if (result != null) {
        debugPrint('✅ Сервер найден: $result');
        return result;
      }
    }

    debugPrint('❌ Сервер не найден в $subnet.0/24');
    return null;
  }

  /// Попытка найти сервер, пробуя разные подсети
  /// 
  /// Сначала сканирует 192.168.0.0/24, затем пытается определить подсеть
  /// по локальному IP, если локальный IP в другой подсети
  static Future<String?> discoverServerAuto({
    int port = 8080,
    Duration timeout = const Duration(milliseconds: 500),
  }) async {
    // Сначала сканируем стандартную подсеть 192.168.0.0/24
    var result = await discoverServer(port: port, timeout: timeout, subnet: '192.168.0');
    if (result != null) return result;

    // Если не нашли, пробуем определить подсеть по локальному IP
    final localIP = await _getLocalIP();
    if (localIP != null) {
      final parts = localIP.split('.');
      if (parts.length >= 3) {
        final subnet = '${parts[0]}.${parts[1]}.${parts[2]}';
        // Если подсеть отличается от 192.168.0, сканируем её
        if (subnet != '192.168.0') {
          debugPrint('🔍 Попытка поиска в подсети $subnet.0/24...');
          result = await discoverServer(port: port, timeout: timeout, subnet: subnet);
          if (result != null) return result;
        }
      }
    }

    // Пробуем также 192.168.1.0/24 (вторая по популярности)
    if (result == null) {
      result = await discoverServer(port: port, timeout: timeout, subnet: '192.168.1');
    }

    return result;
  }

  /// Проверка доступности сервера по IP и порту
  /// 
  /// Использует короткий таймаут для быстрого сканирования
  static Future<String?> _checkServer(
    String ip,
    int port,
    Duration timeout,
  ) async {
    try {
      final url = 'http://$ip:$port/status';
      final response = await http
          .get(
            Uri.parse(url),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(timeout);

      if (response.statusCode == 200) {
        return 'http://$ip:$port';
      }
    } catch (e) {
      // Игнорируем ошибки - это нормально при сканировании сети
      // Большинство IP адресов не будут отвечать
    }
    return null;
  }

  /// Сканирование конкретной подсети 192.168.0.0/24
  /// 
  /// Параллельное сканирование всех IP адресов в диапазоне
  /// для быстрого обнаружения сервера
  /// 
  /// Возвращает список всех найденных серверов
  static Future<List<String>> scanSubnet({
    int port = 8080,
    Duration timeout = const Duration(milliseconds: 500),
    String subnet = '192.168.0',
    Function(String ip, int progress)? onProgress,
  }) async {
    final foundServers = <String>[];
    debugPrint('🔍 Сканирование подсети $subnet.0/24 на порту $port...');

    // Создаем все задачи проверки
    final futures = <Future<String?>>[];
    for (int i = 1; i <= 254; i++) {
      final ip = '$subnet.$i';
      final index = i;
      futures.add(_checkServer(ip, port, timeout).then((result) {
        // Вызываем callback для прогресса
        if (onProgress != null) {
          onProgress(ip, index);
        }
        return result;
      }));
    }

    // Ждем все результаты
    final results = await Future.wait(futures);
    for (final result in results) {
      if (result != null) {
        foundServers.add(result);
      }
    }

    if (foundServers.isNotEmpty) {
      debugPrint('✅ Найдено серверов: ${foundServers.length}');
    } else {
      debugPrint('❌ Серверы не найдены в $subnet.0/24');
    }

    return foundServers;
  }

  /// Получить локальный IP адрес устройства
  static Future<String?> _getLocalIP() async {
    try {
      final interfaces = await NetworkInterface.list();
      for (final interface in interfaces) {
        for (final addr in interface.addresses) {
          if (addr.type == InternetAddressType.IPv4 &&
              !addr.isLoopback &&
              addr.address.startsWith('192.168.')) {
            return addr.address;
          }
        }
      }
    } catch (e) {
      debugPrint('Ошибка получения IP: $e');
    }
    return null;
  }

  /// Проверить доступность сервера по указанному URL
  static Future<bool> checkServerUrl(String url) async {
    try {
      final response = await http
          .get(
            Uri.parse('$url/status'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 3));

      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}
