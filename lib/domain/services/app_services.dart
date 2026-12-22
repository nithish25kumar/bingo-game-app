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

  @visibleForTesting
  static void override({FirebaseAuth? auth, FirebaseFirestore? firestore}) {
    _auth = auth;
    _firestore = firestore;
  }
}
