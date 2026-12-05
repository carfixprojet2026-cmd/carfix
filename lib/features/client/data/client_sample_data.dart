import 'package:flutter/material.dart';
import 'models/client_models.dart';

class ClientSampleData {
  static const VehicleProfile porsche911 = VehicleProfile(
    make: 'Porsche',
    model: '911 Carrera 4S',
    year: '2022',
    licensePlate: 'CAL • 7XYZ892',
    generation: '992.1',
    imageUrl:
        'https://images.unsplash.com/photo-1614162692292-7ac56d7f7f1e?w=800&auto=format&fit=crop&q=80',
    mileage: 18450.0,
    oilLifePercent: 78,
    lastDiagnosticStatus: 'OBD-II Clear',
  );

  static const List<PartCategoryItem> categories = [
    PartCategoryItem(
      id: 'brakes',
      name: 'Brakes',
      description: 'Ceramic, Rotors, Pads & Calipers',
      icon: Icons.album,
    ),
    PartCategoryItem(
      id: 'engines',
      name: 'Engines & Components',
      description: 'Turbos, Heads, Pistons & Blocks',
      icon: Icons.settings_suggest,
    ),
    PartCategoryItem(
      id: 'suspension',
      name: 'Suspension & Steering',
      description: 'Coilovers, Arms & Bushings',
      icon: Icons.alt_route,
    ),
    PartCategoryItem(
      id: 'exhaust',
      name: 'Exhaust Systems',
      description: 'Headers, Cats, Mufflers & Tips',
      icon: Icons.mode_fan_off_outlined,
    ),
    PartCategoryItem(
      id: 'transmission',
      name: 'Transmission & Clutch',
      description: 'Flywheels, PDK, Differentials',
      icon: Icons.build,
    ),
    PartCategoryItem(
      id: 'filters',
      name: 'Filters & Service',
      description: 'Oil, Air, Cabin & Fuel Filters',
      icon: Icons.filter_alt,
    ),
    PartCategoryItem(
      id: 'ignition',
      name: 'Ignition & Electrical',
      description: 'Spark Plugs, Coils, Alternators',
      icon: Icons.bolt,
    ),
    PartCategoryItem(
      id: 'fluids',
      name: 'Fluids & Lubricants',
      description: 'Engine Oil, Brake, Coolant, PDK',
      icon: Icons.water_drop,
    ),
  ];

  static const List<PartItem> brakeParts = [
    PartItem(
      id: 'p1',
      name: 'Ceramic Composite Kit',
      subtitle: 'Full System Upgrade',
      price: 8450.00,
      category: 'Brakes',
      imageUrl:
          'https://images.unsplash.com/photo-1600790142055-619df03207e6?w=600&auto=format&fit=crop&q=80',
    ),
    PartItem(
      id: 'p2',
      name: 'Carbon Ceramic Rotors',
      subtitle: '380mm Lightweight',
      price: 3200.00,
      category: 'Brakes',
      imageUrl:
          'https://images.unsplash.com/photo-1486006920555-c77dce18193b?w=600&auto=format&fit=crop&q=80',
    ),
    PartItem(
      id: 'p3',
      name: 'Slotted Track Discs',
      subtitle: 'Heat Dissipation 350mm',
      price: 680.00,
      category: 'Brakes',
      imageUrl:
          'https://images.unsplash.com/photo-1558981403-c5f9899a28bc?w=600&auto=format&fit=crop&q=80',
    ),
    PartItem(
      id: 'p4',
      name: 'Performance Brake Pads',
      subtitle: 'Compound Front & Rear',
      price: 380.00,
      category: 'Brakes',
      imageUrl:
          'https://images.unsplash.com/photo-1580273916550-e323be2ae537?w=600&auto=format&fit=crop&q=80',
    ),
    PartItem(
      id: 'p5',
      name: 'High-Temp Race Calipers',
      subtitle: '6-Piston Monobloc',
      price: 2150.00,
      category: 'Brakes',
      imageUrl:
          'https://images.unsplash.com/photo-1511919884226-fd3cad34687c?w=600&auto=format&fit=crop&q=80',
    ),
    PartItem(
      id: 'p6',
      name: 'Steel Braided Lines',
      subtitle: 'Full Vehicle 4-Piece Kit',
      price: 195.00,
      category: 'Brakes',
      imageUrl:
          'https://images.unsplash.com/photo-1503376780353-7e6692767b70?w=600&auto=format&fit=crop&q=80',
    ),
  ];

