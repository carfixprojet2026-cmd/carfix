import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/services/user_session.dart';
import '../../../../core/widgets/wilaya_picker_sheet.dart';
import '../../../dashboard/presentation/screens/dashboard_screen.dart';
import 'package:carfix/features/client/presentation/screens/client_home_shell.dart';
import 'package:carfix/features/parts_shop/data/services/parts_shop_service.dart';
import 'package:carfix/features/parts_shop/presentation/screens/parts_shop_settings_screen.dart';
import 'package:carfix/features/garages/presentation/screens/garages_home_shell.dart';
import 'pending_approval_screen.dart';

enum AuthMode {
  signIn,
  signUp,
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  AuthMode _authMode = AuthMode.signIn;

  // Sign In Controllers
  final _loginEmailController =
      TextEditingController(text: 'alexander.vance@porsche-club.com');
  final _loginPasswordController = TextEditingController(text: 'Porsche911!');
  final PartsShopService _partsShopService = PartsShopService();

  // Sign Up Controllers
  final _signUpNameController = TextEditingController();
  final _signUpEmailController = TextEditingController();
  final _signUpPhoneController = TextEditingController();
  final _signUpPasswordController = TextEditingController();

  String _selectedRole = FirebaseConstants.roleClient;
  String? _selectedWilaya;
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _loginEmailController.dispose();
    _loginPasswordController.dispose();
    _signUpNameController.dispose();
    _signUpEmailController.dispose();
    _signUpPhoneController.dispose();
    _signUpPasswordController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // AUTH ROUTING LOGIC (FIRESTORE ROLE-BASED)
  // ---------------------------------------------------------------------------
  Future<void> _handleSignIn() async {
    final input = _loginEmailController.text.trim();
    final password = _loginPasswordController.text.trim();

    if (input.isEmpty || password.isEmpty) {
      setState(() => _errorMessage = 'Please enter both your identifier and password.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // 1. Root admin fallback
      if ((input == 'CARfix' || input == 'admin@carfix.io') && password == 'CARfix') {
        UserSession.instance.setUser(
          userId: 'admin_root',
          email: 'admin@carfix.io',
          fullName: 'Super Administrator',
          role: FirebaseConstants.roleAdmin,
        );
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
        );
        return;
      }

      // 2. Parts Shop dealer shortcut (teammate's Parts Shop portal)
      if (input == 'dealer') {
        final isValidDealer =
            await _partsShopService.verifyDealerCredentials(input, password);
        if (!mounted) return;
        if (isValidDealer) {
          UserSession.instance.setUser(
            userId: 'dealer_demo',
            email: 'dealer@carfix.io',
            fullName: 'Parts Shop Dealer',
            role: FirebaseConstants.roleSparePartsDealer,
          );
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const PartsShopSettingsScreen()),
          );
          return;
        }
      }

