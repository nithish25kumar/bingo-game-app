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
        leadingWidth: 76,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: GestureDetector(
              onTap: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => Userprofile()),
                );
              },
              child: CircleAvatar(
                radius: 22,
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
        // Empty box the same width as the leading area, so the logo is
        // perfectly centered on screen.
        actions: const [SizedBox(width: 76)],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Uihelper.CustomImage(imgurl: "selectmode.png"),
                      const SizedBox(height: 48),
                      Uihelper.CustomButton(
                        buttonnname: "Online Multiplayer",
                        callback: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(builder: (_) => Multiplayer()),
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                      Uihelper.CustomButton1(
                        buttonnname: "Single Player",
                        callback: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                                builder: (_) => Gamesettingsingle()),
                          );
                        },
                      ),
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