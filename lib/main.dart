import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/activation_screen.dart';
import 'screens/library_screen.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
    DeviceOrientation.portraitUp,
  ]);
  final activated = await AuthService().isActivated();
  runApp(ParentStorybookApp(isActivated: activated));
}

class ParentStorybookApp extends StatelessWidget {
  final bool isActivated;

  const ParentStorybookApp({super.key, required this.isActivated});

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
      home: isActivated ? const LibraryScreen() : const ActivationScreen(),
    );
  }
}
