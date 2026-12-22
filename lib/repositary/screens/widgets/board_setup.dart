import 'package:flutter/material.dart';

import '../../../domain/constants/appcolors.dart';
import '../../../domain/logic/bingo_rules.dart';
import 'app_page.dart';
import 'bingo_card.dart';

/// Pick an ink colour and deal a board, previewed live on the real card.
class BoardSetup extends StatefulWidget {
  final String title;
  final String actionLabel;
  final bool busy;
  final void Function(Color color, List<int> board) onDone;

  const BoardSetup({
    super.key,
    required this.title,
    required this.actionLabel,
    required this.onDone,
    this.busy = false,
  });

  @override
  State<BoardSetup> createState() => _BoardSetupState();
}

class _BoardSetupState extends State<BoardSetup> {
  Color _color = AppColors.daubers.values.first;
  List<int> _board = BingoRules.newBoard();

  @override
  Widget build(BuildContext context) {
    return AppPage(
      color: _color,
      title: widget.title,
      footer: PrimaryButton(
        label: widget.actionLabel,
        busy: widget.busy,
        onPressed: () => widget.onDone(_color, _board),
      ),
      children: [
        BingoCard(numbers: _board, color: _color),
        const SizedBox(height: 12),
        PaperPanel(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Ink colour',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final entry in AppColors.daubers.entries)
                    _InkDot(
                      name: entry.key,
                      color: entry.value,
                      selected: entry.value == _color,
                      onTap: () => setState(() => _color = entry.value),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () => setState(() => _board = BingoRules.newBoard()),
                icon: const Icon(Icons.shuffle_rounded),
                label: const Text('Shuffle numbers'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InkDot extends StatelessWidget {
  final String name;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _InkDot(
      {required this.name,
      required this.color,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      child: InkResponse(
        onTap: onTap,
        radius: 30,
        child: Container(
          width: 48,
          height: 48,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
                color: selected ? AppColors.ink : Colors.transparent,
                width: 2.5),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
            child: selected
                ? const Icon(Icons.check_rounded,
                    size: 20, color: AppColors.paper)
                : null,
          ),
        ),
      ),
    );
  }
}
