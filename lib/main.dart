// ignore_for_file: avoid_print, deprecated_member_use

import 'package:crew_up/screens/auth_screen.dart';
import 'package:crew_up/screens/main_tabs_screen.dart';
import 'package:crew_up/screens/user_type_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'firebase_options.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:crew_up/screens/loading_screen.dart';

// Top-level function to handle background messages
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Ensure Firebase is initialized for background message handling
  await Firebase.initializeApp(); 
  print('Handling a background message: ${message.messageId}');
}

class UserStatusManager extends StatefulWidget {
  const UserStatusManager({super.key});

  @override
  State<UserStatusManager> createState() => _UserStatusManagerState();
}

class _UserStatusManagerState extends State<UserStatusManager> with WidgetsBindingObserver {
  
  // Set to true after initial setup to prevent status updates during logout/disposal
  bool _isInitialSetupComplete = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setupPushNotifications();
    // Only set user status if a user is currently logged in at startup
    if (FirebaseAuth.instance.currentUser != null) {
      _setUserStatus(true);
    }
    _isInitialSetupComplete = true;
  }

  Future<bool> _isProfileCompleted(String uid) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      // CRITICAL CHECK: If doc doesn't exist (fresh sign-up), return false.
      if (!doc.exists) {
        return false; 
      }
      // Return true only if the field explicitly exists and is true
      return doc.data()?['isProfileCompleted'] == true; 
    } catch (e) {
      print('Error checking profile completion: $e');
      return false; 
    }
  }

  void _setupPushNotifications() async {
    final fcm = FirebaseMessaging.instance;
    await fcm.requestPermission();
    final token = await fcm.getToken();

    final user = FirebaseAuth.instance.currentUser;
    if (user != null && token != null) {
      FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({'fcmToken': token});
    }

    // Handle messages when app is in foreground
    FirebaseMessaging.onMessage.listen((message) {
      print('Got a message whilst in the foreground!');
      if (message.notification != null) {
        print('Message: ${message.notification!.body}');
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _setUserStatus(true);
    } else if (state == AppLifecycleState.paused) {
      // Set status to offline when app minimizes
      _setUserStatus(false); 
    }
    // We don't handle detached or inactive for status
  }

  void _setUserStatus(bool isOnline) {
    final user = FirebaseAuth.instance.currentUser;
    // CRITICAL: Only attempt to update status if a user is genuinely logged in
    if (user != null) {
      FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({
        'status': isOnline ? 'online' : 'offline',
        'lastSeen': isOnline ? null : Timestamp.now(),
      }).catchError((error) {
        // Catch errors like 'Document not found' during a quick logout/login cycle
        print("Failed to update status for ${user.uid}: $error");
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // CRITICAL FIX: Only set offline if we are disposing AND a user is still present.
    // This prevents trying to write to a document after a sign-out event.
    if (FirebaseAuth.instance.currentUser != null && _isInitialSetupComplete) {
       _setUserStatus(false);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (ctx, userSnapshot) {
        if (userSnapshot.connectionState == ConnectionState.waiting) {
          return const LoadingScreen(); // Use LoadingScreen for better UI
        }
        if (userSnapshot.hasData) {
          final user = userSnapshot.data!;

          // FutureBuilder is perfect here: it runs the check ONCE after login.
          return FutureBuilder<bool>(
            future: _isProfileCompleted(user.uid), 
            builder: (ctx, profileSnapshot) {
              if (profileSnapshot.connectionState == ConnectionState.waiting) {
                return const LoadingScreen();
              }

              final isCompleted = profileSnapshot.data ?? false; 

              if (isCompleted) {
                return const MainTabsScreen();
              } else {
                // If profile is NOT completed, go to the selection screen.
                // Ensures new users MUST select a type and complete a profile.
                return const UserTypeScreen();
              }
            },
          );
        }
        // No user logged in
        return const AuthScreen();
      },
    );
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Crew Up',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor:const Color.fromARGB(255, 18, 18, 18),
                colorScheme: ColorScheme.fromSeed(
          brightness: Brightness.dark,
          seedColor: const Color.fromARGB(255, 63, 17, 177),
          background: const Color.fromARGB(255, 18, 18, 18),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color.fromARGB(255, 28, 28, 28),
        ),
        cardTheme: const CardThemeData(
          color: Color.fromARGB(255, 33, 33, 33),
        ),
        textTheme: GoogleFonts.latoTextTheme(ThemeData.dark().textTheme),
        useMaterial3: true,
      ),
      home: const UserStatusManager(),
    );
  }
}