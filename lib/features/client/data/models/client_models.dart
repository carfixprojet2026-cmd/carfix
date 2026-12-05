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
  final String serviceType;
  final String vehicleName;
  final String garageName;
  final String garageAddress;
  final String garagePhone;
  final String date;
  final String time;
  final double price;
  final String status;
  final String bookingRef;

  const AppointmentBooking({
    required this.serviceType,
    required this.vehicleName,
    required this.garageName,
    required this.garageAddress,
    required this.garagePhone,
    required this.date,
    required this.time,
    required this.price,
    this.status = 'Confirmed',
    required this.bookingRef,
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

  const OilBrandItem({
    required this.id,
    required this.shortCode,
    required this.shortLabel,
    required this.name,
    required this.oilsCountLabel,
    this.isRecommended = false,
    this.accentColor,
  });
}

class OilFormulaItem {
  final String id;
  final String brandId;
  final String name;
  final String viscosity;
  final String badge;
  final bool isOemRecommended;

  const OilFormulaItem({
    required this.id,
    required this.brandId,
    required this.name,
    required this.viscosity,
    required this.badge,
    this.isOemRecommended = false,
  });
}

