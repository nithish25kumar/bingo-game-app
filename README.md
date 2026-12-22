🎯 **Five Line Bingo – A Flutter Bingo Game**

Five Line Bingo is a turn-based Bingo game built with Flutter and Firebase. Play online with friends in a private room, or play a quick game against a bot.

![Home, board setup and game screens](docs/screens.png)

📱 [**Download APK**](https://drive.google.com/file/d/1mzUEhcqENRMaLyP8UW__apnpm4_FtH4Q/view?usp=sharing)
🐦 [**Twitter**](https://x.com/Nithish37951963)
🔗 [**LinkedIn**](https://www.linkedin.com/in/nithish-kumar-9b29b3287/)

🧑‍💻 **Developed By**

**Nithish Kumar K**
3rd Year M.Tech Integrated Software Engineering
VIT University, Vellore
📧 **[nithish25may2005@gmail.com](mailto:nithish25may2005@gmail.com)**

🎲 **How to Play**

1. Every player has a 5x5 board with the numbers 1 to 25 in a different order.
2. Players take turns to call a number. It is marked on every board.
3. Each completed row, column or diagonal earns one letter of B-I-N-G-O.
4. The first player to complete five lines wins. If one call finishes two boards, the player who called it wins.

🚀 **Features**

🔐 Google Sign-In – Sign in with your Google account.

🕹️ Online Rooms – Open a room, share its 6-character code, and play in real time.

🤖 Single-Player Mode – Take turns against a bot with its own hidden board.

🎨 Your Own Board – Pick an ink colour and shuffle your numbers before each game.

⏭️ No Stuck Games – Skip a player who takes longer than 30 seconds. They can come back at any time.

🛠️ **Run It Yourself**

You need Flutter 3.47 or later, and an Android device or emulator.

```
git clone https://github.com/nithish25kumar/bingo-game-app.git
cd bingo-game-app
flutter pub get
flutter run
```

`android/gradle/wrapper/gradle-wrapper.properties` points to a Gradle file on the developer's Mac. On another computer, change `distributionUrl` to `https\://services.gradle.org/distributions/gradle-9.1.0-bin.zip`.

To use your own Firebase project, run `flutterfire configure`, then turn on Google sign-in and Cloud Firestore in the Firebase console.

Run the tests with `flutter test`. They use a simulated Firebase, so they work offline.

📁 **Project Structure**

- `lib/domain/logic` – game rules
- `lib/domain/services` – access to Firebase
- `lib/domain/constants` – colours and theme
- `lib/repositary/screens` – screens, with shared parts in `widgets`
- `test` – tests for the rules and the main screens
