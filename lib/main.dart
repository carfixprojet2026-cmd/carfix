import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'core/constants/app_colors.dart';
import 'core/constants/firebase_constants.dart';
import 'core/services/push_notification_service.dart';
import 'core/services/user_session.dart';
import 'features/splash/presentation/screens/splash_screen.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/auth/presentation/screens/pending_approval_screen.dart';
import 'features/client/presentation/screens/client_home_shell.dart';
import 'features/dashboard/presentation/screens/dashboard_screen.dart';
import 'features/garages/presentation/screens/garages_home_shell.dart';
import 'features/parts_shop/presentation/screens/parts_shop_settings_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
    await PushNotificationService.instance.initialize();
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
    return MaterialApp(
      title: 'CARfix - Precision Auto Care',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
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
  }

  Future<void> _navigateAfterSplash(BuildContext context) async {
    User? currentUser;
    try {
      currentUser = FirebaseAuth.instance.currentUser;
      currentUser ??= await FirebaseAuth.instance
          .authStateChanges()
          .first
          .timeout(const Duration(seconds: 2), onTimeout: () => null);
    } catch (_) {
      currentUser = null;
    }

    final restoredLocal = currentUser == null
        ? await UserSession.instance.restorePersistedSession()
        : false;

    final activeUid = currentUser?.uid ??
        (restoredLocal ? UserSession.instance.userId : null);
    final activeEmail = currentUser?.email ??
        (restoredLocal ? UserSession.instance.email : null);

    if (activeUid == null || activeUid.isEmpty) {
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
          .doc(activeUid)
          .get();

      if (!doc.exists && activeEmail != null && activeEmail.isNotEmpty) {
        final q = await firestore
            .collection(FirebaseConstants.colUsers)
            .where(FirebaseConstants.fieldEmail, isEqualTo: activeEmail)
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
        final email =
            data[FirebaseConstants.fieldEmail] as String? ?? activeEmail ?? '';
        final fullName = data[FirebaseConstants.fieldFullName] as String? ??
            currentUser?.displayName ??
            UserSession.instance.fullName ??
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
        unawaited(PushNotificationService.instance.registerForCurrentUser());

        final target = _screenForRole(
          userId: doc.id,
          email: email,
          fullName: fullName,
          role: role,
          isActive: isActive,
          status: status,
        );

        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => target),
        );
        return;
      }
    } catch (e) {
      debugPrint('Session restore note: $e');
    }

    // Fallback using restored local session (e.g. offline or portal account without Firestore doc)
    final fallbackEmail = activeEmail ?? '';
    final fallbackRole =
        UserSession.instance.role ?? FirebaseConstants.roleClient;
    final fallbackName = currentUser?.displayName ??
        UserSession.instance.fullName ??
        (fallbackEmail.contains('@')
            ? fallbackEmail.split('@').first
            : 'Driver');

    UserSession.instance.setUser(
      userId: activeUid,
      email: fallbackEmail,
      fullName: fallbackName,
      role: fallbackRole,
      phone: UserSession.instance.phone,
      avatarUrl: UserSession.instance.avatarUrl,
      wilaya: UserSession.instance.wilaya,
    );
    UserSession.instance.startListeningToUserDoc(activeUid);

    if (!context.mounted) return;
    final target = _screenForRole(
      userId: activeUid,
      email: fallbackEmail,
      fullName: fallbackName,
      role: fallbackRole,
      isActive: true,
      status: 'approved',
    );
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => target),
    );
  }

  Widget _screenForRole({
    required String userId,
    required String email,
    required String fullName,
    required String role,
    required bool isActive,
    required String status,
  }) {
    if (role == FirebaseConstants.roleAdmin) {
      return const DashboardScreen();
    }
    if (role == FirebaseConstants.roleClient) {
      return const ClientHomeShell();
    }
    if (isActive || status == 'approved') {
      if (role == FirebaseConstants.roleSparePartsDealer) {
        return const PartsShopSettingsScreen();
      }
      if (role == FirebaseConstants.roleOilChangeGarage) {
        return const GaragesHomeShell();
      }
      if (role == FirebaseConstants.roleScannerGarage) {
        return const GaragesHomeShell(isScannerMode: true);
      }
      return const DashboardScreen();
    }
    return PendingApprovalScreen(
      userId: userId,
      email: email,
      fullName: fullName,
      role: role,
      initialStatus: status,
    );
  }
}
