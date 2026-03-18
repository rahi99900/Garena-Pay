import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'models/transaction.dart';
import 'services/api_key_service.dart';
import 'screens/api_key_screen.dart';
import 'screens/home_screen.dart';

void main() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();

    // Initialize Firebase
    await Firebase.initializeApp();

    // Initialize Hive
    await Hive.initFlutter();
    Hive.registerAdapter(TransactionAdapter());
  } catch (e) {
    debugPrint('Initialization error: $e');
  }

  runApp(const GarenaPayApp());
}

class GarenaPayApp extends StatelessWidget {
  const GarenaPayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Garena Pay',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6C63FF),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const _AppGate(),
    );
  }
}

/// Decides whether to show the API key screen or home screen
class _AppGate extends StatefulWidget {
  const _AppGate();

  @override
  State<_AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<_AppGate> {
  bool _loading = true;
  bool _hasKey = false;

  @override
  void initState() {
    super.initState();
    _checkApiKey();
  }

  Future<void> _checkApiKey() async {
    final key = await ApiKeyService.getSavedApiKey();
    if (mounted) {
      setState(() {
        _hasKey = key != null && key.isNotEmpty;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Color(0xFF0A0E1A),
        body: Center(
          child: CircularProgressIndicator(
            color: Color(0xFF6C63FF),
          ),
        ),
      );
    }
    return _hasKey ? const HomeScreen() : const ApiKeyScreen();
  }
}
