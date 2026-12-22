import 'package:bingo/repositary/screens/singleplayergame/gamesettingsingle.dart';
import 'package:bingo/repositary/screens/userprofile/userprofile.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../multiplayer/multiplayer.dart';
import '../widgets/uihelper.dart';

class Selectmode extends StatefulWidget {
  const Selectmode({super.key});

  @override
  State<Selectmode> createState() => _SelectmodeState();
}

class _SelectmodeState extends State<Selectmode> {
  final User? user = FirebaseAuth.instance.currentUser;

  // Both buttons share this width so they line up exactly.
  static const double _buttonWidth = 300;
  // Leading and trailing AppBar areas share this width so the logo is centered.
  static const double _sideWidth = 64;

  void _go(Widget page) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF171717),
      appBar: AppBar(
        backgroundColor: const Color(0xFF171717),
        elevation: 0,
        toolbarHeight: 72,
        centerTitle: true,
        automaticallyImplyLeading: false,
        leadingWidth: _sideWidth,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: GestureDetector(
              onTap: () => _go(Userprofile()),
              child: CircleAvatar(
                radius: 20,
                backgroundColor: Colors.grey.shade800,
                backgroundImage: user?.photoURL != null
                    ? NetworkImage(user!.photoURL!)
                    : const AssetImage("assets/images/default_avatar.png")
                as ImageProvider,
              ),
            ),
          ),
        ),
        title: Uihelper.bingo(
          imgurl: "bingo.png",
          height: 40,
          width: 120,
        ),
        // Same width as the leading area, so the logo is truly centered.
        actions: const [SizedBox(width: _sideWidth)],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Center(
                        child: Uihelper.CustomImage(imgurl: "selectmode.png"),
                      ),
                      const SizedBox(height: 48),
                      SizedBox(
                        width: _buttonWidth,
                        child: Uihelper.CustomButton(
                          buttonnname: "Online Multiplayer",
                          callback: () => _go(Multiplayer()),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: _buttonWidth,
                        child: Uihelper.CustomButton1(
                          buttonnname: "Single Player",
                          callback: () => _go(Gamesettingsingle()),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}