import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// The Firebase instances the screens use. Tests swap in fakes.
class AppServices {
  static FirebaseAuth? _auth;
  static FirebaseFirestore? _firestore;

  static FirebaseAuth get auth => _auth ?? FirebaseAuth.instance;
  static FirebaseFirestore get firestore =>
      _firestore ?? FirebaseFirestore.instance;

  static User? get user => auth.currentUser;

  static DocumentReference<Map<String, dynamic>> room(String code) =>
      firestore.collection('rooms').doc(code);

  static DocumentReference<Map<String, dynamic>> userDoc(String uid) =>
      firestore.collection('users').doc(uid);

  /// Deletes everything stored about the signed-in player, then the account.
  /// Firebase asks for a recent sign-in, so reauthenticate first.
  static Future<void> deleteAccount() async {
    final user = auth.currentUser!;
    final profile = userDoc(user.uid);
    final rooms =
        List<String>.from((await profile.get()).data()?['rooms'] ?? []);
    // In small groups, as one batch holds at most 500 writes. The profile
    // goes last, so a failed attempt can be repeated.
    for (var i = 0; i < rooms.length; i += 400) {
      final batch = firestore.batch();
      for (final code in rooms.skip(i).take(400)) {
        batch.delete(room(code).collection('players').doc(user.uid));
      }
      await batch.commit();
    }
    await profile.delete();
    await user.delete();
  }

  @visibleForTesting
  static void override({FirebaseAuth? auth, FirebaseFirestore? firestore}) {
    _auth = auth;
    _firestore = firestore;
  }
}
