/// Postal code validation helpers keyed by country ISO-2 code.
class PostalCodeValidator {
  const PostalCodeValidator();

  /// Returns true when [code] is valid for [countryIso2].
  /// Unknown countries fall back to a generic alphanumeric check.
  bool isValid(String countryIso2, String code) {
    final trimmed = code.trim();
    if (trimmed.isEmpty) return true; // optional field
    final pattern = _patterns[countryIso2.toUpperCase()];
    if (pattern == null) {
      // Generic fallback: 3..10 alphanumeric chars with spaces/hyphens.
      return RegExp(r'^[A-Za-z0-9][A-Za-z0-9 \-]{2,9}$').hasMatch(trimmed);
    }
    return pattern.hasMatch(trimmed);
  }

  /// Returns the expected length hint for [countryIso2], or null if variable.
  int? expectedLength(String countryIso2) => _lengths[countryIso2.toUpperCase()];

  static final Map<String, RegExp> _patterns = {
    'IR': RegExp(r'^\d{10}$'),
    'US': RegExp(r'^\d{5}(-\d{4})?$'),
    'CA': RegExp(r'^[A-Za-z]\d[A-Za-z][ -]?\d[A-Za-z]\d$'),
    'GB': RegExp(
      r'^[A-Za-z]{1,2}\d[A-Za-z\d]? ?\d[A-Za-z]{2}$',
    ),
    'DE': RegExp(r'^\d{5}$'),
    'FR': RegExp(r'^\d{5}$'),
    'IT': RegExp(r'^\d{5}$'),
    'ES': RegExp(r'^\d{5}$'),
    'NL': RegExp(r'^\d{4} ?[A-Za-z]{2}$'),
    'BE': RegExp(r'^\d{4}$'),
    'CH': RegExp(r'^\d{4}$'),
    'AT': RegExp(r'^\d{4}$'),
    'SE': RegExp(r'^\d{3} ?\d{2}$'),
    'NO': RegExp(r'^\d{4}$'),
    'DK': RegExp(r'^\d{4}$'),
    'FI': RegExp(r'^\d{5}$'),
    'PL': RegExp(r'^\d{2}-\d{3}$'),
    'RU': RegExp(r'^\d{6}$'),
    'TR': RegExp(r'^\d{5}$'),
    'IN': RegExp(r'^\d{6}$'),
    'JP': RegExp(r'^\d{3}-\d{4}$'),
    'CN': RegExp(r'^\d{6}$'),
    'AU': RegExp(r'^\d{4}$'),
    'NZ': RegExp(r'^\d{4}$'),
    'BR': RegExp(r'^\d{5}-\d{3}$'),
    'MX': RegExp(r'^\d{5}$'),
    'AR': RegExp(r'^[A-Za-z]\d{4}[A-Za-z]{3}$'),
    'ZA': RegExp(r'^\d{4}$'),
    'KR': RegExp(r'^\d{5}$'),
    'SG': RegExp(r'^\d{6}$'),
    'MY': RegExp(r'^\d{5}$'),
    'TH': RegExp(r'^\d{5}$'),
    'ID': RegExp(r'^\d{5}$'),
    'PH': RegExp(r'^\d{4}$'),
    'VN': RegExp(r'^\d{6}$'),
    'AE': RegExp(r'^\d{5}$'),
    'SA': RegExp(r'^\d{5}$'),
    'EG': RegExp(r'^\d{5}$'),
    'PK': RegExp(r'^\d{5}$'),
    'BD': RegExp(r'^\d{4}$'),
  };

  static final Map<String, int> _lengths = {
    'IR': 10,
    'US': 5,
    'DE': 5,
    'FR': 5,
  };
}
