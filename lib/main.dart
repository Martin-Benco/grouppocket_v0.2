import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/main_screen.dart';
import 'providers/app_state.dart';
import 'providers/pocket_state.dart';
import 'services/firebase_service.dart';
import 'services/auth_service.dart';
import 'repositories/pocket_repository.dart';
import 'repositories/school_repository.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    print('DEBUG main: Firebase initialized successfully');
  } catch (e, stackTrace) {
    print('DEBUG main: Firebase initialization error: $e');
    print('DEBUG main: Stack trace: $stackTrace');
    rethrow;
  }
  runApp(const GroupPocketApp());
}

class GroupPocketApp extends StatelessWidget {
  const GroupPocketApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider(create: (context) => AuthService()),
        Provider(create: (context) => FirebaseService()),
        Provider(create: (context) => PocketRepository()),
        Provider(create: (context) => SchoolRepository()),
        ChangeNotifierProvider(create: (context) => AppState(
          firebaseService: context.read<FirebaseService>(),
          authService: context.read<AuthService>(),
        )),
        ChangeNotifierProvider(create: (context) => PocketState(
          pocketRepository: context.read<PocketRepository>(),
          schoolRepository: context.read<SchoolRepository>(),
          authService: context.read<AuthService>(),
        )),
      ],
      child: MaterialApp(
        title: 'GroupPocket',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primarySwatch: Colors.purple,
          primaryColor: const Color(0xFF5E18EA),
          scaffoldBackgroundColor: const Color(0xFF141414),
          textTheme: GoogleFonts.poppinsTextTheme().apply(
            bodyColor: Colors.white,
            displayColor: Colors.white,
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFF141414),
            foregroundColor: Colors.white,
            elevation: 0,
          ),
        ),
        builder: (context, child) {
          return child ?? const SizedBox.shrink();
        },
        home: const MainScreen(),
      ),
    );
  }
}