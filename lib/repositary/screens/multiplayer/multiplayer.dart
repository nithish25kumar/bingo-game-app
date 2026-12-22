import 'package:flutter/material.dart';

import '../../../domain/constants/appcolors.dart';
import '../gameSettings/gameSettings.dart';
import '../joinroom/joinroom.dart';
import '../widgets/app_page.dart';
import '../widgets/ticket.dart';

class Multiplayer extends StatelessWidget {
  const Multiplayer({super.key});

  @override
  Widget build(BuildContext context) {
    void open(Widget page) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => page));

    return AppPage(
      title: 'Play with friends',
      children: [
        const SizedBox(height: 8),
        Ticket(
          title: 'Open a room',
          subtitle: 'Get a code to share with your friends',
          color: AppColors.balls[3],
          icon: Icons.add_rounded,
          onTap: () => open(const Gamesettings()),
        ),
        const SizedBox(height: 14),
        Ticket(
          title: 'Join a room',
          subtitle: 'Type in the code a friend sent you',
          color: AppColors.balls[4],
          icon: Icons.login_rounded,
          onTap: () => open(const Joinroom()),
        ),
      ],
    );
  }
}
