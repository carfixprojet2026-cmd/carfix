import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../constants/firebase_constants.dart';

class UserVehicle {
  final String id;
  final String make;
  final String model;
  final String year;
  final String generation;
  final String plate;
  final String vin;

  const UserVehicle({
    required this.id,
    required this.make,
    required this.model,
    required this.year,
    this.generation = 'OEM',
    required this.plate,
    this.vin = '',
  });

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
    );
  }
}

/// Centralized session manager holding the currently active authenticated user profile.
class UserSession extends ChangeNotifier {
  static final UserSession instance = UserSession._internal();
  UserSession._internal();

  String? userId;
  String? email;
  String? fullName;
  String? role;
  String? phone;
  List<UserVehicle> vehicles = [];
  int selectedVehicleIndex = 0;
  Map<String, dynamic>? userData;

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
  }

  void selectVehicle(int index) {
    if (index < 0 || index >= vehicles.length) return;
    selectedVehicleIndex = index;
    notifyListeners();
  }

  Future<void> addVehicle(UserVehicle vehicle) async {
    vehicles = [...vehicles, vehicle];
    selectedVehicleIndex = vehicles.length - 1;
    notifyListeners();

    // Persist to Firestore if user is authenticated with a real userId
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
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint('Vehicle Firestore sync note: $e');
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

  void clear() {
    userId = null;
    email = null;
    fullName = null;
    role = null;
    phone = null;
    vehicles = [];
    selectedVehicleIndex = 0;
    userData = null;
    notifyListeners();
  }
}
