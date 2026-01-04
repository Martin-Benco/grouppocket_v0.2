import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class AuthService {
  late final FirebaseAuth _auth;
  GoogleSignIn? _googleSignIn;

  AuthService() {
    // Pre web, explicitne načítaj Firebase Auth s konkrétnou app inštanciou
    try {
      final app = Firebase.app();
      
      if (kIsWeb) {
        print('DEBUG AuthService: Web platform detected');
        print('DEBUG AuthService: Firebase app name: ${app.name}');
        print('DEBUG AuthService: Firebase app options projectId: ${app.options.projectId}');
        print('DEBUG AuthService: Firebase app options authDomain: ${app.options.authDomain}');
        print('DEBUG AuthService: Firebase app options apiKey: ${app.options.apiKey?.substring(0, 10)}...');
        
        // Skontroluj či authDomain je nastavený
        if (app.options.authDomain == null || app.options.authDomain!.isEmpty) {
          print('ERROR AuthService: authDomain is missing!');
        }
        
        // Pre web, explicitne vytvor FirebaseAuth inštanciu s app
        _auth = FirebaseAuth.instanceFor(app: app);
        print('DEBUG AuthService: FirebaseAuth instance created for web app');
        
        // GoogleSignIn sa inicializuje lazy (až keď je potrebný)
        // Pre web vyžaduje explicitné clientId
        print('DEBUG AuthService: GoogleSignIn will be initialized lazily');
      } else {
        _auth = FirebaseAuth.instance;
        print('DEBUG AuthService: Firebase Auth initialized for non-web platform');
      }
      
      print('DEBUG AuthService: Current user: ${_auth.currentUser?.email ?? "null"}');
    } catch (e, stackTrace) {
      print('ERROR AuthService: Failed to initialize Firebase Auth: $e');
      print('ERROR AuthService: Stack trace: $stackTrace');
      // Fallback na default inštanciu
      _auth = FirebaseAuth.instance;
      print('DEBUG AuthService: Using fallback FirebaseAuth.instance');
    }
  }

  // Lazy getter pre GoogleSignIn - inicializuje sa až keď je potrebný
  GoogleSignIn get googleSignIn {
    if (_googleSignIn == null) {
      if (kIsWeb) {
        print('DEBUG AuthService: Initializing GoogleSignIn for web with clientId');
        _googleSignIn = GoogleSignIn(
          clientId: '321578774200-eicitt5ja3h9ie93rocf3lm09t92l772.apps.googleusercontent.com',
        );
      } else {
        print('DEBUG AuthService: Initializing GoogleSignIn for non-web platform');
        _googleSignIn = GoogleSignIn();
      }
    }
    return _googleSignIn!;
  }

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Auth state stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Sign up with email and password
  Future<AuthResult> signUpWithEmailPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      // Validácia pred odoslaním
      final trimmedEmail = email.trim();
      if (trimmedEmail.isEmpty) {
        return AuthResult.error('E-mail nemôže byť prázdny.');
      }
      
      if (password.isEmpty) {
        return AuthResult.error('Heslo nemôže byť prázdne.');
      }
      
      if (password.length < 6) {
        return AuthResult.error('Heslo musí mať najmenej 6 znakov.');
      }
      
      print('DEBUG: Attempting to create user with email: $trimmedEmail');
      print('DEBUG: Firebase Auth instance: ${_auth.app.name}');
      print('DEBUG: Firebase Auth config authDomain: ${_auth.app.options.authDomain}');
      print('DEBUG: Firebase Auth config projectId: ${_auth.app.options.projectId}');
      print('DEBUG: Firebase Auth config apiKey present: ${_auth.app.options.apiKey != null}');
      
      // Skontroluj či Firebase Auth je správne inicializovaný
      if (kIsWeb) {
        print('DEBUG: Web platform - checking Firebase Auth initialization');
        try {
          // Pokús sa získať Auth instance
          final testAuth = FirebaseAuth.instanceFor(app: Firebase.app());
          print('DEBUG: Firebase Auth instance test successful');
        } catch (e) {
          print('ERROR: Firebase Auth instance test failed: $e');
        }
      }
      
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      );

      print('DEBUG: User created successfully: ${userCredential.user?.uid}');

      // Update display name if provided
      if (displayName != null && displayName.isNotEmpty && userCredential.user != null) {
        try {
          await userCredential.user!.updateDisplayName(displayName.trim());
          await userCredential.user!.reload();
          print('DEBUG: Display name updated: $displayName');
        } catch (e) {
          print('DEBUG: Warning - failed to update display name: $e');
          // Necháme to prejsť, nie je to kritické
        }
      }

      return AuthResult.success(userCredential.user);
    } on FirebaseAuthException catch (e) {
      print('DEBUG: FirebaseAuthException: code=${e.code}, message=${e.message}');
      String message;
      switch (e.code) {
        case 'weak-password':
          message = 'Heslo je príliš slabé. Použite najmenej 6 znakov.';
          break;
        case 'email-already-in-use':
          message = 'Tento e-mail je už registrovaný.';
          break;
        case 'invalid-email':
          message = 'Neplatný formát e-mailu.';
          break;
        case 'operation-not-allowed':
          message = 'Email/Password prihlásenie nie je povolené v Firebase Console!\n\nChoď do: Firebase Console → Authentication → Sign-in method → Email/Password → Enable';
          break;
        case 'configuration-not-found':
          message = 'Firebase Auth konfigurácia nebola nájdená!\n\n1. Skontroluj Firebase Console → Authentication → Sign-in method → Email/Password je povolený\n2. Skontroluj Authorized domains obsahuje localhost';
          break;
        case 'network-request-failed':
          message = 'Problém s internetovým pripojením. Skontroluj pripojenie.';
          break;
        default:
          message = 'Chyba pri registrácii: ${e.message ?? e.code ?? 'Neznáma chyba'}';
      }
      return AuthResult.error(message);
    } catch (e, stackTrace) {
      print('DEBUG: Unexpected error: $e');
      print('DEBUG: Stack trace: $stackTrace');
      return AuthResult.error('Nastala neočakávaná chyba: ${e.toString()}');
    }
  }

  // Sign in with email and password
  Future<AuthResult> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    try {
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return AuthResult.success(userCredential.user);
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'user-not-found':
          message = 'Používateľ s týmto e-mailom nebol nájdený.';
          break;
        case 'wrong-password':
          message = 'Nesprávne heslo.';
          break;
        case 'invalid-email':
          message = 'Neplatný formát e-mailu.';
          break;
        case 'user-disabled':
          message = 'Tento účet bol deaktivovaný.';
          break;
        default:
          message = 'Chyba pri prihlásení: ${e.message ?? 'Neznáma chyba'}';
      }
      return AuthResult.error(message);
    } catch (e) {
      return AuthResult.error('Nastala neočakávaná chyba: $e');
    }
  }

  // Sign in with Google
  Future<AuthResult> signInWithGoogle() async {
    try {
      // Trigger the authentication flow
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

      if (googleUser == null) {
        // User cancelled the sign-in
        return AuthResult.error('Prihlásenie cez Google bolo zrušené.');
      }

      // Obtain the auth details from the request
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // Create a new credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in to Firebase with the Google credential
      final userCredential = await _auth.signInWithCredential(credential);
      return AuthResult.success(userCredential.user);
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'account-exists-with-different-credential':
          message = 'Účet s týmto e-mailom už existuje s inou metódou prihlásenia.';
          break;
        case 'invalid-credential':
          message = 'Neplatné prihlasovacie údaje.';
          break;
        default:
          message = 'Chyba pri prihlásení cez Google: ${e.message ?? 'Neznáma chyba'}';
      }
      return AuthResult.error(message);
    } catch (e) {
      return AuthResult.error('Nastala neočakávaná chyba pri prihlásení cez Google: $e');
    }
  }

  // Sign out
  Future<void> signOut() async {
    await Future.wait([
      _auth.signOut(),
      _googleSignIn?.signOut() ?? Future.value(),
    ]);
  }

  // Reset password
  Future<AuthResult> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return AuthResult.success(null, message: 'Odkaz na reset hesla bol odoslaný na váš e-mail.');
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'user-not-found':
          message = 'Používateľ s týmto e-mailom nebol nájdený.';
          break;
        case 'invalid-email':
          message = 'Neplatný formát e-mailu.';
          break;
        default:
          message = 'Chyba pri posielaní e-mailu: ${e.message ?? 'Neznáma chyba'}';
      }
      return AuthResult.error(message);
    } catch (e) {
      return AuthResult.error('Nastala neočakávaná chyba: $e');
    }
  }

  // Delete account
  Future<AuthResult> deleteAccount() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return AuthResult.error('Nie ste prihlásení.');
      }
      await user.delete();
      return AuthResult.success(null, message: 'Účet bol úspešne zmazaný.');
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'requires-recent-login':
          message = 'Pre mazanie účtu sa musíte znovu prihlásiť.';
          break;
        default:
          message = 'Chyba pri mazaní účtu: ${e.message ?? 'Neznáma chyba'}';
      }
      return AuthResult.error(message);
    } catch (e) {
      return AuthResult.error('Nastala neočakávaná chyba: $e');
    }
  }

  // Update display name
  Future<AuthResult> updateDisplayName(String displayName) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return AuthResult.error('Nie ste prihlásení.');
      }
      await user.updateDisplayName(displayName.trim());
      await user.reload();
      return AuthResult.success(user);
    } on FirebaseAuthException catch (e) {
      return AuthResult.error('Chyba pri aktualizácii mena: ${e.message ?? 'Neznáma chyba'}');
    } catch (e) {
      return AuthResult.error('Nastala neočakávaná chyba: $e');
    }
  }
}

// Result class for auth operations
class AuthResult {
  final bool success;
  final User? user;
  final String? error;
  final String? message;

  AuthResult.success(this.user, {this.message})
      : success = true,
        error = null;

  AuthResult.error(this.error)
      : success = false,
        user = null,
        message = null;
}


