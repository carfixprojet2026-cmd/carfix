import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'core/constants/app_colors.dart';
import 'core/constants/firebase_constants.dart';
import 'core/services/user_session.dart';
import 'core/theme/theme_controller.dart';
import 'features/splash/presentation/screens/splash_screen.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/auth/presentation/screens/pending_approval_screen.dart';
import 'features/client/presentation/screens/client_home_shell.dart';
import 'features/dashboard/presentation/screens/dashboard_screen.dart';
import 'features/parts_shop/presentation/screens/parts_shop_settings_screen.dart';
import 'features/garages/presentation/screens/garages_home_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
    debugPrint('Firebase initialized successfully for carfix-33875.');
  } catch (e) {
    debugPrint('Firebase initialization note: $e');
  }

  // Set system UI overlay style to dark luxury theme
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.surfaceContainerLowest,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const CarFixApp());
}

class CarFixApp extends StatelessWidget {
  const CarFixApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeController.instance,
      builder: (context, _) {
        return MaterialApp(
          title: 'CARfix - Precision Auto Care',
          debugShowCheckedModeBanner: false,
          themeMode: ThemeController.instance.themeMode,
          theme: ThemeData(
            brightness: Brightness.light,
            scaffoldBackgroundColor: const Color(0xFFF4F5F7),
            colorScheme: const ColorScheme.light(
              primary: AppColors.primaryOrange,
              secondary: AppColors.orangeGlow,
              surface: Colors.white,
            ),
          ),
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            scaffoldBackgroundColor: AppColors.surface,
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primaryOrange,
              secondary: AppColors.orangeGlow,
              surface: AppColors.surfaceContainer,
            ),
          ),
          home: Builder(
            builder: (context) {
              return SplashScreen(
                onInitialized: () => _navigateAfterSplash(context),
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _navigateAfterSplash(BuildContext context) async {
    User? currentUser;
    try {
      currentUser = FirebaseAuth.instance.currentUser;
    } catch (_) {
      currentUser = null;
    }

    if (currentUser == null) {
      if (!context.mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      return;
    }

    // User is already signed in -> restore profile from Firestore and skip LoginScreen
    try {
      final firestore = FirebaseFirestore.instance;
      var doc = await firestore
          .collection(FirebaseConstants.colUsers)
          .doc(currentUser.uid)
          .get();

      if (!doc.exists && currentUser.email != null) {
        final q = await firestore
            .collection(FirebaseConstants.colUsers)
            .where(FirebaseConstants.fieldEmail, isEqualTo: currentUser.email)
            .limit(1)
            .get();
        if (q.docs.isNotEmpty) {
          doc = q.docs.first;
        }
      }

      if (!context.mounted) return;

      if (doc.exists) {
        final data = doc.data() ?? {};
        final role = data[FirebaseConstants.fieldRole] as String? ??
            FirebaseConstants.roleClient;
        final isActive = data[FirebaseConstants.fieldIsActive] == true;
        final status =
            data['status'] as String? ?? (isActive ? 'approved' : 'pending');
        final email = data[FirebaseConstants.fieldEmail] as String? ??
            currentUser.email ??
            '';
        final fullName = data[FirebaseConstants.fieldFullName] as String? ??
            currentUser.displayName ??
            (email.contains('@') ? email.split('@').first : 'Driver');
        final phone = data[FirebaseConstants.fieldPhoneNumber] as String? ?? '';
        final avatarUrl = data[FirebaseConstants.fieldAvatarUrl] as String?;
        final wilaya = data[FirebaseConstants.fieldWilaya] as String?;
        final rawVehicles = data['vehicles'];
        List<UserVehicle>? parsedVehicles;
        if (rawVehicles is List) {
          parsedVehicles = rawVehicles
              .whereType<Map>()
              .toList()
              .asMap()
              .entries
              .map((e) => UserVehicle.fromMap(
                    Map<String, dynamic>.from(e.value),
                    index: e.key,
                  ))
              .toList();
        }

        UserSession.instance.setUser(
          userId: doc.id,
          email: email,
          fullName: fullName,
          role: role,
          phone: phone,
          avatarUrl:
              (avatarUrl != null && avatarUrl.isNotEmpty) ? avatarUrl : null,
          wilaya: wilaya,
          vehicles: parsedVehicles,
          vehicleModel: data['vehicle_model'] as String?,
          vehicleYear: data['vehicle_year']?.toString(),
          vehiclePlate: data['license_plate'] as String?,
          vehicleVin: data['vin'] as String?,
          userData: data,
        );
        UserSession.instance.startListeningToUserDoc(doc.id);

        Widget target;
        if (role == FirebaseConstants.roleAdmin) {
          target = const DashboardScreen();
        } else if (role == FirebaseConstants.roleClient) {
          target = const ClientHomeShell();
        } else if (isActive || status == 'approved') {
          final nr = role.trim().toLowerCase();
          if (nr == FirebaseConstants.roleSparePartsDealer) {
            target = const PartsShopSettingsScreen();
          } else if (nr == FirebaseConstants.roleScannerGarage || nr.contains('scanner')) {
            target = const GaragesHomeShell(isScannerMode: true);
          } else if (nr == FirebaseConstants.roleOilChangeGarage || nr.contains('garage') || nr.contains('oil')) {
            target = const GaragesHomeShell();
          } else {
            target = const ClientHomeShell();
          }
        } else {
          target = PendingApprovalScreen(
            userId: doc.id,
            email: email,
            fullName: fullName,
            role: role,
          );
        }

        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => target),
        );
        return;
      }
    } catch (e) {
      debugPrint('Session restore note: $e');
    }

    // Fallback if offline while FirebaseAuth session is active
    final email = currentUser.email ?? '';
    UserSession.instance.setUser(
      userId: currentUser.uid,
      email: email,
      fullName: currentUser.displayName ??
          (email.contains('@') ? email.split('@').first : 'Driver'),
      role: FirebaseConstants.roleClient,
    );
    UserSession.instance.startListeningToUserDoc(currentUser.uid);

    if (!context.mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const ClientHomeShell()),
    );
  }
}