  static const List<ClientGarageShop> pickupShops = [
    ClientGarageShop(
      id: 's1',
      name: 'Apex Precision AutoCare',
      address: '9482 Wilshire Blvd, Beverly Hills, CA',
      phone: '(310) 555-0192',
      price: 340.00,
      rating: 4.9,
    ),
    ClientGarageShop(
      id: 's2',
      name: 'Silverstone Auto Spares',
      address: '1120 Olympic Blvd, Los Angeles, CA',
      phone: '(213) 555-8840',
      price: 340.00,
      rating: 4.8,
    ),
    ClientGarageShop(
      id: 's3',
      name: 'EuroTech Hub',
      address: '8830 Wilshire Blvd, Beverly Hills, CA',
      phone: '(310) 555-7720',
      price: 355.00,
      rating: 4.9,
    ),
    ClientGarageShop(
      id: 's4',
      name: 'Westside Performance',
      address: '2450 Santa Monica Blvd, Santa Monica, CA',
      phone: '(310) 555-4921',
      price: 345.00,
      rating: 4.7,
    ),
  ];

  static const List<ClientGarageShop> scannerGarages = [
    ClientGarageShop(
      id: 'g1',
      name: 'Apex Precision AutoCare',
      address: '9482 Wilshire Blvd, Beverly Hills, CA',
      phone: '(310) 555-0192',
      price: 65.00,
      rating: 4.9,
      specialty: 'CERTIFIED SPECIALIST',
    ),
    ClientGarageShop(
      id: 'g2',
      name: 'Silverstone Garage',
      address: '11824 Santa Monica Blvd, West LA, CA',
      phone: '(310) 555-0148',
      price: 65.00,
      rating: 4.8,
      specialty: 'CERTIFIED SPECIALIST',
    ),
    ClientGarageShop(
      id: 'g3',
      name: 'EuroTech Hub',
      address: '2410 Olympic Blvd, Santa Monica, CA',
      phone: '(310) 555-0177',
      price: 70.00,
      rating: 4.9,
      specialty: 'CERTIFIED SPECIALIST',
    ),
    ClientGarageShop(
      id: 'g4',
      name: 'Westside Performance',
      address: '1045 Sepulveda Blvd, West LA, CA',
      phone: '(310) 555-4921',
      price: 68.00,
      rating: 4.7,
      specialty: 'CERTIFIED SPECIALIST',
    ),
  ];

  static const List<ClientGarageShop> oilChangeGarages = [
    ClientGarageShop(
      id: 'o1',
      name: 'Apex Precision AutoCare',
      address: '9482 Wilshire Blvd, Beverly Hills, CA',
      phone: '(310) 555-0192',
      price: 89.00,
      rating: 4.9,
      specialty: 'MOBIL 1 C40 SPECIALIST',
    ),
    ClientGarageShop(
      id: 'o2',
      name: 'Silverstone Garage',
      address: '11824 Santa Monica Blvd, West LA, CA',
      phone: '(310) 555-0148',
      price: 92.00,
      rating: 4.8,
      specialty: 'MOBIL 1 C40 SPECIALIST',
    ),
    ClientGarageShop(
      id: 'o3',
      name: 'EuroTech Hub',
      address: '2410 Olympic Blvd, Santa Monica, CA',
      phone: '(310) 555-0177',
      price: 95.00,
      rating: 4.9,
      specialty: 'OEM PORSCHE SERVICE',
    ),
    ClientGarageShop(
      id: 'o4',
      name: 'Westside Performance',
      address: '1045 Sepulveda Blvd, West LA, CA',
      phone: '(310) 555-4921',
      price: 85.00,
      rating: 4.7,
      specialty: 'SYNTHETIC LUBE BAY',
    ),
  ];
}

