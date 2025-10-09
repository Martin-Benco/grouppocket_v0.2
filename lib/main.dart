import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/main_screen.dart';
import 'dart:html' as html; // web-only open for feedback link
import 'providers/app_state.dart';
import 'services/firebase_service.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const GroupPocketApp());
}

class GroupPocketApp extends StatelessWidget {
  const GroupPocketApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider(create: (context) => FirebaseService()),
        ChangeNotifierProvider(create: (context) => AppState(firebaseService: context.read<FirebaseService>())),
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
          final width = MediaQuery.of(context).size.width;
          final double fontSize = width <= 420 ? 12 : (width <= 768 ? 13 : 14);
          final EdgeInsets bannerPadding = EdgeInsets.symmetric(
            vertical: width <= 420 ? 6 : 8,
            horizontal: 16,
          );
          return Column(
            mainAxisSize: MainAxisSize.max,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  const url = 'https://docs.google.com/forms/d/e/1FAIpQLSdTJ1YxddftZu1dJ04TYoRwjKMNKvSZCJMVs4rHfziuQafjgA/viewform?usp=header';
                  html.window.open(url, '_blank');
                },
                child: Container(
                  width: double.infinity,
                  padding: bannerPadding,
                  decoration: const BoxDecoration(
                    color: Color(0xFF5E18EA),
                  ),
                  child: Center(
                    child: Text(
                      'Zanechajte nám feedback! 🚀',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: fontSize,
                        letterSpacing: 0.2,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(child: child ?? const SizedBox.shrink()),
            ],
          );
        },
        home: const MainScreen(),
      ),
    );
  }
}