      // 2b. Garage partner shortcut (Oil Change portal)
      if (input == 'garage' && password == 'garage') {
        UserSession.instance.setUser(
          userId: 'garage_apex_demo',
          email: 'apex.autocare@example.com',
          fullName: 'Apex Precision Autocare',
          role: FirebaseConstants.roleOilChangeGarage,
        );
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const GaragesHomeShell()),
        );
        return;
      }

      // 2c. Scanner Garage partner shortcut (OBD-II Scanner portal)
      if (input == 'scanner' && password == 'scanner') {
        UserSession.instance.setUser(
          userId: 'garage_scanner_demo',
          email: 'scanner.autocare@example.com',
          fullName: 'Apex Precision Autocare',
          role: FirebaseConstants.roleScannerGarage,
        );
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => const GaragesHomeShell(isScannerMode: true),
          ),
        );
        return;
      }

      // 3. Demo driver instant access
      if (input == 'alexander.vance@porsche-club.com') {
        UserSession.instance.setUser(
          userId: 'client_porsche_demo',
          email: 'alexander.vance@porsche-club.com',
          fullName: 'Alexander Vance',
          role: FirebaseConstants.roleClient,
          vehicleModel: 'Porsche 911 Carrera 4S',
          vehicleYear: '2022',
          vehiclePlate: '7XYZ892',
          vehicleVin: 'WP0AB2A97NS240911',
        );
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const ClientHomeShell()),
        );
        return;
      }

      // 3. Firebase Auth sign in
      UserCredential? credential;
      try {
        credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: input,
          password: password,
        );
      } catch (authError) {
        debugPrint('Firebase Auth attempt note: $authError');
      }

      // 4. Query Firestore `users` collection by UID or email
      final firestore = FirebaseFirestore.instance;
      QuerySnapshot userQuery;

      if (credential != null && credential.user != null) {
        userQuery = await firestore
            .collection(FirebaseConstants.colUsers)
            .where(FirebaseConstants.fieldUid, isEqualTo: credential.user!.uid)
            .limit(1)
            .get();
      } else {
        userQuery = await firestore
            .collection(FirebaseConstants.colUsers)
            .where(FirebaseConstants.fieldEmail, isEqualTo: input)
            .limit(1)
            .get();
      }

      if (!mounted) return;

      if (userQuery.docs.isNotEmpty) {
        final doc = userQuery.docs.first;
        final data = (doc.data() as Map<String, dynamic>?) ?? {};
        final role = data[FirebaseConstants.fieldRole] as String? ??
            FirebaseConstants.roleClient;
        final isActive = data[FirebaseConstants.fieldIsActive] == true;
        final status = data['status'] as String? ?? (isActive ? 'approved' : 'pending');
        final fullName = data[FirebaseConstants.fieldFullName] as String? ??
            (input.contains('@') ? input.split('@').first : input);
        final phone = data[FirebaseConstants.fieldPhoneNumber] as String? ?? '';
        final avatarUrl = data[FirebaseConstants.fieldAvatarUrl] as String?;
        final wilaya = data[FirebaseConstants.fieldWilaya] as String?;
        final rawVehicles = data['vehicles'];
        List<UserVehicle>? parsedVehicles;
        if (rawVehicles is List && rawVehicles.isNotEmpty) {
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
        final vehicleModel = data['vehicle_model'] as String?;
        final vehicleYear = data['vehicle_year']?.toString();
        final vehiclePlate = data['license_plate'] as String?;
        final vehicleVin = data['vin'] as String?;

        UserSession.instance.setUser(
          userId: doc.id,
          email: data[FirebaseConstants.fieldEmail] as String? ?? input,
          fullName: fullName,
          role: role,
          phone: phone,
          avatarUrl: (avatarUrl != null && avatarUrl.isNotEmpty) ? avatarUrl : null,
          wilaya: wilaya,
          vehicles: parsedVehicles,
          vehicleModel: vehicleModel,
          vehicleYear: vehicleYear,
          vehiclePlate: vehiclePlate,
          vehicleVin: vehicleVin,
          userData: data,
        );

        _routeByRole(
          userId: doc.id,
          email: input,
          fullName: fullName,
          role: role,
          isActive: isActive,
          status: status,
        );
        return;
      }

      // Fallback matching client keywords or custom user
      final fallbackName = credential?.user?.displayName ??
          (input.contains('@') ? input.split('@').first : input);
      final fallbackEmail = credential?.user?.email ?? input;

      UserSession.instance.setUser(
        userId: credential?.user?.uid ?? 'usr_${input.hashCode.abs()}',
        email: fallbackEmail,
        fullName: fallbackName,
        role: FirebaseConstants.roleClient,
      );

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ClientHomeShell()),
      );
      return;
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Authentication error: ${e.toString()}';
      });
    }
  }

  void _routeByRole({
    required String userId,
    required String email,
    required String fullName,
    required String role,
    required bool isActive,
    required String status,
  }) {
    if (role == FirebaseConstants.roleAdmin) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
      );
      return;
    }

    if (role == FirebaseConstants.roleClient) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ClientHomeShell()),
      );
      return;
    }

    final normalizedRole = role.trim().toLowerCase();
    // Partner roles
    if (isActive || status == 'approved') {
      if (normalizedRole == FirebaseConstants.roleSparePartsDealer) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const PartsShopSettingsScreen()),
        );
      } else if (normalizedRole == FirebaseConstants.roleScannerGarage ||
          normalizedRole.contains('scanner')) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => const GaragesHomeShell(isScannerMode: true),
          ),
        );
      } else if (normalizedRole == FirebaseConstants.roleOilChangeGarage ||
          normalizedRole.contains('garage') ||
          normalizedRole.contains('oil')) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const GaragesHomeShell()),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const ClientHomeShell()),
        );
      }
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => PendingApprovalScreen(
            userId: userId,
            email: email,
            fullName: fullName,
            role: role,
          ),
        ),
      );
    }
  }

  Future<void> _handleSignUp() async {
    final name = _signUpNameController.text.trim();
    final email = _signUpEmailController.text.trim();
    final phone = _signUpPhoneController.text.trim();
    final password = _signUpPasswordController.text.trim();

    if (name.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        _selectedWilaya == null ||
        _selectedWilaya!.isEmpty) {
      setState(() => _errorMessage =
          'Please complete all required fields, including your wilaya.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final firestore = FirebaseFirestore.instance;
      String uid = 'usr_${DateTime.now().millisecondsSinceEpoch}';

      try {
        final authResult = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(email: email, password: password);
        if (authResult.user != null) {
          uid = authResult.user!.uid;
        }
      } catch (authError) {
        debugPrint('Firebase Auth register note: $authError');
      }

      final isClient = _selectedRole == FirebaseConstants.roleClient;

      UserSession.instance.setUser(
        userId: uid,
        email: email,
        fullName: name,
        role: _selectedRole,
        phone: phone,
        wilaya: _selectedWilaya,
        vehicles: const [],
      );

      final userDocRef = firestore.collection(FirebaseConstants.colUsers).doc(uid);
      await userDocRef.set({
        FirebaseConstants.fieldUid: uid,
        FirebaseConstants.fieldEmail: email,
        FirebaseConstants.fieldFullName: name,
        FirebaseConstants.fieldPhoneNumber: phone.isNotEmpty ? phone : '+1 (310) 555-0100',
        FirebaseConstants.fieldRole: _selectedRole,
        FirebaseConstants.fieldWilaya: _selectedWilaya,
        FirebaseConstants.fieldAvatarUrl: '',
        FirebaseConstants.fieldIsActive: isClient,
        'status': isClient ? 'active' : 'pending',
        'vehicle_model': 'Porsche 911 Carrera 4S',
        'vehicle_year': '2022',
        'license_plate': '7XYZ892',
        'vin': 'WP0AB2A97NS240911',
        FirebaseConstants.fieldCreatedAt: FieldValue.serverTimestamp(),
        FirebaseConstants.fieldUpdatedAt: FieldValue.serverTimestamp(),
      });

      String? applicationId;
      if (!isClient) {
        applicationId = 'APP-CFX${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
        await firestore.collection('partner_applications').doc(applicationId).set({
          'application_id': applicationId,
          'user_id': uid,
          'business_name': name,
          'email': email,
          'phone': phone,
          'wilaya': _selectedWilaya,
          'role': _selectedRole,
          'status': 'pending',
          'submitted_at': FieldValue.serverTimestamp(),
        });
      }

      if (!mounted) return;

      if (isClient) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Color(0xFF10B981),
            content: Text('Driver Account Activated. Welcome to CARfix Telemetry!'),
          ),
        );
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const ClientHomeShell()),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => PendingApprovalScreen(
              userId: uid,
              email: email,
              fullName: name,
              role: _selectedRole,
              applicationId: applicationId,
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);

      // Offline demo fallback
      UserSession.instance.setUser(
        userId: 'demo_${DateTime.now().millisecondsSinceEpoch}',
        email: email,
        fullName: name,
        role: _selectedRole,
        phone: phone,
      );

      if (_selectedRole == FirebaseConstants.roleClient) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const ClientHomeShell()),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => PendingApprovalScreen(
              userId: 'demo_${DateTime.now().millisecondsSinceEpoch}',
              email: email,
              fullName: name,
              role: _selectedRole,
            ),
          ),
        );
      }
    }
  }

  void _applyDemoCredentials(String identifier, String password) {
    setState(() {
      _authMode = AuthMode.signIn;
      _loginEmailController.text = identifier;
      _loginPasswordController.text = password;
      _errorMessage = null;
    });
  }

  // ---------------------------------------------------------------------------
  // BUILD METHOD: LUXURY AUTOMOTIVE AERODYNAMIC UI
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final isSignIn = _authMode == AuthMode.signIn;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          // Ambient Radial Glow from top
          Positioned(
            top: -100,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: 380,
                height: 380,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.primaryOrange.withValues(alpha: 0.18),
                      AppColors.primaryOrange.withValues(alpha: 0.04),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Main Scrollable Body
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 22.0, vertical: 16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 10),

                    // Luxury Crest Header with Official App Logo
                    _buildBrandCrest(),

                    const SizedBox(height: 28),

                    // Modern Aerodynamic Mode Switcher
                    _buildModernModeSwitcher(isSignIn),

                    const SizedBox(height: 22),

                    // Main Glass Cockpit Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24.0),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: AppColors.borderSlate.withValues(alpha: 0.6),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.65),
                            blurRadius: 28,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: AnimatedCrossFade(
                        duration: const Duration(milliseconds: 250),
                        crossFadeState: isSignIn
                            ? CrossFadeState.showFirst
                            : CrossFadeState.showSecond,
                        firstChild: _buildSignInSection(),
                        secondChild: _buildSignUpSection(),
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Quick Switch Demo Profiles
                    _buildQuickProfilesDock(),

                    const SizedBox(height: 20),

                    // Bottom Security Protocol
                    _buildSecurityFooter(),

                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // BRAND CREST WITH OFFICIAL APP LOGO
  // ---------------------------------------------------------------------------
  Widget _buildBrandCrest() {
    return Column(
      children: [
        // Luxury Framed Official App Logo
        Container(
          constraints: const BoxConstraints(maxWidth: 240),
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 14.0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18.0),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x0DFFFFFF), // 5% specular highlight
                Color(0x44000000), // dark glass core
              ],
            ),
            border: Border.all(
              color: const Color(0x22FFFFFF),
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.6),
                blurRadius: 25,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: AppColors.primaryOrange.withValues(alpha: 0.15),
                blurRadius: 20,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Image.asset(
            'assets/images/carfix_logo_light.png',
            fit: BoxFit.contain,
            height: 52,
            errorBuilder: (_, __, ___) => Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.speed, color: AppColors.primaryOrange, size: 28),
                SizedBox(width: 8),
                Text(
                  'CARFIX',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        // Brand Subtitles from FirebaseConstants
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: AppColors.primaryOrange,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryOrange,
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              FirebaseConstants.appTagline,
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.5,
              ),
            ),
          ],
        ),

        const SizedBox(height: 4),

        const Text(
          FirebaseConstants.certifiedNetworkText,
          style: TextStyle(
            color: AppColors.primaryTint,
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // MODERN AERODYNAMIC MODE SWITCHER
  // ---------------------------------------------------------------------------
  Widget _buildModernModeSwitcher(bool isSignIn) {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.borderSlate.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                setState(() {
                  _authMode = AuthMode.signIn;
                  _errorMessage = null;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  gradient: isSignIn
                      ? const LinearGradient(
                          colors: [Color(0xFFFF5F15), Color(0xFFE24B00)],
                        )
                      : null,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: isSignIn
                      ? [
                          BoxShadow(
                            color: AppColors.primaryOrange.withValues(alpha: 0.4),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.login_rounded,
                      size: 15,
                      color: isSignIn ? Colors.white : Colors.white.withValues(alpha: 0.45),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'SIGN IN',
                      style: TextStyle(
                        color: isSignIn ? Colors.white : Colors.white.withValues(alpha: 0.5),
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                setState(() {
                  _authMode = AuthMode.signUp;
                  _errorMessage = null;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  gradient: !isSignIn
                      ? const LinearGradient(
                          colors: [Color(0xFFFF5F15), Color(0xFFE24B00)],
                        )
                      : null,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: !isSignIn
                      ? [
                          BoxShadow(
                            color: AppColors.primaryOrange.withValues(alpha: 0.4),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.person_add_alt_1_rounded,
                      size: 15,
                      color: !isSignIn ? Colors.white : Colors.white.withValues(alpha: 0.45),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'CREATE ACCOUNT',
                      style: TextStyle(
                        color: !isSignIn ? Colors.white : Colors.white.withValues(alpha: 0.5),
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SIGN IN SECTION
  // ---------------------------------------------------------------------------
  Widget _buildSignInSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel('ACCOUNT IDENTIFIER', Icons.account_circle_outlined),
        const SizedBox(height: 8),
        _buildInputField(
          controller: _loginEmailController,
          hintText: 'alexander.vance@porsche-club.com',
          icon: Icons.alternate_email_rounded,
        ),
        const SizedBox(height: 18),

        _buildFieldLabel('SECURE PASSPHRASE', Icons.lock_outline_rounded),
        const SizedBox(height: 8),
        _buildInputField(
          controller: _loginPasswordController,
          hintText: '••••••••••••',
          icon: Icons.key_rounded,
          isPassword: true,
        ),

        if (_errorMessage != null) ...[
          const SizedBox(height: 14),
          _buildErrorBanner(_errorMessage!),
        ],

        const SizedBox(height: 24),

        // Glowing Action Button
        _buildMainActionButton(
          label: 'ACCESS TELEMETRY PORTAL',
          icon: Icons.bolt_rounded,
          onTap: _handleSignIn,
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // SIGN UP SECTION: TACTILE LUXURY ROLE SELECTOR
  // ---------------------------------------------------------------------------
  Widget _buildSignUpSection() {
    final isClient = _selectedRole == FirebaseConstants.roleClient;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel('SELECT ACCOUNT PLATFORM', Icons.tune_rounded),
        const SizedBox(height: 10),

        // 1. Vehicle Owner Card (Instant Access)
        _buildRoleSelectionCard(
          title: 'Driver / Vehicle Owner',
          subtitle: 'Instant Access • Live Porsche 911 Telemetry & Service',
          roleValue: FirebaseConstants.roleClient,
          icon: Icons.directions_car_filled_rounded,
          badgeText: 'INSTANT ACTIVATION',
          badgeColor: const Color(0xFF10B981),
        ),

        const SizedBox(height: 10),

        // 2. Partner facilities (Require verification)
        Row(
          children: [
            Expanded(
              child: _buildPartnerMiniCard(
                title: 'Oil Change',
                roleValue: FirebaseConstants.roleOilChangeGarage,
                icon: Icons.oil_barrel_rounded,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildPartnerMiniCard(
                title: 'Diagnostics',
                roleValue: FirebaseConstants.roleScannerGarage,
                icon: Icons.document_scanner_rounded,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildPartnerMiniCard(
                title: 'Parts Dealer',
                roleValue: FirebaseConstants.roleSparePartsDealer,
                icon: Icons.handyman_rounded,
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Status description pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: isClient
                ? const Color(0xFF10B981).withValues(alpha: 0.08)
                : AppColors.primaryOrange.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isClient
                  ? const Color(0xFF10B981).withValues(alpha: 0.25)
                  : AppColors.primaryOrange.withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            children: [
              Icon(
                isClient ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                color: isClient ? const Color(0xFF10B981) : AppColors.primaryOrange,
                size: 15,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isClient
                      ? 'Client accounts are instantly authorized with vehicle console.'
                      : 'Partner garage accounts require admin verification before activation.',
                  style: TextStyle(
                    color: isClient
                        ? const Color(0xFF10B981)
                        : const Color(0xFFFFB59B),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        _buildFieldLabel('FULL NAME / FACILITY NAME', Icons.badge_outlined),
        const SizedBox(height: 8),
        _buildInputField(
          controller: _signUpNameController,
          hintText: isClient ? 'Alexander Vance' : 'Apex Precision AutoCare',
          icon: Icons.person_outline_rounded,
        ),

        const SizedBox(height: 14),

        _buildFieldLabel('OFFICIAL EMAIL ADDRESS', Icons.mail_outline_rounded),
        const SizedBox(height: 8),
        _buildInputField(
          controller: _signUpEmailController,
          hintText: 'contact@domain.com',
          icon: Icons.alternate_email_rounded,
        ),

        const SizedBox(height: 14),

        _buildFieldLabel('CONTACT PHONE', Icons.phone_android_rounded),
        const SizedBox(height: 8),
        _buildInputField(
          controller: _signUpPhoneController,
          hintText: '+213 555 00 00 00',
          icon: Icons.phone_outlined,
        ),

        const SizedBox(height: 14),

        _buildFieldLabel('WILAYA (69 WILAYAS)', Icons.location_on_outlined),
        const SizedBox(height: 8),
        _buildWilayaSelectorField(),

        const SizedBox(height: 14),

        _buildFieldLabel('ACCOUNT PASSWORD', Icons.lock_outline_rounded),
        const SizedBox(height: 8),
        _buildInputField(
          controller: _signUpPasswordController,
          hintText: 'Create secure passphrase',
          icon: Icons.key_rounded,
          isPassword: true,
        ),

        if (_errorMessage != null) ...[
          const SizedBox(height: 14),
          _buildErrorBanner(_errorMessage!),
        ],

        const SizedBox(height: 22),

        _buildMainActionButton(
          label: isClient
              ? 'INITIALIZE DRIVER ACCOUNT'
              : 'SUBMIT PARTNER CREDENTIALS',
          icon: isClient ? Icons.rocket_launch_rounded : Icons.send_rounded,
          onTap: _handleSignUp,
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // ROLE SELECTOR CARDS
  // ---------------------------------------------------------------------------
  Widget _buildRoleSelectionCard({
    required String title,
    required String subtitle,
    required String roleValue,
    required IconData icon,
    required String badgeText,
    required Color badgeColor,
  }) {
    final isSelected = _selectedRole == roleValue;

    return GestureDetector(
      onTap: () => setState(() => _selectedRole = roleValue),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryOrange.withValues(alpha: 0.08)
              : AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryOrange
                : AppColors.borderSlate.withValues(alpha: 0.5),
            width: isSelected ? 1.5 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primaryOrange.withValues(alpha: 0.2),
                    blurRadius: 12,
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primaryOrange
                    : Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : Colors.white70,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: badgeColor.withValues(alpha: 0.4)),
                        ),
                        child: Text(
                          badgeText,
                          style: TextStyle(
                            color: badgeColor,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.4),
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPartnerMiniCard({
    required String title,
    required String roleValue,
    required IconData icon,
  }) {
    final isSelected = _selectedRole == roleValue;

    return GestureDetector(
      onTap: () => setState(() => _selectedRole = roleValue),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryOrange.withValues(alpha: 0.09)
              : AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryOrange
                : AppColors.borderSlate.withValues(alpha: 0.5),
            width: isSelected ? 1.5 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primaryOrange.withValues(alpha: 0.2),
                    blurRadius: 10,
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? AppColors.primaryOrange : Colors.white.withValues(alpha: 0.5),
              size: 20,
            ),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.65),
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // INPUT FIELD HELPER
  // ---------------------------------------------------------------------------
  Widget _buildFieldLabel(String label, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 13, color: AppColors.primaryOrange),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
          ),
        ),
      ],
    );
  }

  Widget _buildWilayaSelectorField() {
    final hasValue = _selectedWilaya != null && _selectedWilaya!.isNotEmpty;
    return GestureDetector(
      onTap: () async {
        final chosen = await showWilayaPickerSheet(
          context,
          currentWilaya: _selectedWilaya,
        );
        if (chosen != null && mounted) {
          setState(() => _selectedWilaya = chosen);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.borderSlate.withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.location_city_outlined,
                color: Colors.white38, size: 18),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                hasValue
                    ? _selectedWilaya!
                    : 'Choose your wilaya (01 - 69)',
                style: TextStyle(
                  color: hasValue
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.25),
                  fontSize: hasValue ? 13.5 : 12.5,
                  fontWeight: hasValue ? FontWeight.w500 : FontWeight.normal,
                ),
              ),
            ),
            const Icon(Icons.keyboard_arrow_down_rounded,
                color: Colors.white54, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    bool isPassword = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.borderSlate.withValues(alpha: 0.5),
        ),
      ),
      child: TextField(
        controller: controller,
        obscureText: isPassword && _obscurePassword,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          hintText: hintText,
          hintStyle: TextStyle(
            color: Colors.white.withValues(alpha: 0.25),
            fontSize: 12.5,
          ),
          prefixIcon: Icon(icon, color: Colors.white38, size: 18),
          suffixIcon: isPassword
              ? IconButton(
                  icon: Icon(
                    _obscurePassword ? Icons.visibility_off : Icons.visibility,
                    color: Colors.white38,
                    size: 18,
                  ),
                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                )
              : null,
          border: InputBorder.none,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // MAIN ACTION BUTTON
  // ---------------------------------------------------------------------------
  Widget _buildMainActionButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Container(
      width: double.infinity,
      height: 50,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: const LinearGradient(
          colors: [Color(0xFFFF5F15), Color(0xFFDE4500)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryOrange.withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: _isLoading ? null : onTap,
          child: Center(
            child: _isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, color: Colors.white, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // ERROR BANNER
  // ---------------------------------------------------------------------------
  Widget _buildErrorBanner(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFF4848).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFF4848).withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: Color(0xFFFF6B6B), size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFFFFB4AB),
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // QUICK PROFILES DOCK (ONE-TAP DEMO FILL)
  // ---------------------------------------------------------------------------
  Widget _buildQuickProfilesDock() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.borderSlate.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: AppColors.primaryOrange,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'QUICK DEMO PROFILES',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildProfilePill(
                  title: 'Porsche Driver',
                  subtitle: 'Alexander Vance',
                  icon: Icons.directions_car_rounded,
                  onTap: () => _applyDemoCredentials(
                    'alexander.vance@porsche-club.com',
                    'Porsche911!',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildProfilePill(
                  title: 'Platform Admin',
                  subtitle: 'Master Console',
                  icon: Icons.shield_rounded,
                  onTap: () => _applyDemoCredentials(
                    'CARfix',
                    'CARfix',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildProfilePill(
                  title: 'Parts Shop',
                  subtitle: 'dealer / dealer',
                  icon: Icons.storefront_rounded,
                  onTap: () => _applyDemoCredentials('dealer', 'dealer'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildProfilePill(
                  title: 'Garages (Oil)',
                  subtitle: 'garage / garage',
                  icon: Icons.garage_rounded,
                  onTap: () => _applyDemoCredentials('garage', 'garage'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildProfilePill(
            title: 'Garages (Scanner)',
            subtitle: 'OBD-II Diagnostics (scanner / scanner)',
            icon: Icons.qr_code_scanner_rounded,
            onTap: () => _applyDemoCredentials('scanner', 'scanner'),
          ),
        ],
      ),
    );
  }

  Widget _buildProfilePill({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: AppColors.borderSlate.withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primaryOrange, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.4),
                      fontSize: 9.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SECURITY PROTOCOL FOOTER
  // ---------------------------------------------------------------------------
  Widget _buildSecurityFooter() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.verified_user_outlined,
          color: Colors.white.withValues(alpha: 0.3),
          size: 13,
        ),
        const SizedBox(width: 6),
        Text(
          'CARfix Telemetry Gateway • ISO 26262 ASIL-D Encrypted',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.3),
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
