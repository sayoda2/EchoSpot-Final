import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/places_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'utils/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp();

  runApp(
    ChangeNotifierProvider(
      create: (_) => PlacesProvider()..load(),
      child: const EchoSpotApp(),
    ),
  );
}

class EchoSpotApp extends StatelessWidget {
  const EchoSpotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snap) {
        return MaterialApp(
          key: ValueKey(snap.data?.uid),
          title: 'EchoSpot',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          home: snap.connectionState == ConnectionState.waiting
              ? const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          )
              : snap.data == null
              ? const AuthScreen()
              : const HomeShell(),
        );
      },
    );
  }
}