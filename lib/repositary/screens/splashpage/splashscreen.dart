import 'dart:async';

import 'package:bingo/repositary/screens/splashpage/siginPage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../selectmode/selectmode.dart' show Selectmode;
import '../widgets/uihelper.dart' show Uihelper;

class Splashscreen extends StatefulWidget {
  const Splashscreen({super.key});

  @override
  State<Splashscreen> createState() => _SplashscreenState();
}

class _SplashscreenState extends State<Splashscreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 3), checkUserStatus);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void checkUserStatus() {
    User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => Selectmode()));
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => Siginpage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF171717),
      body: Center(child: Uihelper.CustomImage2(imgurl: "splash.png")),
    );
  }
}
