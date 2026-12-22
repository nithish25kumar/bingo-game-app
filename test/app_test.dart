import 'package:bingo/domain/constants/appcolors.dart';
import 'package:bingo/domain/constants/appthemes.dart';
import 'package:bingo/domain/services/app_services.dart';
import 'package:bingo/repositary/screens/gameSettings/gameSettings.dart';
import 'package:bingo/repositary/screens/joinroom/joinroom.dart';
import 'package:bingo/repositary/screens/playersplayarea/game.dart';
import 'package:bingo/repositary/screens/room/room.dart';
import 'package:bingo/repositary/screens/selectmode/selectmode.dart';
import 'package:bingo/repositary/screens/singleplayergame/gamesingle.dart';
import 'package:bingo/repositary/screens/splashpage/siginPage.dart';
import 'package:bingo/repositary/screens/splashpage/splashscreen.dart';
import 'package:bingo/repositary/screens/userprofile/userprofile.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final board = List.generate(25, (i) => i + 1);

void main() {
  late FakeFirebaseFirestore db;

  void signIn({String? name = 'Asha Rao', bool signedIn = true}) {
    AppServices.override(
      auth: MockFirebaseAuth(
          signedIn: signedIn, mockUser: MockUser(uid: 'me', displayName: name)),
      firestore: db,
    );
  }

  setUp(() {
    db = FakeFirebaseFirestore();
    signIn();
  });

  Future<void> open(WidgetTester tester, Widget page,
      {bool onMenu = false, Size size = const Size(360, 640)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(
      theme: Appthemes.theme,
      navigatorKey: key,
      home: onMenu ? const Selectmode() : page,
    ));
    if (onMenu) {
      key.currentState!.push(MaterialPageRoute(builder: (_) => page));
    }
    await tester.pumpAndSettle();
  }

  Future<void> tapNumber(WidgetTester tester, int number) async {
    final cell = find.text('$number').last;
    await tester.ensureVisible(cell);
    await tester.tap(cell);
    await tester.pumpAndSettle();
  }

  Future<void> addPlayer(String uid, String name, int second,
          {bool isHost = false}) =>
      db.doc('rooms/ABC234/players/$uid').set({
        'name': name,
        'isHost': isHost,
        'joinedAt': Timestamp(second, 0),
      });

  Future<Map<String, dynamic>> room() async =>
      (await db.doc('rooms/ABC234').get()).data()!;

  Widget lobby() => Room(
      roomCode: 'ABC234',
      selectedColor: AppColors.daubers['Blue']!,
      customBoard: board);
  Widget game() => Game(
      roomCode: 'ABC234',
      selectedColor: AppColors.daubers['Blue']!,
      customBoard: board);

  group('launch', () {
    testWidgets('a signed-in player goes straight to the menu', (tester) async {
      await open(tester, const Splashscreen());
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.byType(Selectmode), findsOneWidget);
    });

    testWidgets('a signed-out player sees sign-in', (tester) async {
      signIn(signedIn: false);
      await open(tester, const Splashscreen());
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.byType(Siginpage), findsOneWidget);
    });
  });

  group('profile', () {
    testWidgets('opens for an account without a name or photo', (tester) async {
      signIn(name: null);
      await open(tester, const Userprofile());
      expect(tester.takeException(), isNull);
      expect(find.text('Sign out'), findsOneWidget);
    });

    testWidgets('saves the country', (tester) async {
      await open(tester, const Userprofile());
      await tester.tap(find.text('Choose country'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Japan').last);
      await tester.pumpAndSettle();
      expect((await db.doc('users/me').get()).data()?['country'], 'Japan');
    });
  });

  group('deleting the account', () {
    testWidgets('asks first, and keeping the account changes nothing',
        (tester) async {
      await db.doc('users/me').set({'uid': 'me'});
      await open(tester, const Userprofile());
      await tester.ensureVisible(find.text('Delete account'));
      await tester.tap(find.text('Delete account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep account'));
      await tester.pumpAndSettle();
      expect((await db.doc('users/me').get()).exists, isTrue);
    });

    test('removes the profile and the player from every room', () async {
      await db.doc('users/me').set({
        'uid': 'me',
        'rooms': ['ABC234', 'XYZ789'],
      });
      for (final path in ['ABC234/players/me', 'XYZ789/players/me']) {
        await db.doc('rooms/$path').set({'name': 'Asha'});
      }
      await addPlayer('ravi', 'Ravi', 1);
      await AppServices.deleteAccount();
      expect((await db.doc('users/me').get()).exists, isFalse);
      expect((await db.doc('rooms/ABC234/players/me').get()).exists, isFalse);
      expect((await db.doc('rooms/XYZ789/players/me').get()).exists, isFalse);
      expect((await db.doc('rooms/ABC234/players/ravi').get()).exists, isTrue);
    });
  });

  group('single player', () {
    testWidgets('the bot answers, and the game can be played to the end',
        (tester) async {
      await open(
          tester,
          Gamesingle(
              selectedColor: AppColors.daubers['Red']!, customBoard: board),
          onMenu: true);
      expect(find.text('Your turn'), findsOneWidget);
      await tapNumber(tester, 1);
      expect(find.text('Bot is choosing'), findsOneWidget);

      final result = find.text('Play again');
      for (var n = 2; n <= 25 && result.evaluate().isEmpty; n++) {
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        if (result.evaluate().isEmpty) await tapNumber(tester, n);
      }
      expect(result, findsOneWidget);

      await tester.tap(result);
      await tester.pumpAndSettle();
      expect(find.text('Tap any number to call it'), findsOneWidget);
    });
  });

  group('joining a room', () {
    testWidgets('accepts a lower-case code and enters the lobby',
        (tester) async {
      await db.doc('rooms/ABC234').set({'selectedTimer': 10});
      await addPlayer('ravi', 'Ravi', 1, isHost: true);
      await open(tester, const Joinroom());
      await tester.enterText(find.byType(TextField), 'abc234');
      await tester.tap(find.text('Find room'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Join room'));
      await tester.pumpAndSettle();
      expect(find.byType(Room), findsOneWidget);
      expect(find.text('Ravi'), findsOneWidget);
      expect(find.text('Start game'), findsNothing);
    });

    testWidgets('refuses unknown rooms and started games', (tester) async {
      await db.doc('rooms/ABC234').set({'gameStarted': true});
      await open(tester, const Joinroom());
      await tester.enterText(find.byType(TextField), 'ZZZZZZ');
      await tester.tap(find.text('Find room'));
      await tester.pumpAndSettle();
      expect(find.textContaining('No room has this code'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'ABC234');
      await tester.tap(find.text('Find room'));
      await tester.pumpAndSettle();
      expect(find.text('This game has already started'), findsOneWidget);
    });
  });

  group('lobby', () {
    testWidgets('the host opens a room and can start with two players',
        (tester) async {
      await open(tester, const Gamesettings());
      await tester.tap(find.text('Open room'));
      await tester.pumpAndSettle();
      expect(find.text('You can start once a friend joins'), findsOneWidget);

      final code = (await db.collection('rooms').get()).docs.single.id;
      await db.doc('rooms/$code/players/ravi').set({
        'name': 'Ravi',
        'isHost': false,
        'joinedAt': Timestamp(9999999999, 0)
      });
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start game'));
      await tester.pumpAndSettle();
      expect(find.byType(Game), findsOneWidget);
      expect(find.text('Your turn'), findsOneWidget);
      expect((await db.doc('rooms/$code/players/me').get()).exists, isTrue);
    });

    testWidgets('going back removes the player from the room', (tester) async {
      await db.doc('rooms/ABC234').set({'selectedTimer': 10});
      await addPlayer('me', 'Asha', 1);
      await open(tester, lobby(), onMenu: true);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect((await db.doc('rooms/ABC234/players/me').get()).exists, isFalse);
    });

    testWidgets('someone else can start when the host has left',
        (tester) async {
      await db.doc('rooms/ABC234').set({'selectedTimer': 10});
      await addPlayer('me', 'Asha', 2);
      await addPlayer('zoe', 'Zoe', 3);
      await open(tester, lobby());
      expect(find.text('Start game'), findsOneWidget);
    });
  });

  group('online game', () {
    // Players are stored without a uid field, as the previous version did.
    setUp(() async {
      await db
          .doc('rooms/ABC234')
          .set({'gameStarted': true, 'currentTurn': 'me'});
      await addPlayer('me', 'Asha', 1, isHost: true);
      await addPlayer('ravi', 'Ravi', 2);
    });

    testWidgets('a call is shared and passes the turn', (tester) async {
      await open(tester, game());
      expect(tester.takeException(), isNull);
      await tapNumber(tester, 7);
      expect((await room())['calledNumbers'], [7]);
      expect(find.text("Ravi's turn"), findsOneWidget);

      await tapNumber(tester, 8);
      expect((await room())['calledNumbers'], [7]);
      expect(find.text('Wait for your turn'), findsOneWidget);

      final me = await db.doc('rooms/ABC234/players/me').get();
      expect(me['joinedAt'], Timestamp(1, 0), reason: 'turn order is kept');
    });

    testWidgets('finishing five lines wins', (tester) async {
      await open(tester, game());
      await db.doc('rooms/ABC234').update({
        'calledNumbers': [for (var n = 1; n <= 20; n++) n],
      });
      await tester.pumpAndSettle();
      await tapNumber(tester, 21);
      expect((await room())['winner'], 'me');
      expect(find.text('You win!'), findsWidgets);
    });

    testWidgets("a rival's win is announced by name", (tester) async {
      await open(tester, game());
      await db.doc('rooms/ABC234').update({'winner': 'ravi'});
      await tester.pumpAndSettle();
      expect(find.text('Ravi wins'), findsWidgets);
    });

    testWidgets('a player who takes too long can be skipped', (tester) async {
      await addPlayer('zoe', 'Zoe', 3);
      await open(tester, game());
      await tapNumber(tester, 7);
      expect(find.text('Skip Ravi'), findsNothing);

      await tester.pump(const Duration(seconds: 31));
      await tester.tap(find.text('Skip Ravi'));
      await tester.pumpAndSettle();
      expect((await room())['currentTurn'], 'zoe');
      expect(find.text('Ravi (away)'), findsOneWidget);

      // The next round passes over Ravi without another wait.
      await db.doc('rooms/ABC234').update({
        'calledNumbers': [7, 8],
        'currentTurn': 'me',
      });
      await tester.pumpAndSettle();
      await tapNumber(tester, 9);
      expect((await room())['currentTurn'], 'zoe');
    });

    testWidgets('a call that arrives in time removes the skip button',
        (tester) async {
      await open(tester, game());
      await tapNumber(tester, 7);
      await tester.pump(const Duration(seconds: 31));
      expect(find.text('Skip Ravi'), findsOneWidget);
      await db.doc('rooms/ABC234').update({
        'calledNumbers': [7, 8],
        'currentTurn': 'me',
      });
      await tester.pumpAndSettle();
      expect(find.text('Skip Ravi'), findsNothing);
      expect(find.text('Your turn'), findsOneWidget);
    });

    testWidgets('a skipped player can come back', (tester) async {
      await db.doc('rooms/ABC234').update({
        'currentTurn': 'ravi',
        'awayPlayers': ['me'],
      });
      await open(tester, game());
      await tester.tap(find.textContaining("I'm back"));
      await tester.pumpAndSettle();
      expect((await room())['awayPlayers'], isEmpty);
      expect(find.textContaining("I'm back"), findsNothing);
    });

    testWidgets('leaving hands over the turn', (tester) async {
      await open(tester, game(), onMenu: true);
      await tester.tap(find.byTooltip('Leave game'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leave game'));
      await tester.pumpAndSettle();
      expect((await room())['currentTurn'], 'ravi');
      expect((await db.doc('rooms/ABC234/players/me').get()).exists, isFalse);
      expect(find.byType(Selectmode), findsOneWidget);
    });
  });
}
