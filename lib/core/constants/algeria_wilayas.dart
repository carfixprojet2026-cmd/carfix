/// Complete list of all 69 Wilayas of Algeria (01 through 69)
/// and matching helpers for Firestore `wilaya` / `city` fields.
class AlgeriaWilayas {
  AlgeriaWilayas._();

  static const String allWilayasLabel = 'All Wilayas';
  static const String defaultWilaya = '16 - Alger';

  static const List<String> all = [
    '01 - Adrar',
    '02 - Chlef',
    '03 - Laghouat',
    '04 - Oum El Bouaghi',
    '05 - Batna',
    '06 - Béjaïa',
    '07 - Biskra',
    '08 - Béchar',
    '09 - Blida',
    '10 - Bouira',
    '11 - Tamanrasset',
    '12 - Tébessa',
    '13 - Tlemcen',
    '14 - Tiaret',
    '15 - Tizi Ouzou',
    '16 - Alger',
    '17 - Djelfa',
    '18 - Jijel',
    '19 - Sétif',
    '20 - Saïda',
    '21 - Skikda',
    '22 - Sidi Bel Abbès',
    '23 - Annaba',
    '24 - Guelma',
    '25 - Constantine',
    '26 - Médéa',
    '27 - Mostaganem',
    '28 - M\'Sila',
    '29 - Mascara',
    '30 - Ouargla',
    '31 - Oran',
    '32 - El Bayadh',
    '33 - Illizi',
    '34 - Bordj Bou Arréridj',
    '35 - Boumerdès',
    '36 - El Tarf',
    '37 - Tindouf',
    '38 - Tissemsilt',
    '39 - El Oued',
    '40 - Khenchela',
    '41 - Souk Ahras',
    '42 - Tipaza',
    '43 - Mila',
    '44 - Aïn Defla',
    '45 - Naâma',
    '46 - Aïn Témouchent',
    '47 - Ghardaïa',
    '48 - Relizane',
    '49 - Timimoun',
    '50 - Bordj Badji Mokhtar',
    '51 - Ouled Djellal',
    '52 - Béni Abbès',
    '53 - In Salah',
    '54 - In Guezzam',
    '55 - Touggourt',
    '56 - Djanet',
    '57 - El M\'Ghair',
    '58 - El Meniaa',
    '59 - Aflou',
    '60 - Barika',
    '61 - El Kantara',
    '62 - Bir El Ater',
    '63 - El Aricha',
    '64 - Ksar Chellala',
    '65 - Aïn Ouessara',
    '66 - Messaad',
    '67 - Ksar El Boukhari',
    '68 - Bou Saâda',
    '69 - El Abiodh Sidi Cheikh',
  ];

  /// Extracts the 2-digit wilaya code (e.g. "16") if present.
  static String? extractCode(String? value) {
    if (value == null) return null;
    final match = RegExp(r'\b(0?[1-9]|[1-5][0-9]|6[0-9])\b').firstMatch(value);
    if (match == null) return null;
    return match.group(1)!.padLeft(2, '0');
  }

  /// Extracts the wilaya name portion without the numeric prefix.
  static String extractName(String value) {
    final trimmed = value.trim();
    final dashIdx = trimmed.indexOf('-');
    if (dashIdx != -1 && dashIdx < 5) {
      return trimmed.substring(dashIdx + 1).trim();
    }
    return trimmed;
  }

  /// Normalizes accents and casing for flexible matching.
  static String normalize(String input) {
    const replacements = {
      'à': 'a',
      'â': 'a',
      'ä': 'a',
      'é': 'e',
      'è': 'e',
      'ê': 'e',
      'ë': 'e',
      'î': 'i',
      'ï': 'i',
      'ô': 'o',
      'ö': 'o',
      'ù': 'u',
      'û': 'u',
      'ü': 'u',
      'ç': 'c',
      '\'': '',
      '’': '',
    };
    final lower = input.toLowerCase().trim();
    final buffer = StringBuffer();
    for (final rune in lower.runes) {
      final ch = String.fromCharCode(rune);
      buffer.write(replacements[ch] ?? ch);
    }
    return buffer.toString();
  }

  /// Normalizes a stored value (e.g. "Algiers", "16", "Alger") to its canonical
  /// `"XX - Name"` entry if found, otherwise returns the trimmed input.
  static String? canonicalize(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final normRaw = normalize(raw);
    if (normRaw == 'algiers') return '16 - Alger';
    final code = extractCode(raw);
    for (final w in all) {
      if (normalize(w) == normRaw) return w;
      if (code != null && w.startsWith('$code -')) return w;
      if (normalize(extractName(w)) == normRaw) return w;
    }
    return raw.trim();
  }

  /// Checks whether a document's `wilaya` or `city`/`address` matches [selectedWilaya].
  static bool matchesWilaya(String? docWilaya, String? selectedWilaya) {
    if (selectedWilaya == null ||
        selectedWilaya.trim().isEmpty ||
        selectedWilaya == allWilayasLabel) {
      return true;
    }
    if (docWilaya == null || docWilaya.trim().isEmpty) {
      return false;
    }

    final normSelected = normalize(selectedWilaya);
    final normDoc = normalize(docWilaya);
    if (normDoc == normSelected) return true;

    final selectedCode = extractCode(selectedWilaya);
    final docCode = extractCode(docWilaya);
    if (selectedCode != null && docCode != null && selectedCode == docCode) {
      return true;
    }

    final selectedName = normalize(extractName(selectedWilaya));
    final docName = normalize(extractName(docWilaya));
    if (docName == selectedName || docName.contains(selectedName)) {
      return true;
    }

    // Common English/French alias for Alger
    if (selectedCode == '16' && normDoc.contains('algiers')) {
      return true;
    }

    return false;
  }
}
