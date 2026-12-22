import 'package:flutter/material.dart';

import '../../../domain/constants/appcolors.dart';
import '../../../domain/services/app_services.dart';
import '../multiplayer/multiplayer.dart';
import '../singleplayergame/gamesettingsingle.dart';
import '../userprofile/userprofile.dart';
import '../widgets/app_page.dart';
import '../widgets/bingo_ball.dart';
import '../widgets/ticket.dart';

class Selectmode extends StatelessWidget {
  const Selectmode({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AppServices.user;
    final name = user?.displayName ?? 'Guest';
    final text = Theme.of(context).textTheme;

    void open(Widget page) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => page));

    return AppPage(
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: IconButton(
            tooltip: 'Your profile',
            onPressed: () => open(const Userprofile()),
            icon: PlayerAvatar(name: name, photoUrl: user?.photoURL),
          ),
        ),
      ],
      children: [
        const Align(
            alignment: Alignment.centerLeft,
            child: BingoWordmark(animate: true)),
        const SizedBox(height: 28),
        Text('Ready to play, ${name.split(' ').first}?',
            style: text.displaySmall),
        const SizedBox(height: 24),
        Ticket(
          title: 'Play with friends',
          subtitle: 'Open a room or join one with a code',
          color: AppColors.balls[0],
          icon: Icons.groups_rounded,
          onTap: () => open(const Multiplayer()),
        ),
        const SizedBox(height: 14),
        Ticket(
          title: 'Play the bot',
          subtitle: 'A quick game on your own',
          color: AppColors.balls[1],
          icon: Icons.smart_toy_rounded,
          onTap: () => open(const Gamesettingsingle()),
        ),
        const SizedBox(height: 28),
        Text('How it works', style: text.titleMedium),
        const SizedBox(height: 4),
        Text(
          'Players take turns to call a number, and it is marked on every '
          'board. Rows, columns and diagonals all count. Finish five lines '
          'first to win.',
          style: text.bodyMedium,
        ),
      ],
    );
  }
}
