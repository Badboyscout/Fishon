// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'dart:io';

import 'package:fishon/main.dart';
import 'package:fishon/models/competition.dart';
import 'package:fishon/models/participant.dart';
import 'package:fishon/models/catch.dart';

void main() {
  setUpAll(() async {
    // Инициализируем Hive для тестов с временной директорией
    // Используем Hive.init() вместо Hive.initFlutter() для тестов
    final testDir = Directory.systemTemp.createTempSync('hive_test_');
    Hive.init(testDir.path);
    
    // Регистрируем адаптеры для старых моделей
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(CompetitionAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(ParticipantAdapter());
    }
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(CatchAdapter());
    }
    
    // Открываем box для соревнований (старая модель)
    await Hive.openBox<Competition>('competitions');
  });

  tearDownAll(() async {
    // Закрываем все boxes после тестов
    await Hive.close();
  });

  testWidgets('App launches successfully', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());
    
    // Даем время на инициализацию
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    // Verify that the app launches without errors
    // Проверяем, что главный экран отображается
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
