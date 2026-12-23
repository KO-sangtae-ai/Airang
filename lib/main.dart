import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/library_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
    DeviceOrientation.portraitUp,
  ]);
  runApp(const ParentStorybookApp());
}

class ParentStorybookApp extends StatelessWidget {
  const ParentStorybookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '엄마아빠 동화',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF8A65),
          brightness: Brightness.light,
          surface: const Color(0xFFFFFBF5),
        ),
        scaffoldBackgroundColor: const Color(0xFFFFF7ED),
        fontFamily: 'Roboto',
      ),
      home: const LibraryScreen(),
    );
  }
}
