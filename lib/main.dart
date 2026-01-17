import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'models/competition.dart';
import 'models/participant.dart';
import 'models/catch.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  
  // Регистрируем адаптеры для сохранения данных (старая модель)
  if (!Hive.isAdapterRegistered(0)) {
    Hive.registerAdapter(CompetitionAdapter());
  }
  if (!Hive.isAdapterRegistered(1)) {
    Hive.registerAdapter(ParticipantAdapter());
  }
  if (!Hive.isAdapterRegistered(2)) {
    Hive.registerAdapter(CatchAdapter());
  }
  
  // Открываем хранилище соревнований
  await Hive.openBox<Competition>('competitions');
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FishOn - Рыболовные соревнования',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        cardTheme: CardThemeData(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
