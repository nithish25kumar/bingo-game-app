import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/constants/appcolors.dart';
import '../../../domain/services/app_services.dart';
import '../selectmode/selectmode.dart';
import '../widgets/bingo_ball.dart';
import 'siginPage.dart';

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
    _timer = Timer(const Duration(milliseconds: 1800), _openFirstPage);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _openFirstPage() {
    final signedIn = AppServices.user != null;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
          builder: (_) => signedIn ? const Selectmode() : const Siginpage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.marigold,
      body: Center(child: BingoWordmark(ballSize: 58, animate: true)),
    );
  }
}
