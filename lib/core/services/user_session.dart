import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/firebase_constants.dart';
import 'push_notification_service.dart';

class UserVehicle {
  final String id;
  final String make;
  final String model;
  final String year;
  final String generation;
  final String plate;
  final String vin;
  final String? imageUrl;

  const UserVehicle({
    required this.id,
    required this.make,
    required this.model,
    required this.year,
    this.generation = 'OEM',
    required this.plate,
    this.vin = '',
    this.imageUrl,
  });

  UserVehicle copyWith({
    String? id,
    String? make,
    String? model,
    String? year,
    String? generation,
    String? plate,
    String? vin,
    String? imageUrl,
  }) {
    return UserVehicle(
      id: id ?? this.id,
      make: make ?? this.make,
      model: model ?? this.model,
      year: year ?? this.year,
      generation: generation ?? this.generation,
      plate: plate ?? this.plate,
      vin: vin ?? this.vin,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  String get displayName =>
      make.isNotEmpty && !model.toLowerCase().startsWith(make.toLowerCase())
          ? '$make $model'
          : model;

  Map<String, dynamic> toMap() => {
        'id': id,
        'make': make,
        'model': model,
        'year': year,
        'generation': generation,
        'plate': plate,
        'vin': vin,
        if (imageUrl != null && imageUrl!.isNotEmpty) 'image_url': imageUrl,
      };

  factory UserVehicle.fromMap(Map<String, dynamic> map, {int index = 0}) {
    return UserVehicle(
      id: map['id'] as String? ?? 'veh_$index',
      make: map['make'] as String? ?? '',
      model: map['model'] as String? ?? 'Vehicle',
      year: map['year']?.toString() ?? '2023',
      generation: map['generation'] as String? ?? 'OEM',
      plate: map['plate'] as String? ?? '',
      vin: map['vin'] as String? ?? '',
      imageUrl: map['image_url'] as String?,
    );
  }
}

/// Centralized session manager holding the currently active authenticated user profile,
/// kept in real-time sync with Firestore `users/{uid}`.
class UserSession extends ChangeNotifier {
  static final UserSession instance = UserSession._internal();
  UserSession._internal();

  String? userId;
  String? email;
  String? fullName;
  String? role;
  String? phone;
  String? avatarUrl;
  String? wilaya;
  List<UserVehicle> vehicles = [];
  int selectedVehicleIndex = 0;
  Map<String, dynamic>? userData;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userDocSub;

  static const _prefUserId = 'carfix_session_user_id';
  static const _prefEmail = 'carfix_session_email';
  static const _prefFullName = 'carfix_session_full_name';
  static const _prefRole = 'carfix_session_role';
  static const _prefPhone = 'carfix_session_phone';
  static const _prefWilaya = 'carfix_session_wilaya';
  static const _prefAvatarUrl = 'carfix_session_avatar_url';

  /// Deterministic password hash for verifying credentials when Firebase Auth
  /// Email/Password provider is unavailable.
  static String hashPassword(String password) {
    var h1 = 0x811c9dc5;
    var h2 = 5381;
    for (final code in password.codeUnits) {
      h1 ^= code;
      h1 = (h1 * 0x01000193) & 0xFFFFFFFF;
      h2 = ((h2 << 5) + h2 + code) & 0xFFFFFFFF;
    }
    return '${h1.toRadixString(16).padLeft(8, '0')}${h2.toRadixString(16).padLeft(8, '0')}';
  }

  bool get isLoggedIn => userId != null || email != null;
  bool get hasVehicles => vehicles.isNotEmpty;

  UserVehicle? get activeVehicle {
    if (vehicles.isEmpty) return null;
    final idx = selectedVehicleIndex.clamp(0, vehicles.length - 1);
    return vehicles[idx];
  }

  String get vehicleModel => activeVehicle?.displayName ?? 'No Vehicle Added';
  String get vehicleYear => activeVehicle?.year ?? '';
  String get vehiclePlate => activeVehicle?.plate ?? '';
  String get vehicleVin => activeVehicle?.vin ?? '';
  String get vehicleGeneration => activeVehicle?.generation ?? '';

  String get displayName {
    if (fullName != null && fullName!.trim().isNotEmpty) {
      return fullName!.trim();
    }
    if (email != null && email!.isNotEmpty) {
      return email!.split('@').first;
    }
    return 'Driver';
  }

  String get initials {
    final name = displayName.trim();
    if (name.isEmpty) return 'U';
    final parts = name.split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  String get roleLabel {
    switch (role) {
      case FirebaseConstants.roleAdmin:
        return 'System Administrator';
      case FirebaseConstants.roleOilChangeGarage:
        return 'Certified Oil Change Facility';
      case FirebaseConstants.roleScannerGarage:
        return 'OEM Diagnostic Specialist';
      case FirebaseConstants.roleSparePartsDealer:
        return 'OEM Spare Parts Provider';
      case FirebaseConstants.roleClient:
      default:
        return 'Verified Driver';
    }
  }

  bool get isDriver => role == null || role == FirebaseConstants.roleClient;
  bool get isAdmin => role == FirebaseConstants.roleAdmin;

  void setUser({
    required String userId,
    required String email,
    required String fullName,
    required String role,
    String? phone,
    String? avatarUrl,
    String? wilaya,
    List<UserVehicle>? vehicles,
    String? vehicleModel,
    String? vehicleYear,
    String? vehiclePlate,
    String? vehicleVin,
    Map<String, dynamic>? userData,
  }) {
    this.userId = userId;
    this.email = email;
    this.fullName = fullName;
    this.role = role;
    this.phone = phone ?? this.phone;
    this.avatarUrl = avatarUrl ?? this.avatarUrl;
    if (wilaya != null && wilaya.trim().isNotEmpty) {
      this.wilaya = wilaya.trim();
    }
    this.userData = userData;
    selectedVehicleIndex = 0;

    if (vehicles != null) {
      this.vehicles = List.from(vehicles);
    } else if (vehicleModel != null && vehicleModel.trim().isNotEmpty) {
      this.vehicles = [
        UserVehicle(
          id: 'veh_1',
          make: '',
          model: vehicleModel.trim(),
          year: vehicleYear ?? '2023',
          generation: '992',
          plate: vehiclePlate ?? '',
          vin: vehicleVin ?? '',
        ),
      ];
    } else {
      this.vehicles = [];
    }

    notifyListeners();
    unawaited(_persistSession());
    unawaited(PushNotificationService.instance.registerForCurrentUser());
  }

  Future<void> _persistSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (userId == null || userId!.isEmpty) return;
      await prefs.setString(_prefUserId, userId!);
      await prefs.setString(_prefEmail, email ?? '');
      await prefs.setString(_prefFullName, fullName ?? '');
      await prefs.setString(_prefRole, role ?? FirebaseConstants.roleClient);
      await prefs.setString(_prefPhone, phone ?? '');
      await prefs.setString(_prefWilaya, wilaya ?? '');
      await prefs.setString(_prefAvatarUrl, avatarUrl ?? '');
    } catch (e) {
      debugPrint('Session persist note: $e');
    }
  }

  /// Restores the last signed-in session from local storage if present.
  Future<bool> restorePersistedSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedId = prefs.getString(_prefUserId);
      if (savedId == null || savedId.isEmpty) return false;
      userId = savedId;
      email = prefs.getString(_prefEmail);
      fullName = prefs.getString(_prefFullName);
      role = prefs.getString(_prefRole) ?? FirebaseConstants.roleClient;
      phone = prefs.getString(_prefPhone);
      final savedWilaya = prefs.getString(_prefWilaya);
      wilaya = (savedWilaya != null && savedWilaya.isNotEmpty)
          ? savedWilaya
          : null;
      final savedAvatar = prefs.getString(_prefAvatarUrl);
      avatarUrl = (savedAvatar != null && savedAvatar.isNotEmpty)
          ? savedAvatar
          : null;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Session restore note: $e');
      return false;
    }
  }

  /// Subscribes to real-time updates on `users/{uid}` in Firestore.
  void startListeningToUserDoc(String uid) {
    _userDocSub?.cancel();
    _userDocSub = FirebaseFirestore.instance
        .collection(FirebaseConstants.colUsers)
        .doc(uid)
        .snapshots()
        .listen((snap) {
      if (!snap.exists) return;
      final data = snap.data();
      if (data == null) return;

      userData = data;
      fullName = data[FirebaseConstants.fieldFullName] as String? ?? fullName;
      email = data[FirebaseConstants.fieldEmail] as String? ?? email;
      phone = data[FirebaseConstants.fieldPhoneNumber] as String? ?? phone;
      role = data[FirebaseConstants.fieldRole] as String? ?? role;
      final storedWilaya = data[FirebaseConstants.fieldWilaya] as String?;
      if (storedWilaya != null && storedWilaya.trim().isNotEmpty) {
        wilaya = storedWilaya.trim();
      }
      final url = data[FirebaseConstants.fieldAvatarUrl] as String?;
      if (url != null) {
        avatarUrl = url.isEmpty ? null : url;
      }

      final rawVehicles = data['vehicles'];
      if (rawVehicles is List) {
        vehicles = rawVehicles
            .whereType<Map>()
            .toList()
            .asMap()
            .entries
            .map((e) => UserVehicle.fromMap(
                  Map<String, dynamic>.from(e.value),
                  index: e.key,
                ))
            .toList();
        if (selectedVehicleIndex >= vehicles.length) {
          selectedVehicleIndex = 0;
        }
      }
      notifyListeners();
    }, onError: (e) {
      debugPrint('UserSession Firestore listener note: $e');
    });
  }

  void stopListening() {
    _userDocSub?.cancel();
    _userDocSub = null;
  }

  void selectVehicle(int index) {
    if (index < 0 || index >= vehicles.length) return;
    selectedVehicleIndex = index;
    notifyListeners();
  }

  Future<void> updateProfile({
    String? fullName,
    String? phone,
    String? avatarUrl,
    String? wilaya,
  }) async {
    if (fullName != null) this.fullName = fullName;
    if (phone != null) this.phone = phone;
    if (avatarUrl != null) this.avatarUrl = avatarUrl;
    final canUpdateWilaya = wilaya != null && isDriver;
    if (canUpdateWilaya) this.wilaya = wilaya;
    notifyListeners();

    if (userId != null && userId!.isNotEmpty) {
      final updates = <String, dynamic>{
        FirebaseConstants.fieldUpdatedAt: FieldValue.serverTimestamp(),
      };
      if (fullName != null) updates[FirebaseConstants.fieldFullName] = fullName;
      if (phone != null) updates[FirebaseConstants.fieldPhoneNumber] = phone;
      if (avatarUrl != null) {
        updates[FirebaseConstants.fieldAvatarUrl] = avatarUrl;
      }
      if (canUpdateWilaya) {
        updates[FirebaseConstants.fieldWilaya] = wilaya;
      }

      await FirebaseFirestore.instance
          .collection(FirebaseConstants.colUsers)
          .doc(userId)
          .set(updates, SetOptions(merge: true));
    }
  }

  Future<void> addVehicle(UserVehicle vehicle) async {
    vehicles = [...vehicles, vehicle];
    selectedVehicleIndex = vehicles.length - 1;
    notifyListeners();

    if (userId != null && userId!.isNotEmpty) {
      try {
        await FirebaseFirestore.instance
            .collection(FirebaseConstants.colUsers)
            .doc(userId)
            .set({
          'vehicles': vehicles.map((v) => v.toMap()).toList(),
          'vehicle_model': vehicle.displayName,
          'vehicle_year': vehicle.year,
          'license_plate': vehicle.plate,
          'vin': vehicle.vin,
          FirebaseConstants.fieldUpdatedAt: FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint('Vehicle Firestore sync note: $e');
      }
    }
  }

  Future<void> removeVehicle(int index) async {
    if (index < 0 || index >= vehicles.length) return;
    final updated = List<UserVehicle>.from(vehicles)..removeAt(index);
    vehicles = updated;
    if (selectedVehicleIndex >= vehicles.length) {
      selectedVehicleIndex = vehicles.isEmpty ? 0 : vehicles.length - 1;
    }
    notifyListeners();

    if (userId != null && userId!.isNotEmpty) {
      try {
        await FirebaseFirestore.instance
            .collection(FirebaseConstants.colUsers)
            .doc(userId)
            .set({
          'vehicles': vehicles.map((v) => v.toMap()).toList(),
          FirebaseConstants.fieldUpdatedAt: FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint('Vehicle delete sync note: $e');
      }
    }
  }

  void updateVehicle({
    required String model,
    required String year,
    required String plate,
    required String vin,
  }) {
    final v = UserVehicle(
      id: activeVehicle?.id ?? 'veh_1',
      make: '',
      model: model,
      year: year,
      generation: activeVehicle?.generation ?? 'OEM',
      plate: plate,
      vin: vin,
    );
    if (vehicles.isEmpty) {
      vehicles = [v];
      selectedVehicleIndex = 0;
    } else {
      final idx = selectedVehicleIndex.clamp(0, vehicles.length - 1);
      final updated = List<UserVehicle>.from(vehicles);
      updated[idx] = v;
      vehicles = updated;
    }
    notifyListeners();
  }

  Future<void> updateVehicleImage(int index, String imageUrl) async {
    if (index < 0 || index >= vehicles.length) return;
    final updated = List<UserVehicle>.from(vehicles);
    updated[index] = updated[index].copyWith(imageUrl: imageUrl);
    vehicles = updated;
    notifyListeners();

    if (userId != null && userId!.isNotEmpty) {
      try {
        await FirebaseFirestore.instance
            .collection(FirebaseConstants.colUsers)
            .doc(userId)
            .set({
          'vehicles': vehicles.map((v) => v.toMap()).toList(),
          FirebaseConstants.fieldUpdatedAt: FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint('Vehicle image sync note: $e');
      }
    }
  }

  Future<void> clear() async {
    await PushNotificationService.instance.unregisterCurrentUser();
    stopListening();
    userId = null;
    email = null;
    fullName = null;
    role = null;
    phone = null;
    avatarUrl = null;
    wilaya = null;
    vehicles = [];
    selectedVehicleIndex = 0;
    userData = null;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefUserId);
      await prefs.remove(_prefEmail);
      await prefs.remove(_prefFullName);
      await prefs.remove(_prefRole);
      await prefs.remove(_prefPhone);
      await prefs.remove(_prefWilaya);
      await prefs.remove(_prefAvatarUrl);
    } catch (e) {
      debugPrint('Session clear note: $e');
    }
  }
}
