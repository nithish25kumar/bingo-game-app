import 'package:flutter/material.dart';

import '../../../domain/constants/appcolors.dart';
import 'app_page.dart';
import 'bingo_ball.dart';
import 'bingo_card.dart';

/// The layout both game modes share: last call, rivals, then your card.
class GameTable extends StatelessWidget {
  final Color color;
  final List<int> numbers;
  final Set<int> called;
  final int? lastCalled;
  final String status;
  final String detail;
  final Widget rivals;

  /// Shown above the card when the player has something other to do than call.
  final Widget? action;
  final ValueChanged<int> onTapNumber;
  final VoidCallback onExit;

  const GameTable({
    super.key,
    required this.color,
    required this.numbers,
    required this.called,
    required this.lastCalled,
    required this.status,
    required this.detail,
    required this.rivals,
    this.action,
    required this.onTapNumber,
    required this.onExit,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onExit();
      },
      child: AppPage(
        color: color,
        leading: IconButton(
          onPressed: onExit,
          tooltip: 'Leave game',
          icon: const Icon(Icons.close_rounded),
        ),
        children: [
          Row(
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                transitionBuilder: (child, animation) =>
                    ScaleTransition(scale: animation, child: child),
                child: lastCalled == null
                    ? const BingoBall(
                        key: ValueKey(0),
                        label: '–',
                        color: AppColors.marigold,
                        size: 76)
                    : BingoBall(
                        key: ValueKey(lastCalled),
                        label: '$lastCalled',
                        color: AppColors.marigold,
                        size: 76,
                      ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(status,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.headlineSmall!
                              .copyWith(color: AppColors.paper)),
                      Text(detail,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyMedium!
                              .copyWith(color: AppColors.paper)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (action != null) ...[const SizedBox(height: 14), action!],
          const SizedBox(height: 18),
          BingoCard(
            numbers: numbers,
            called: called,
            color: color,
            onTapNumber: onTapNumber,
          ),
          const SizedBox(height: 12),
          rivals,
        ],
      ),
    );
  }
}

/// Returns true when the player confirms they want to leave.
Future<bool> confirmLeave(BuildContext context, String consequence) async {
  final leave = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.paper,
      title: const Text('Leave this game?'),
      content: Text(consequence),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep playing')),
        TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Leave game')),
      ],
    ),
  );
  return leave ?? false;
}

enum ResultChoice { playAgain, menu }

/// Announces the winner. Returns null when the player goes back to the board.
Future<ResultChoice?> showResult(
  BuildContext context, {
  required String headline,
  bool canPlayAgain = false,
}) {
  return showModalBottomSheet<ResultChoice>(
    context: context,
    backgroundColor: AppColors.paper,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const BingoWordmark(animate: true),
            const SizedBox(height: 20),
            Text(headline,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.displaySmall),
            const SizedBox(height: 24),
            if (canPlayAgain) ...[
              PrimaryButton(
                label: 'Play again',
                onPressed: () => Navigator.pop(context, ResultChoice.playAgain),
              ),
              const SizedBox(height: 10),
            ],
            OutlinedButton(
              onPressed: () => Navigator.pop(context, ResultChoice.menu),
              child: const Text('Main menu'),
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Look at the board'),
            ),
          ],
        ),
      ),
    ),
  );
}
