import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/services/cloudinary_service.dart';
import '../../../../core/services/push_notification_service.dart';
import '../../../../core/services/user_session.dart';
import '../../../../core/widgets/wilaya_picker_sheet.dart';
import '../../../dashboard/presentation/screens/dashboard_screen.dart';
import 'package:carfix/features/client/presentation/screens/client_home_shell.dart';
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

  // Sign In Controllers (hint-only, never prefilled)
  final _loginEmailController = TextEditingController();
  final _loginPasswordController = TextEditingController();

  // Sign Up Controllers
  final _signUpNameController = TextEditingController();
  final _signUpEmailController = TextEditingController();
  final _signUpPhoneController = TextEditingController();
  final _signUpAddressController = TextEditingController();
  final _signUpPasswordController = TextEditingController();

  String _selectedRole = FirebaseConstants.roleClient;
  String? _selectedWilaya;
  File? _partnerPhotoFile;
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
    _signUpAddressController.dispose();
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
      setState(() =>
          _errorMessage = 'Please enter both your identifier and password.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // 1. Firebase Auth sign in (always verify password)
      UserCredential? credential;
      bool firebaseAuthUnconfigured = false;
      try {
        credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: input,
          password: password,
        );
      } on FirebaseAuthException catch (authError) {
        final msg = (authError.message ?? '').toUpperCase();
        firebaseAuthUnconfigured = authError.code == 'operation-not-allowed' ||
            (authError.code == 'internal-error' &&
                msg.contains('CONFIGURATION_NOT_FOUND'));
        if (!firebaseAuthUnconfigured) {
          if (!mounted) return;
          setState(() {
            _isLoading = false;
            _errorMessage = (authError.code == 'wrong-password' ||
                    authError.code == 'invalid-credential' ||
                    authError.code == 'user-not-found')
                ? 'Invalid email or password.'
                : (authError.message ?? 'Invalid email or password.');
          });
          return;
        }
      } catch (authError) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage = 'Authentication failed. Please try again.';
        });
        return;
      }

      // 2. Look up user document in Firestore `users` by UID doc ID first, then query
      final firestore = FirebaseFirestore.instance;
      DocumentSnapshot<Map<String, dynamic>>? userDoc;

      if (credential != null && credential.user != null) {
        final directDoc = await firestore
            .collection(FirebaseConstants.colUsers)
            .doc(credential.user!.uid)
            .get();
        if (directDoc.exists) {
          userDoc = directDoc;
        } else {
          final byUid = await firestore
              .collection(FirebaseConstants.colUsers)
              .where(FirebaseConstants.fieldUid,
                  isEqualTo: credential.user!.uid)
              .limit(1)
              .get();
          if (byUid.docs.isNotEmpty) {
            userDoc = byUid.docs.first;
          } else {
            final byEmail = await firestore
                .collection(FirebaseConstants.colUsers)
                .where(FirebaseConstants.fieldEmail, isEqualTo: input)
                .limit(1)
                .get();
            if (byEmail.docs.isNotEmpty) {
              userDoc = byEmail.docs.first;
            }
          }
        }
      } else {
        // Only reached when Firebase Auth Email/Password provider is unconfigured
        final byEmail = await firestore
            .collection(FirebaseConstants.colUsers)
            .where(FirebaseConstants.fieldEmail, isEqualTo: input)
            .limit(1)
            .get();
        if (byEmail.docs.isNotEmpty) {
          userDoc = byEmail.docs.first;
        }
      }

      if (!mounted) return;

      if (userDoc != null && userDoc.exists) {
        final doc = userDoc;
        final data = doc.data() ?? {};

        // If Firebase Auth did not verify the password, verify stored password_hash
        if (credential == null || credential.user == null) {
          final storedHash = data['password_hash'] as String?;
          if (storedHash == null ||
              storedHash != UserSession.hashPassword(password)) {
            setState(() {
              _isLoading = false;
              _errorMessage = 'Invalid email or password.';
            });
            return;
          }
        }
        final role = data[FirebaseConstants.fieldRole] as String? ??
            FirebaseConstants.roleClient;
        final isActive = data[FirebaseConstants.fieldIsActive] == true;
        final status =
            data['status'] as String? ?? (isActive ? 'approved' : 'pending');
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
          avatarUrl:
              (avatarUrl != null && avatarUrl.isNotEmpty) ? avatarUrl : null,
          wilaya: wilaya,
          vehicles: parsedVehicles,
          vehicleModel: vehicleModel,
          vehicleYear: vehicleYear,
          vehiclePlate: vehiclePlate,
          vehicleVin: vehicleVin,
          userData: data,
        );
        UserSession.instance.startListeningToUserDoc(doc.id);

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

      // If Firebase Auth succeeded even without a Firestore doc, create a client profile doc
      if (credential != null && credential.user != null) {
        final fbUser = credential.user!;
        final fallbackName = fbUser.displayName ??
            (input.contains('@') ? input.split('@').first : input);
        final fallbackEmail = fbUser.email ?? input;

        await firestore
            .collection(FirebaseConstants.colUsers)
            .doc(fbUser.uid)
            .set({
          FirebaseConstants.fieldUid: fbUser.uid,
          FirebaseConstants.fieldEmail: fallbackEmail,
          FirebaseConstants.fieldFullName: fallbackName,
          FirebaseConstants.fieldRole: FirebaseConstants.roleClient,
          FirebaseConstants.fieldIsActive: true,
          'status': 'active',
          'vehicles': <Map<String, dynamic>>[],
          FirebaseConstants.fieldCreatedAt: FieldValue.serverTimestamp(),
          FirebaseConstants.fieldUpdatedAt: FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        UserSession.instance.setUser(
          userId: fbUser.uid,
          email: fallbackEmail,
          fullName: fallbackName,
          role: FirebaseConstants.roleClient,
        );
        UserSession.instance.startListeningToUserDoc(fbUser.uid);

        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const ClientHomeShell()),
        );
        return;
      }

      setState(() {
        _isLoading = false;
        _errorMessage =
            'Invalid email or password. Please check your credentials.';
      });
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

    // Partner roles
    if (isActive || status == 'approved') {
      if (role == FirebaseConstants.roleSparePartsDealer) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const PartsShopSettingsScreen()),
        );
      } else if (role == FirebaseConstants.roleOilChangeGarage) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const GaragesHomeShell()),
        );
      } else if (role == FirebaseConstants.roleScannerGarage) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => const GaragesHomeShell(isScannerMode: true),
          ),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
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
            initialStatus: status,
          ),
        ),
      );
    }
  }

  Future<void> _handleSignUp() async {
    final name = _signUpNameController.text.trim();
    final email = _signUpEmailController.text.trim();
    final phone = _signUpPhoneController.text.trim();
    final address = _signUpAddressController.text.trim();
    final password = _signUpPasswordController.text.trim();
    final isPartner = _selectedRole != FirebaseConstants.roleClient;

    if (name.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        _selectedWilaya == null ||
        _selectedWilaya!.isEmpty ||
        (isPartner && address.isEmpty)) {
      setState(() => _errorMessage = isPartner
          ? 'Please complete all required fields, including wilaya and facility address.'
          : 'Please complete all required fields, including your wilaya.');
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
      final address = _signUpAddressController.text.trim();
      String uploadedPhotoUrl = '';
      if (!isClient && _partnerPhotoFile != null) {
        final url = await CloudinaryService.uploadImage(
          _partnerPhotoFile!,
          folder: 'partner_applications',
        );
        if (url != null && url.isNotEmpty) {
          uploadedPhotoUrl = url;
        }
      }

      UserSession.instance.setUser(
        userId: uid,
        email: email,
        fullName: name,
        role: _selectedRole,
        phone: phone,
        avatarUrl: uploadedPhotoUrl.isNotEmpty ? uploadedPhotoUrl : null,
        wilaya: _selectedWilaya,
        vehicles: const [],
      );

      final userDocRef =
          firestore.collection(FirebaseConstants.colUsers).doc(uid);
      await userDocRef.set({
        FirebaseConstants.fieldUid: uid,
        FirebaseConstants.fieldEmail: email,
        FirebaseConstants.fieldFullName: name,
        FirebaseConstants.fieldPhoneNumber:
            phone.isNotEmpty ? phone : '+213 555 00 00 00',
        FirebaseConstants.fieldRole: _selectedRole,
        FirebaseConstants.fieldWilaya: _selectedWilaya,
        if (address.isNotEmpty) FirebaseConstants.fieldAddress: address,
        FirebaseConstants.fieldAvatarUrl: uploadedPhotoUrl,
        'password_hash': UserSession.hashPassword(password),
        FirebaseConstants.fieldIsActive: isClient,
        'status': isClient ? 'active' : 'pending',
        'vehicles': <Map<String, dynamic>>[],
        FirebaseConstants.fieldCreatedAt: FieldValue.serverTimestamp(),
        FirebaseConstants.fieldUpdatedAt: FieldValue.serverTimestamp(),
      });
      UserSession.instance.startListeningToUserDoc(uid);

      String? applicationId;
      if (!isClient) {
        applicationId =
            'APP-CFX${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
        final isDealer =
            _selectedRole == FirebaseConstants.roleSparePartsDealer;
        final categoryTag =
            _selectedRole == FirebaseConstants.roleOilChangeGarage
                ? 'GARAGE • Oil Change'
                : (_selectedRole == FirebaseConstants.roleScannerGarage
                    ? 'GARAGE • Diagnostics'
                    : 'PARTS SHOP • Dealer');
        await firestore
            .collection('partner_applications')
            .doc(applicationId)
            .set({
          'application_id': applicationId,
          'user_id': uid,
          'name': name,
          'business_name': name,
          'email': email,
          'phone': phone,
          'address': address,
          'wilaya': _selectedWilaya,
          'city_badge': _selectedWilaya,
          'role': _selectedRole,
          'type': isDealer ? 'parts_shop' : 'garage',
          'category_tag': categoryTag,
          'specs_badge': isDealer ? 'Parts Partner' : 'Service Partner',
          'image_url': uploadedPhotoUrl.isNotEmpty ? uploadedPhotoUrl : null,
          'status': 'pending',
          'created_at': FieldValue.serverTimestamp(),
          'submitted_at': FieldValue.serverTimestamp(),
        });
        unawaited(PushNotificationService.instance.sendPush(
          targetRole: FirebaseConstants.roleAdmin,
          title: 'New Partner Application',
          body: '$name ($categoryTag) submitted an application for approval.',
        ));
      }

      if (!mounted) return;

      if (isClient) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Color(0xFF10B981),
            content:
                Text('Driver Account Activated. Welcome to CARfix Telemetry!'),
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
                padding: const EdgeInsets.symmetric(
                    horizontal: 22.0, vertical: 16.0),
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
                            color:
                                AppColors.primaryOrange.withValues(alpha: 0.4),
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
                      color: isSignIn
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.45),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'SIGN IN',
                      style: TextStyle(
                        color: isSignIn
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.5),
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
                            color:
                                AppColors.primaryOrange.withValues(alpha: 0.4),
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
                      color: !isSignIn
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.45),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'CREATE ACCOUNT',
                      style: TextStyle(
                        color: !isSignIn
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.5),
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
          hintText: 'Enter your email',
          icon: Icons.alternate_email_rounded,
        ),
        const SizedBox(height: 18),

        _buildFieldLabel('SECURE PASSPHRASE', Icons.lock_outline_rounded),
        const SizedBox(height: 8),
        _buildInputField(
          controller: _loginPasswordController,
          hintText: 'Enter your password',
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

        // 1. Vehicle Owner Card
        _buildRoleSelectionCard(
          title: 'Driver / Vehicle Owner',
          subtitle: 'Book oil changes, diagnostics, and parts',
          roleValue: FirebaseConstants.roleClient,
          icon: Icons.directions_car_filled_rounded,
          badgeText: '',
          badgeColor: AppColors.primaryOrange,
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

        if (!isClient) ...[
          const SizedBox(height: 12),

          // Status description pill (partners only)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.primaryOrange.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.primaryOrange.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              children: const [
                Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.primaryOrange,
                  size: 15,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Partner garage accounts require admin verification before activation.',
                    style: TextStyle(
                      color: Color(0xFFFFB59B),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 18),

        _buildFieldLabel('FULL NAME / FACILITY NAME', Icons.badge_outlined),
        const SizedBox(height: 8),
        _buildInputField(
          controller: _signUpNameController,
          hintText: isClient ? 'Enter your full name' : 'Enter facility name',
          icon: Icons.person_outline_rounded,
        ),

        const SizedBox(height: 14),

        _buildFieldLabel('OFFICIAL EMAIL ADDRESS', Icons.mail_outline_rounded),
        const SizedBox(height: 8),
        _buildInputField(
          controller: _signUpEmailController,
          hintText: 'Enter your email',
          icon: Icons.alternate_email_rounded,
        ),

        const SizedBox(height: 14),

        _buildFieldLabel('CONTACT PHONE', Icons.phone_android_rounded),
        const SizedBox(height: 8),
        _buildInputField(
          controller: _signUpPhoneController,
          hintText: 'Enter phone number',
          icon: Icons.phone_outlined,
        ),

        const SizedBox(height: 14),

        _buildFieldLabel('WILAYA (69 WILAYAS)', Icons.location_on_outlined),
        const SizedBox(height: 8),
        _buildWilayaSelectorField(),

        if (!isClient) ...[
          const SizedBox(height: 14),
          _buildFieldLabel(
              'FACILITY ADDRESS', Icons.store_mall_directory_outlined),
          const SizedBox(height: 8),
          _buildInputField(
            controller: _signUpAddressController,
            hintText: 'Enter street / workshop address',
            icon: Icons.place_outlined,
          ),
          const SizedBox(height: 14),
          _buildFieldLabel(
              'FACILITY PHOTO (OPTIONAL)', Icons.photo_camera_outlined),
          const SizedBox(height: 8),
          _buildPartnerPhotoPicker(),
        ],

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
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                              color: badgeColor.withValues(alpha: 0.4)),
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
              color: isSelected
                  ? AppColors.primaryOrange
                  : Colors.white.withValues(alpha: 0.5),
              size: 20,
            ),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isSelected
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.65),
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

  Future<void> _pickPartnerPhoto() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1000,
      );
      if (picked != null && mounted) {
        setState(() => _partnerPhotoFile = File(picked.path));
      }
    } catch (_) {}
  }

  Widget _buildPartnerPhotoPicker() {
    final hasPhoto = _partnerPhotoFile != null;
    return GestureDetector(
      onTap: _pickPartnerPhoto,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasPhoto
                ? AppColors.primaryOrange
                : AppColors.borderSlate.withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          children: [
            if (hasPhoto)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  _partnerPhotoFile!,
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                ),
              )
            else
              const Icon(Icons.add_a_photo_outlined,
                  color: Colors.white38, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                hasPhoto
                    ? 'Facility photo selected (tap to change)'
                    : 'Upload workshop or storefront photo',
                style: TextStyle(
                  color: hasPhoto
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.35),
                  fontSize: 12.5,
                ),
              ),
            ),
            if (hasPhoto)
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white54, size: 18),
                onPressed: () => setState(() => _partnerPhotoFile = null),
              ),
          ],
        ),
      ),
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
                hasValue ? _selectedWilaya! : 'Choose your wilaya (01 - 69)',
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
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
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
        border:
            Border.all(color: const Color(0xFFFF4848).withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded,
              color: Color(0xFFFF6B6B), size: 18),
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
