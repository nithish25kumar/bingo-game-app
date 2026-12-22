import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/constants/appcolors.dart';
import '../../../domain/services/app_services.dart';
import '../playersplayarea/game.dart';
import '../widgets/app_page.dart';

/// The lobby: share the code and wait for everyone before starting.
class Room extends StatefulWidget {
  final Color selectedColor;
  final List<int> customBoard;
  final String roomCode;

  const Room({
    super.key,
    required this.selectedColor,
    required this.customBoard,
    required this.roomCode,
  });

  @override
  State<Room> createState() => _RoomState();
}

class _RoomState extends State<Room> {
  final _uid = AppServices.user?.uid;
  late final _room = AppServices.room(widget.roomCode);
  late final _players =
      _room.collection('players').orderBy('joinedAt').snapshots();
  StreamSubscription? _roomSub;
  bool _starting = false;
  bool _gameOpened = false;

  @override
  void initState() {
    super.initState();
    _roomSub = _room.snapshots().listen((doc) {
      if (mounted && doc.data()?['gameStarted'] == true) _openGame();
    });
  }

  @override
  void dispose() {
    _roomSub?.cancel();
    super.dispose();
  }

  void _openGame() {
    _gameOpened = true;
    _roomSub?.cancel();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => Game(
          roomCode: widget.roomCode,
          selectedColor: widget.selectedColor,
          customBoard: widget.customBoard,
        ),
      ),
    );
  }

  Future<void> _startGame(String firstUid) async {
    setState(() => _starting = true);
    try {
      await _room.update({'gameStarted': true, 'currentTurn': firstUid});
    } catch (_) {
      if (!mounted) return;
      setState(() => _starting = false);
      showMessage(context, "Couldn't start the game. Try again.");
    }
  }

  /// Without this, a player who backs out would stay in the turn order.
  void _removeSelf() {
    if (_uid == null) return;
    _room.collection('players').doc(_uid).delete().catchError((Object e) {
      debugPrint('Could not leave the room: $e');
    });
  }

  void _copyCode() {
    Clipboard.setData(ClipboardData(text: widget.roomCode));
    showMessage(context, 'Room code copied');
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop && !_gameOpened) _removeSelf();
      },
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _players,
        builder: (context, snapshot) {
          final players = snapshot.data?.docs ?? [];
          return AppPage(
            color: widget.selectedColor,
            title: 'Waiting room',
            footer: _footer(players),
            children: [
              _codePanel(context),
              const SizedBox(height: 12),
              _playersPanel(context, snapshot.hasError, players),
            ],
          );
        },
      ),
    );
  }

  Widget _codePanel(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return PaperPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Room code', style: text.titleMedium),
          const SizedBox(height: 10),
          Semantics(
            label: widget.roomCode.split('').join(' '),
            excludeSemantics: true,
            child: Row(
              children: [
                for (final char in widget.roomCode.split(''))
                  Expanded(
                    child: Container(
                      height: 54,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border:
                            Border.all(color: widget.selectedColor, width: 2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        char,
                        textScaler: TextScaler.noScaling,
                        style: text.headlineSmall,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _copyCode,
            icon: const Icon(Icons.copy_rounded),
            label: const Text('Copy code'),
          ),
        ],
      ),
    );
  }

  Widget _playersPanel(BuildContext context, bool failed,
      List<QueryDocumentSnapshot<Map<String, dynamic>>> players) {
    final text = Theme.of(context).textTheme;
    final hostUid = _hostUid(players);
    return PaperPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Players', style: text.titleMedium),
          if (failed)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text("Couldn't load the players. Check your connection."),
            )
          else if (players.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
          for (final doc in players)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(
                children: [
                  PlayerAvatar(
                    name: doc.data()['name'] ?? 'Player',
                    photoUrl: doc.data()['photoUrl'],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      doc.id == _uid ? 'You' : doc.data()['name'] ?? 'Player',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyLarge,
                    ),
                  ),
                  if (doc.id == hostUid)
                    Text('Host',
                        style: text.bodyMedium!
                            .copyWith(color: AppColors.inkSoft)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// The player who opened the room, or the longest-waiting one if they left.
  String? _hostUid(List<QueryDocumentSnapshot<Map<String, dynamic>>> players) {
    if (players.isEmpty) return null;
    final hosts = players.where((p) => p.data()['isHost'] == true);
    return (hosts.isEmpty ? players : hosts).first.id;
  }

  Widget _footer(List<QueryDocumentSnapshot<Map<String, dynamic>>> players) {
    final isHost = _uid != null && _hostUid(players) == _uid;
    final enough = players.length >= 2;
    if (isHost && enough) {
      return PrimaryButton(
        label: 'Start game',
        busy: _starting,
        onPressed: () => _startGame(players.first.id),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text(
        isHost
            ? 'You can start once a friend joins'
            : 'The host starts the game when everyone is in',
        textAlign: TextAlign.center,
        style: Theme.of(context)
            .textTheme
            .bodyLarge!
            .copyWith(color: AppColors.paper),
      ),
    );
  }
}
