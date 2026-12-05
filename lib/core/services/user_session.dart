import 'package:flutter/foundation.dart';
import '../constants/firebase_constants.dart';

/// Centralized session manager holding the currently active authenticated user profile.
class UserSession extends ChangeNotifier {
  static final UserSession instance = UserSession._internal();
  UserSession._internal();

  String? userId;
  String? email;
  String? fullName;
  String? role;
  String? phone;
  String vehicleModel = 'Porsche 911 Carrera 4S';
  String vehicleYear = '2022';
  String vehiclePlate = '7XYZ892';
  String vehicleVin = 'WP0AB2A97NS240911';
  Map<String, dynamic>? userData;

  bool get isLoggedIn => userId != null || email != null;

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
        return 'Porsche Club Member • Verified Driver';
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
    if (vehicleModel != null && vehicleModel.isNotEmpty) {
      this.vehicleModel = vehicleModel;
    }
    if (vehicleYear != null && vehicleYear.isNotEmpty) {
      this.vehicleYear = vehicleYear;
    }
    if (vehiclePlate != null && vehiclePlate.isNotEmpty) {
      this.vehiclePlate = vehiclePlate;
    }
    if (vehicleVin != null && vehicleVin.isNotEmpty) {
      this.vehicleVin = vehicleVin;
    }
    this.userData = userData;
    notifyListeners();
  }

  void updateVehicle({
    required String model,
    required String year,
    required String plate,
    required String vin,
  }) {
    vehicleModel = model;
    vehicleYear = year;
    vehiclePlate = plate;
    vehicleVin = vin;
    notifyListeners();
  }

  void clear() {
    userId = null;
    email = null;
    fullName = null;
    role = null;
    phone = null;
    vehicleModel = 'Porsche 911 Carrera 4S';
    vehicleYear = '2022';
    vehiclePlate = '7XYZ892';
    vehicleVin = 'WP0AB2A97NS240911';
    userData = null;
    notifyListeners();
  }
}
