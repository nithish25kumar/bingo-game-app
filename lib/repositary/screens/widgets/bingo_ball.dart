import 'package:flutter/material.dart';

import '../../../domain/constants/appcolors.dart';

/// A bingo ball: a coloured sphere with a white face carrying [label].
class BingoBall extends StatelessWidget {
  final String label;
  final Color color;
  final double size;

  /// An unlit ball is only an outline: a letter that is not earned yet.
  final bool lit;

  const BingoBall({
    super.key,
    required this.label,
    required this.color,
    this.size = 48,
    this.lit = true,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.17),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: lit ? color : AppColors.paper,
        border: Border.all(
            color: lit ? color : AppColors.rule, width: size * 0.045),
      ),
      child: DecoratedBox(
        decoration:
            const BoxDecoration(shape: BoxShape.circle, color: AppColors.paper),
        child: FittedBox(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Text(
              label,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                height: 1.3,
                fontWeight: FontWeight.w700,
                color: lit ? AppColors.ink : AppColors.inkSoft,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The word BINGO as five balls that drop into place one after another.
class BingoWordmark extends StatelessWidget {
  final double ballSize;
  final bool animate;

  const BingoWordmark({super.key, this.ballSize = 52, this.animate = false});

  @override
  Widget build(BuildContext context) {
    final still = !animate || MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: 'Bingo',
      excludeSemantics: true,
      child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(5, (i) {
              final ball = Padding(
                padding: EdgeInsets.symmetric(horizontal: ballSize * 0.05),
                child: BingoBall(
                    label: 'BINGO'[i],
                    color: AppColors.balls[i],
                    size: ballSize),
              );
              if (still) return ball;
              return TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 1100),
                curve:
                    Interval(i * 0.12, 0.5 + i * 0.12, curve: Curves.bounceOut),
                builder: (_, t, child) => Transform.translate(
                  offset: Offset(0, (t - 1) * 420),
                  child: child,
                ),
                child: ball,
              );
            }),
          )),
    );
  }
}
