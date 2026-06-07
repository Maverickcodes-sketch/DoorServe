import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {

  final FirebaseAuth _auth =
      FirebaseAuth.instance;

  final GoogleSignIn _googleSignIn =
      GoogleSignIn.instance;

  Stream<User?> get userChanges =>
      _auth.authStateChanges();

  User? get currentUser =>
      _auth.currentUser;

  Future<UserCredential?> signInWithGoogle() async {

    try {

      await _googleSignIn.initialize(
        serverClientId: "770952773944-nb95vm25gb50ibeflm55sitm494rcdsl.apps.googleusercontent.com"
      );

      final GoogleSignInAccount googleUser =
      await _googleSignIn.authenticate();

      final GoogleSignInAuthentication auth =
          googleUser.authentication;

      final credential =
      GoogleAuthProvider.credential(
        idToken: auth.idToken,
      );

      return await _auth.signInWithCredential(
        credential,
      );

    } catch (e) {

      debugPrint(
        "Google Sign-In Error: $e",
      );

      return null;
    }
  }

  Future<void> signOut() async {

    try {

      await _googleSignIn.signOut();
      await _auth.signOut();

    } catch (e) {

      debugPrint("Sign Out Error: $e");

    }
  }
}
