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

  static const List<OilBrandItem> oilBrands = [
    OilBrandItem(
      id: 'mobil1',
      shortCode: 'M1',
      shortLabel: 'MOBIL 1',
      name: 'Mobil 1',
      oilsCountLabel: '12 Oils',
      isRecommended: true,
      accentColor: Color(0xFFFF5F15),
    ),
    OilBrandItem(
      id: 'motul',
      shortCode: 'MOT',
      shortLabel: 'MOTUL',
      name: 'Motul',
      oilsCountLabel: '8 Oils',
      accentColor: Color(0xFFFF5F15),
    ),
    OilBrandItem(
      id: 'castrol',
      shortCode: 'CAS',
      shortLabel: 'CASTROL',
      name: 'Castrol',
      oilsCountLabel: '10 Oils',
      accentColor: Color(0xFFFFB59B),
    ),
    OilBrandItem(
      id: 'liqui_moly',
      shortCode: 'LM',
      shortLabel: 'LIQUI MOLY',
      name: 'Liqui Moly',
      oilsCountLabel: '9 Oils',
      accentColor: Color(0xFFFF5F15),
    ),
    OilBrandItem(
      id: 'shell',
      shortCode: 'SH',
      shortLabel: 'SHELL',
      name: 'Shell Helix',
      oilsCountLabel: '7 Oils',
      accentColor: Color(0xFFFFB59B),
    ),
    OilBrandItem(
      id: 'valvoline',
      shortCode: 'VAL',
      shortLabel: 'VALVOLINE',
      name: 'Valvoline',
      oilsCountLabel: '6 Oils',
    ),
    OilBrandItem(
      id: 'total',
      shortCode: 'TOT',
      shortLabel: 'TOTAL',
      name: 'TotalEnergies',
      oilsCountLabel: '5 Oils',
    ),
    OilBrandItem(
      id: 'pennzoil',
      shortCode: 'PZ',
      shortLabel: 'PENNZOIL',
      name: 'Pennzoil',
      oilsCountLabel: '4 Oils',
      accentColor: Color(0xFFFFB59B),
    ),
  ];

  static const Map<String, List<OilFormulaItem>> oilFormulasByBrand = {
    'mobil1': [
      OilFormulaItem(
        id: 'm1_fs_0w40',
        brandId: 'mobil1',
        name: 'Mobil 1 FS 0W-40',
        viscosity: '0W-40',
        badge: 'OEM',
        isOemRecommended: true,
      ),
      OilFormulaItem(
        id: 'm1_supercar_0w40',
        brandId: 'mobil1',
        name: 'Supercar 0W-40',
        viscosity: '0W-40',
        badge: 'TRACK',
      ),
      OilFormulaItem(
        id: 'm1_esp_x3_0w40',
        brandId: 'mobil1',
        name: 'ESP X3 0W-40',
        viscosity: 'ESP 0W-40',
        badge: 'GPF SAFE',
      ),
      OilFormulaItem(
        id: 'm1_peak_5w50',
        brandId: 'mobil1',
        name: 'Peak Life 5W-50',
        viscosity: '5W-50',
        badge: 'ENDURANCE',
      ),
      OilFormulaItem(
        id: 'm1_ext_0w20',
        brandId: 'mobil1',
        name: 'Extended 0W-20',
        viscosity: '0W-20',
        badge: 'ECO',
      ),
      OilFormulaItem(
        id: 'm1_racing_0w50',
        brandId: 'mobil1',
        name: 'Racing 0W-50',
        viscosity: '0W-50',
        badge: 'RACE',
      ),
    ],
    'motul': [
      OilFormulaItem(
        id: 'mot_8100_xcess',
        brandId: 'motul',
        name: '8100 X-cess gen2 5W-40',
        viscosity: '5W-40',
        badge: 'OEM',
        isOemRecommended: true,
      ),
      OilFormulaItem(
        id: 'mot_300v_0w40',
        brandId: 'motul',
        name: '300V Competition 0W-40',
        viscosity: '0W-40',
        badge: 'RACE',
      ),
      OilFormulaItem(
        id: 'mot_8100_xmax',
        brandId: 'motul',
        name: '8100 X-max 0W-40',
        viscosity: '0W-40',
        badge: 'TRACK',
      ),
      OilFormulaItem(
        id: 'mot_specific_c40',
        brandId: 'motul',
        name: 'Specific C40 5W-40',
        viscosity: '5W-40',
        badge: 'GPF SAFE',
      ),
    ],
    'castrol': [
      OilFormulaItem(
        id: 'cas_edge_0w40',
        brandId: 'castrol',
        name: 'EDGE Supercar 0W-40',
        viscosity: '0W-40',
        badge: 'OEM',
        isOemRecommended: true,
      ),
      OilFormulaItem(
        id: 'cas_edge_5w40',
        brandId: 'castrol',
        name: 'EDGE Euro Car 5W-40',
        viscosity: '5W-40',
        badge: 'ENDURANCE',
      ),
      OilFormulaItem(
        id: 'cas_edge_10w60',
        brandId: 'castrol',
        name: 'EDGE Supercar 10W-60',
        viscosity: '10W-60',
        badge: 'TRACK',
      ),
    ],
    'liqui_moly': [
      OilFormulaItem(
        id: 'lm_synthoil_0w40',
        brandId: 'liqui_moly',
        name: 'Synthoil Energy 0W-40',
        viscosity: '0W-40',
        badge: 'OEM',
        isOemRecommended: true,
      ),
      OilFormulaItem(
        id: 'lm_leichtlauf_5w40',
        brandId: 'liqui_moly',
        name: 'Leichtlauf High Tech 5W-40',
        viscosity: '5W-40',
        badge: 'ENDURANCE',
      ),
      OilFormulaItem(
        id: 'lm_molygen_5w40',
        brandId: 'liqui_moly',
        name: 'Molygen New Gen 5W-40',
        viscosity: '5W-40',
        badge: 'TRACK',
      ),
    ],
    'shell': [
      OilFormulaItem(
        id: 'sh_ultra_0w40',
        brandId: 'shell',
        name: 'Helix Ultra 0W-40',
        viscosity: '0W-40',
        badge: 'OEM',
        isOemRecommended: true,
      ),
      OilFormulaItem(
        id: 'sh_ultra_5w40',
        brandId: 'shell',
        name: 'Helix Ultra 5W-40',
        viscosity: '5W-40',
        badge: 'ENDURANCE',
      ),
    ],
    'valvoline': [
      OilFormulaItem(
        id: 'val_synpower_0w40',
        brandId: 'valvoline',
        name: 'SynPower MST 0W-40',
        viscosity: '0W-40',
        badge: 'OEM',
        isOemRecommended: true,
      ),
      OilFormulaItem(
        id: 'val_vr1_5w50',
        brandId: 'valvoline',
        name: 'VR1 Racing 5W-50',
        viscosity: '5W-50',
        badge: 'RACE',
      ),
    ],
    'total': [
      OilFormulaItem(
        id: 'tot_quartz_0w40',
        brandId: 'total',
        name: 'Quartz 9000 Energy 0W-40',
        viscosity: '0W-40',
        badge: 'OEM',
        isOemRecommended: true,
      ),
      OilFormulaItem(
        id: 'tot_quartz_5w40',
        brandId: 'total',
        name: 'Quartz 9000 Energy 5W-40',
        viscosity: '5W-40',
        badge: 'ENDURANCE',
      ),
    ],
    'pennzoil': [
      OilFormulaItem(
        id: 'pz_platinum_0w40',
        brandId: 'pennzoil',
        name: 'Platinum Euro 0W-40',
        viscosity: '0W-40',
        badge: 'OEM',
        isOemRecommended: true,
      ),
      OilFormulaItem(
        id: 'pz_ultra_5w40',
        brandId: 'pennzoil',
        name: 'Ultra Platinum 5W-40',
        viscosity: '5W-40',
        badge: 'TRACK',
      ),
    ],
  };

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
      price: 89.00,
      rating: 4.8,
      specialty: 'MOBIL 1 C40 SPECIALIST',
    ),
    ClientGarageShop(
      id: 'o3',
      name: 'EuroTech Hub',
      address: '2410 Olympic Blvd, Santa Monica, CA',
      phone: '(310) 555-0177',
      price: 94.00,
      rating: 4.9,
      specialty: 'OEM PORSCHE SERVICE',
    ),
    ClientGarageShop(
      id: 'o4',
      name: 'Westside Performance',
      address: '1045 Sepulveda Blvd, Culver City, CA',
      phone: '(310) 555-0133',
      price: 92.00,
      rating: 4.7,
      specialty: 'SYNTHETIC LUBE BAY',
    ),
  ];
}

