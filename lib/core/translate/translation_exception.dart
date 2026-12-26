/// Error kinds that the UI turns into clear localization messages.
enum TranslationErrorKind {
  noInternet,
  noSpace,
  checksum,
  modelMissing,
  unsupportedLanguage,
  engineUnavailable,
  lowRam,
  cancelled,
  downloadFailed,
  translateFailed,
}

class TranslationException implements Exception {
  TranslationException(this.kind, {this.detail, this.neededMb, this.availableMb});

  final TranslationErrorKind kind;
  final String? detail;
  final int? neededMb;
  final int? availableMb;

  @override
  String toString() =>
      'TranslationException(${kind.name}${detail == null ? '' : ': $detail'})';
}
