import 'package:flutter/material.dart';

import '../../../domain/constants/appcolors.dart';

/// A full-colour page with a scrolling body and an optional pinned [footer].
class AppPage extends StatelessWidget {
  final Color color;
  final String? title;
  final List<Widget> children;
  final Widget? footer;
  final Widget? leading;
  final List<Widget>? actions;

  const AppPage({
    super.key,
    this.color = AppColors.marigold,
    this.title,
    required this.children,
    this.footer,
    this.leading,
    this.actions,
  });

  /// Ink on the light backdrop, white on the dauber colours.
  static Color textOn(Color background) =>
      background == AppColors.marigold ? AppColors.ink : AppColors.paper;

  @override
  Widget build(BuildContext context) {
    final onColor = textOn(color);
    return Scaffold(
      backgroundColor: color,
      appBar: AppBar(
        backgroundColor: color,
        surfaceTintColor: Colors.transparent,
        foregroundColor: onColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        leading: leading,
        actions: actions,
        title: title == null
            ? null
            : Text(title!,
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall!
                    .copyWith(color: onColor)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: _Centered(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                ),
              ),
            ),
            if (footer != null) _Centered(child: footer!),
          ],
        ),
      ),
    );
  }
}

class _Centered extends StatelessWidget {
  final Widget child;
  const _Centered({required this.child});

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16), child: child),
        ),
      );
}

/// A sheet of white paper to put content on.
class PaperPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const PaperPanel(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(20)});

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: padding, child: child),
      );
}

/// The main action of a page. Shows a spinner and ignores taps while [busy].
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  const PrimaryButton(
      {super.key, required this.label, this.onPressed, this.busy = false});

  @override
  Widget build(BuildContext context) => FilledButton(
        style: FilledButton.styleFrom(
          disabledBackgroundColor: AppColors.ink.withValues(alpha: 0.55),
          disabledForegroundColor: AppColors.paper,
        ),
        onPressed: busy ? null : onPressed,
        child: busy
            ? const SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5, color: AppColors.paper))
            : Text(label),
      );
}

/// Profile photo, falling back to the first letter of the name.
class PlayerAvatar extends StatelessWidget {
  final String name;
  final String? photoUrl;
  final double radius;
  const PlayerAvatar(
      {super.key, required this.name, this.photoUrl, this.radius = 22});

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final hasPhoto = photoUrl != null && photoUrl!.isNotEmpty;
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.ink,
      foregroundImage: hasPhoto ? NetworkImage(photoUrl!) : null,
      onForegroundImageError: hasPhoto ? (_, __) {} : null,
      child: Text(
        trimmed.isEmpty ? '?' : trimmed.characters.first.toUpperCase(),
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontSize: radius * 0.85,
          fontWeight: FontWeight.w700,
          color: AppColors.paper,
        ),
      ),
    );
  }
}

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}
