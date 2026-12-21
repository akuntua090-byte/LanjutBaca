import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'auth_gate.dart';
import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/book_api_service.dart';
import 'services/fcm_service.dart';
import 'services/firestore_reading_service.dart';
import 'state/auth_state.dart';
import 'state/catalog_state.dart';
import 'state/preferences_state.dart';
import 'state/reading_list_state.dart';
import 'storage/local_database.dart';
import 'storage/preferences_storage.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // SRS 3.2: orientasi tegak. Tata letak dirancang untuk lebar 360-430 dp,
  // dan sejumlah layar tidak muat pada tinggi layar lanskap.
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  } catch (e) {
    debugPrint('Firebase initialization skipped or failed: $e');
  }

  final preferencesStorage = SharedPreferencesStorage();
  final localDatabase = SqfliteBookDatabase();
  final apiService = OpenLibraryBookApiService();
  final remoteService = FirestoreReadingService();
  final authService = FirebaseAuthService();
  final notificationService = FcmService();

  runApp(
    LanjutBacaApp(
      authService: authService,
      apiService: apiService,
      localDatabase: localDatabase,
      preferencesStorage: preferencesStorage,
      remoteService: remoteService,
      notificationService: notificationService,
      showSplash: true,
    ),
  );
}

class LanjutBacaApp extends StatelessWidget {
  const LanjutBacaApp({
    super.key,
    required this.authService,
    required this.apiService,
    required this.localDatabase,
    required this.preferencesStorage,
    required this.remoteService,
    required this.notificationService,
    this.showSplash = false,
  });

  final AuthService authService;
  final BookApiClient apiService;
  final LocalBookDatabase localDatabase;
  final PreferencesStorage preferencesStorage;
  final ReadingRemoteService remoteService;
  final NotificationService notificationService;
  final bool showSplash;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<PreferencesState>(
          create: (_) => PreferencesState(
            storage: preferencesStorage,
          )..initialize(),
        ),
        ChangeNotifierProvider<AuthState>(
          create: (_) => AuthState(
            authService: authService,
            remoteService: remoteService,
            notificationService: notificationService,
          ),
        ),
        ChangeNotifierProvider<CatalogState>(
          create: (_) => CatalogState(
            apiService: apiService,
            localDatabase: localDatabase,
            preferencesStorage: preferencesStorage,
          )..initialize(),
        ),
        ChangeNotifierProvider<ReadingListState>(
          create: (_) => ReadingListState(
            localDatabase: localDatabase,
            remoteService: remoteService,
            preferencesStorage: preferencesStorage,
            apiService: apiService,
          )..initialize(),
        ),
      ],
      child: Builder(
        builder: (context) {
          final themeMode = context.select<PreferencesState, ThemeMode>(
            (p) => p.themeMode,
          );
          final textScale = context.select<PreferencesState, double>(
            (p) => p.textScaleFactor,
          );

          return MaterialApp(
            title: 'LanjutBaca',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: themeMode,
            builder: (context, child) {
              final media = MediaQuery.of(context);
              final isDark = Theme.of(context).brightness == Brightness.dark;
              final overlayStyle = SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness:
                    isDark ? Brightness.light : Brightness.dark,
                statusBarBrightness:
                    isDark ? Brightness.dark : Brightness.light,
                systemNavigationBarColor:
                    isDark ? AppColors.darkCanvas : AppColors.kertas,
                systemNavigationBarDividerColor: Colors.transparent,
                systemNavigationBarIconBrightness:
                    isDark ? Brightness.light : Brightness.dark,
              );
              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: overlayStyle,
                child: MediaQuery(
                  data: media.copyWith(
                    textScaler: TextScaler.linear(textScale),
                  ),
                  child: child ?? const SizedBox.shrink(),
                ),
              );
            },
            home: AuthGate(showSplash: showSplash),
          );
        },
      ),
    );
  }
}
