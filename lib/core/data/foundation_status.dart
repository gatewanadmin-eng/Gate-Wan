/// Result of the local foundation bootstrap.
class FoundationStatus {
  const FoundationStatus.ready({
    required String this.coreVersion,
    required String this.cipherVersion,
  }) : isReady = true;

  const FoundationStatus.failed()
    : isReady = false,
      coreVersion = null,
      cipherVersion = null;

  final bool isReady;
  final String? coreVersion;
  final String? cipherVersion;
}
