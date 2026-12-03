import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'services/auth_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'utils/app_colors.dart';
import 'services/push_service.dart';
import 'services/auth_service.dart';
import 'screens/login_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/main_navigation.dart';
import 'screens/onboarding_screen.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'services/call_push.dart';

void main() {
  // كل طلبات http في التطبيق تمر عبر AuthClient (تجديد التوكن تلقائياً)
  http.runWithClient(_main, () => AuthClient());
}

Future<void> _main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    if (!kIsWeb) FirebaseMessaging.onBackgroundMessage(callPushBackgroundHandler);
    // تهيئة الإشعارات بعد تسجيل الدخول
  } catch (e) {
    // تجاهل لو فشل (للتطوير)
  }
  final prefs = await SharedPreferences.getInstance();
  final dark = prefs.getBool('dark_mode') ?? false;
  AppColors.apply(dark);
  ThemeController.dark.value = dark;
  runApp(const MobdiounApp());
}

class ThemeController {
  static final ValueNotifier<bool> dark = ValueNotifier<bool>(false);

  static Future<void> set(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', value);
    AppColors.apply(value);
    dark.value = value;
    _rebuildAll();
    Future.delayed(const Duration(milliseconds: 120), _rebuildAll);
    Future.delayed(const Duration(milliseconds: 450), _rebuildAll);
  }

  /// يعيد بناء كل الشاشات المفتوحة (الألوان ثابتة static فلا تتحدث وحدها)
  static void _rebuildAll() {
    void visit(Element e) {
      e.markNeedsBuild();
      e.visitChildren(visit);
    }

    final root = WidgetsBinding.instance.rootElement;
    if (root != null) visit(root);
  }
}

class MobdiounApp extends StatelessWidget {
  const MobdiounApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ThemeController.dark,
      builder: (context, isDark, _) => _buildApp(isDark),
    );
  }

  Widget _buildApp(bool isDark) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      scaffoldMessengerKey: appMessengerKey,
      title: 'مبدعون',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: isDark ? Brightness.dark : Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.copper,
          brightness: isDark ? Brightness.dark : Brightness.light,
          surface: AppColors.paperWhite,
        ),
        canvasColor: AppColors.paperWhite,
        dialogTheme: DialogThemeData(backgroundColor: AppColors.paperWhite),
        bottomSheetTheme: BottomSheetThemeData(backgroundColor: AppColors.paperWhite),
        primaryColor: AppColors.darkBrown,
        scaffoldBackgroundColor: AppColors.paperWhite,
        textTheme: GoogleFonts.cairoTextTheme(
          ThemeData(brightness: isDark ? Brightness.dark : Brightness.light).textTheme,
        ).apply(bodyColor: AppColors.darkBrown, displayColor: AppColors.darkBrown),
        iconTheme: IconThemeData(color: AppColors.darkBrown),
        appBarTheme: AppBarTheme(
          backgroundColor: AppColors.paperWhite,
          foregroundColor: AppColors.darkBrown,
          surfaceTintColor: Colors.transparent,
        ),
        listTileTheme: ListTileThemeData(
          textColor: AppColors.darkBrown,
          iconColor: AppColors.darkBrown,
          subtitleTextStyle: TextStyle(color: AppColors.mediumBrown),
        ),
        inputDecorationTheme: InputDecorationTheme(
          hintStyle: TextStyle(color: AppColors.mediumBrown),
          labelStyle: TextStyle(color: AppColors.mediumBrown),
        ),
        cardTheme: CardThemeData(color: AppColors.cream, surfaceTintColor: Colors.transparent),
        popupMenuTheme: PopupMenuThemeData(
          color: AppColors.cream,
          textStyle: TextStyle(color: AppColors.darkBrown),
        ),
        dividerColor: AppColors.darkBeige.withValues(alpha: 0.3),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: AppColors.darkBrown,
          contentTextStyle: TextStyle(color: AppColors.paperWhite),
        ),
        textSelectionTheme: TextSelectionThemeData(cursorColor: AppColors.copper),
        useMaterial3: true,
      ),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('ar', 'SA'),
      ],
      locale: const Locale('ar', 'SA'),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child!,
        );
      },
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _logoController;
  late AnimationController _textController;
  late Animation<double> _logoScale;
  late Animation<double> _logoFade;
  late Animation<double> _textFade;
  late Animation<Offset> _textSlide;
  @override
  void initState() {
    super.initState();
    
    _logoController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _textController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _logoScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween<double>(begin: 0.5, end: 1.1).chain(CurveTween(curve: Curves.easeOutBack)), weight: 70),
      TweenSequenceItem(tween: Tween<double>(begin: 1.1, end: 1.0).chain(CurveTween(curve: Curves.easeInOut)), weight: 30),
    ]).animate(_logoController);
    
    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeIn),
    );
    
    _textFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _textController, curve: Curves.easeIn),
    );
    
    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _textController, curve: Curves.easeOutCubic));
    
    _logoController.forward();
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) _textController.forward();
    });
    
    _checkLogin();
  }

  @override
  void dispose() {
    _logoController.dispose();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _checkLogin() async {
    await Future.delayed(const Duration(seconds: 2));
    final prefs = await SharedPreferences.getInstance();
    final onboardingDone = prefs.getBool('onboarding_completed') ?? false;
    final isLoggedIn = await AuthService.isLoggedIn();
    if (mounted) {
      Widget destination;
      if (isLoggedIn) {
        destination = const MainNavigation();
      } else if (!onboardingDone) {
        destination = const OnboardingScreen();
      } else {
        destination = const LoginScreen();
      }
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => destination),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration:  BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.paperWhite, AppColors.cream],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FadeTransition(
                opacity: _logoFade,
                child: ScaleTransition(
                  scale: _logoScale,
                  child: Image.asset('assets/images/logo.png', width: 120, height: 120),
                ),
              ),
              const SizedBox(height: 24),
              FadeTransition(
                opacity: _textFade,
                child: SlideTransition(
                  position: _textSlide,
                  child: Column(
                    children: [
                      Text(
                        'مبدعون',
                        style: GoogleFonts.amiri(
                          fontSize: 42,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkBrown,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'حيثُ تولدُ النصوص',
                        style: GoogleFonts.cairo(
                          fontSize: 16,
                          color: AppColors.copper,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
               CircularProgressIndicator(
                color: AppColors.copper,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
