import 'package:flutter/material.dart';

import '../../../domain/constants/appcolors.dart';
import '../../../domain/logic/bingo_rules.dart';
import 'bingo_ball.dart';

/// The player's sheet of bingo paper.
///
/// Called numbers get an ink dab. Numbers in a completed line are inked solid,
/// and each completed line lights one letter of the header.
class BingoCard extends StatelessWidget {
  final List<int> numbers;
  final Set<int> called;
  final Color color;
  final ValueChanged<int>? onTapNumber;

  const BingoCard({
    super.key,
    required this.numbers,
    required this.color,
    this.called = const {},
    this.onTapNumber,
  });

  @override
  Widget build(BuildContext context) {
    final lines = BingoRules.completedLines(numbers, called);
    final inLine = lines.expand((line) => line).toSet();

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BingoProgress(score: lines.length),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: color, width: 2),
              borderRadius: BorderRadius.circular(10),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: List.generate(
                BingoRules.size,
                (r) => Row(
                  children: List.generate(BingoRules.size, (c) {
                    final index = r * BingoRules.size + c;
                    final number = numbers[index];
                    return Expanded(
                      child: _Cell(
                        number: number,
                        index: index,
                        color: color,
                        marked: called.contains(number),
                        inLine: inLine.contains(index),
                        onTap: onTapNumber == null
                            ? null
                            : () => onTapNumber!(number),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// B-I-N-G-O, with one letter lit per completed line.
class BingoProgress extends StatelessWidget {
  final int score;
  final double? ballSize;

  const BingoProgress({super.key, required this.score, this.ballSize});

  @override
  Widget build(BuildContext context) {
    final earned = score.clamp(0, BingoRules.linesToWin);
    return Semantics(
      label: '$earned of 5 lines complete',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: ballSize == null ? MainAxisSize.max : MainAxisSize.min,
        children: List.generate(5, (i) {
          final ball = Padding(
            padding: EdgeInsets.symmetric(horizontal: ballSize == null ? 0 : 2),
            child: BingoBall(
              label: 'BINGO'[i],
              color: AppColors.balls[i],
              size: ballSize ?? 42,
              lit: i < earned,
            ),
          );
          return ballSize == null ? Expanded(child: Center(child: ball)) : ball;
        }),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  final int number;
  final int index;
  final Color color;
  final bool marked;
  final bool inLine;
  final VoidCallback? onTap;

  const _Cell({
    required this.number,
    required this.index,
    required this.color,
    required this.marked,
    required this.inLine,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Real dabs never land dead centre; nudge each cell's by a fixed amount.
    final nudge =
        Alignment(((index * 7) % 5 - 2) * 0.12, ((index * 3) % 5 - 2) * 0.12);
    const hairline = BorderSide(color: AppColors.rule);

    return Semantics(
      button: onTap != null,
      label: '$number${marked ? ', marked' : ''}',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: AppColors.paper,
        child: InkWell(
          onTap: onTap,
          child: AspectRatio(
            aspectRatio: 1,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              decoration: BoxDecoration(
                color: inLine ? color : color.withValues(alpha: 0),
                border: Border(
                  right: index % 5 < 4 ? hairline : BorderSide.none,
                  bottom: index < 20 ? hairline : BorderSide.none,
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Align(
                    alignment: nudge,
                    child: AnimatedScale(
                      scale: marked && !inLine ? 1 : 0,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutBack,
                      child: FractionallySizedBox(
                        widthFactor: 0.78,
                        heightFactor: 0.78,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: color.withValues(alpha: 0.34),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Text(
                    '$number',
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w700,
                      color: inLine ? AppColors.paper : AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
