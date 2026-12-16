import 'package:flutter/material.dart';

class VehicleProfile {
  final String make;
  final String model;
  final String year;
  final String licensePlate;
  final String generation;
  final String imageUrl;
  final double mileage;
  final int oilLifePercent;
  final String lastDiagnosticStatus;

  const VehicleProfile({
    this.make = 'Porsche',
    this.model = '911 Carrera 4S',
    this.year = '2022',
    this.licensePlate = 'CAL • 7XYZ892',
    this.generation = '992.1',
    this.imageUrl =
        'https://images.unsplash.com/photo-1614162692292-7ac56d7f7f1e?w=800&auto=format&fit=crop&q=80',
    this.mileage = 18450.0,
    this.oilLifePercent = 78,
    this.lastDiagnosticStatus = 'OBD-II Clear',
  });

  String get displayName => '$make $model';
}

class ClientGarageShop {
  final String id;
  final String name;
  final String address;
  final String landmark;
  final String wilaya;
  final String phone;
  final double price;
  final double rating;
  final bool isCertified;
  final String specialty;
  final String distance;

  const ClientGarageShop({
    required this.id,
    required this.name,
    required this.address,
    this.landmark = '',
    this.wilaya = '',
    required this.phone,
    required this.price,
    this.rating = 4.9,
    this.isCertified = true,
    this.specialty = 'CERTIFIED SPECIALIST',
    this.distance = '1.2 mi',
  });
}

class PartItem {
  final String id;
  final String name;
  final String subtitle;
  final double price;
  final String category;
  final String imageUrl;
  final String fitmentNote;

  const PartItem({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.price,
    required this.category,
    required this.imageUrl,
    this.fitmentNote = 'Guaranteed fit for 992-gen Carrera 4S',
  });
}

class PartCategoryItem {
  final String id;
  final String name;
  final String description;
  final IconData icon;

  const PartCategoryItem({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
  });
}

class AppointmentBooking {
  final String id;
  final String serviceType;
  final String title;
  final String subtitle;
  final String vehicleName;
  final String garageName;
  final String garageAddress;
  final String garagePhone;
  final String date;
  final String time;
  final DateTime? scheduledAt;
  final double price;
  final String status;
  final String bookingRef;
  final String bayLabel;
  final String bayName;
  final String specialistName;
  final String specialistRole;

  const AppointmentBooking({
    this.id = '',
    required this.serviceType,
    this.title = '',
    this.subtitle = '',
    required this.vehicleName,
    required this.garageName,
    required this.garageAddress,
    required this.garagePhone,
    required this.date,
    required this.time,
    this.scheduledAt,
    required this.price,
    this.status = 'Confirmed',
    required this.bookingRef,
    this.bayLabel = 'BAY #03',
    this.bayName = 'Apex Bay',
    this.specialistName = 'Marcus Vance (Master L1)',
    this.specialistRole = 'Certified Diagnostic & Inspection Specialist',
  });
}

class MaintenanceRecordItem {
  final String id;
  final String title;
  final String dateLabel;
  final String invoiceId;
  final double price;
  final String leftTag;
  final String rightTag;
  final String garageName;
  final String category;
  final String vehicleName;

  const MaintenanceRecordItem({
    required this.id,
    required this.title,
    required this.dateLabel,
    required this.invoiceId,
    required this.price,
    required this.leftTag,
    required this.rightTag,
    required this.garageName,
    required this.category,
    this.vehicleName = '',
  });
}

class OilBrandItem {
  final String id;
  final String shortCode;
  final String shortLabel;
  final String name;
  final String oilsCountLabel;
  final bool isRecommended;
  final Color? accentColor;
  final String? logoUrl;

  const OilBrandItem({
    required this.id,
    required this.shortCode,
    required this.shortLabel,
    required this.name,
    required this.oilsCountLabel,
    this.isRecommended = false,
    this.accentColor,
    this.logoUrl,
  });
}

class OilFormulaItem {
  final String id;
  final String brandId;
  final String name;
  final String viscosity;
  final String badge;
  final bool isOemRecommended;
  final String? imageUrl;

  const OilFormulaItem({
    required this.id,
    required this.brandId,
    required this.name,
    required this.viscosity,
    required this.badge,
    this.isOemRecommended = false,
    this.imageUrl,
  });
}

class PartOrderItem {
  final String id;
  final String shopId;
  final String shopName;
  final String partName;
  final String partNumber;
  final String pickupCode;
  final double price;
  final String status; // 'pending' | 'held' | 'picked_up' | 'declined'
  final DateTime? createdAt;

  const PartOrderItem({
    required this.id,
    required this.shopId,
    required this.shopName,
    required this.partName,
    required this.partNumber,
    required this.pickupCode,
    required this.price,
    required this.status,
    this.createdAt,
  });
}

