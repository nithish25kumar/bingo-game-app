import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/constants/appcolors.dart';
import '../../../domain/services/app_services.dart';
import '../gameSettings/gameSettings.dart';
import '../widgets/app_page.dart';

class Joinroom extends StatefulWidget {
  const Joinroom({super.key});

  @override
  State<Joinroom> createState() => _JoinroomState();
}

class _JoinroomState extends State<Joinroom> {
  final TextEditingController _code = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _findRoom() async {
    final code = _code.text.trim().toUpperCase();
    if (code.length != 6) {
      setState(() => _error = 'Room codes have 6 characters');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });

    String? error;
    try {
      final room = await AppServices.room(code).get();
      if (!room.exists) {
        error = 'No room has this code. Check it with your friend.';
      } else if (room.data()?['gameStarted'] == true) {
        error = 'This game has already started';
      }
    } catch (_) {
      error = "Couldn't look up the room. Check your connection.";
    }

    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
    if (error == null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => Gamesettings(joinCode: code)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Join a room',
      footer:
          PrimaryButton(label: 'Find room', busy: _busy, onPressed: _findRoom),
      children: [
        const SizedBox(height: 8),
        PaperPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Room code', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              TextField(
                controller: _code,
                autofocus: true,
                enabled: !_busy,
                autocorrect: false,
                enableSuggestions: false,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.go,
                textAlign: TextAlign.center,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp('[a-zA-Z0-9]')),
                  LengthLimitingTextInputFormatter(6),
                  TextInputFormatter.withFunction((_, value) =>
                      value.copyWith(text: value.text.toUpperCase())),
                ],
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                onSubmitted: (_) => _findRoom(),
                style: const TextStyle(
                  fontSize: 28,
                  letterSpacing: 6,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
                decoration: InputDecoration(
                  errorText: _error,
                  errorMaxLines: 2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
