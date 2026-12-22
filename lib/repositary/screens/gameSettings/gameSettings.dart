import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../domain/logic/bingo_rules.dart';
import '../../../domain/services/app_services.dart';
import '../room/room.dart';
import '../widgets/app_page.dart';
import '../widgets/board_setup.dart';

/// Board setup for an online game. Opens a new room, or joins [joinCode].
class Gamesettings extends StatefulWidget {
  final String? joinCode;
  const Gamesettings({super.key, this.joinCode});

  @override
  State<Gamesettings> createState() => _GamesettingsState();
}

class _GamesettingsState extends State<Gamesettings> {
  bool _busy = false;

  bool get _isHost => widget.joinCode == null;

  Future<void> _enterRoom(Color color, List<int> board) async {
    final user = AppServices.user;
    if (user == null) {
      showMessage(context, 'Sign in again to play online');
      return;
    }
    setState(() => _busy = true);

    try {
      final code = widget.joinCode ?? await _unusedCode();
      final room = AppServices.room(code);

      if (!_isHost && (await room.get()).data()?['gameStarted'] == true) {
        if (!mounted) return;
        showMessage(context, 'This game has already started');
        setState(() => _busy = false);
        return;
      }

      final batch = AppServices.firestore.batch();
      if (_isHost) {
        batch.set(room, {
          // Installed copies of the previous version read these two fields.
          'selectedColor': color.toARGB32().toRadixString(16),
          'selectedTimer': 10,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      batch.set(room.collection('players').doc(user.uid), {
        'uid': user.uid,
        'name': user.displayName ?? 'Guest',
        'photoUrl': user.photoURL ?? '',
        'color': color.toARGB32(),
        'isHost': _isHost,
        'joinedAt': FieldValue.serverTimestamp(),
      });
      // Lets account deletion find every room that holds this player.
      batch.set(
          AppServices.userDoc(user.uid),
          {
            'rooms': FieldValue.arrayUnion([code])
          },
          SetOptions(merge: true));
      await batch.commit();

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              Room(roomCode: code, selectedColor: color, customBoard: board),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      showMessage(
          context,
          _isHost
              ? "Couldn't open the room. Check your connection and try again."
              : "Couldn't join the room. Check your connection and try again.");
    }
  }

  Future<String> _unusedCode() async {
    while (true) {
      final code = BingoRules.newRoomCode();
      if (!(await AppServices.room(code).get()).exists) return code;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BoardSetup(
      title: 'Your board',
      actionLabel: _isHost ? 'Open room' : 'Join room',
      busy: _busy,
      onDone: _enterRoom,
    );
  }
}
