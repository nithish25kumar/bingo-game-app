import 'package:bingo/domain/constants/appthemes.dart';
import 'package:bingo/firebase_options.dart';
import 'package:bingo/repositary/screens/splashpage/splashscreen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Five Line Bingo',
      debugShowCheckedModeBanner: false,
      theme: Appthemes.theme,
      home: const Splashscreen(),
    );
  }
}
