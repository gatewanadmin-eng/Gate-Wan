import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kDebugMode;

import 'package:gatewan/core/face/face_model_installer.dart';
import 'package:gatewan/core/face/face_threshold_config.dart';
import 'package:gatewan/core/face/face_verification.dart';
import 'package:gatewan/core/i18n/app_text.dart';
import 'package:gatewan/core/i18n/generated/app_localizations.dart';
import 'package:path_provider/path_provider.dart';
import 'package:gatewan/features/registration/registration_style.dart';
import 'package:material_ui/material_ui.dart';

enum _Phase {
  checkingModel,
  needDownload,
  downloading,
  comparing,
  result,
  error,
}

/// Compares the live face image (from the liveness challenge) with the face
/// on the identity document. Downloads the AuraFace model on first use.
/// Pops with [FaceVerificationResult] when the face matches, or null when the
/// user retries or goes back.
class FaceVerifyPage extends StatefulWidget {
  const FaceVerifyPage({
    super.key,
    required this.liveImageBytes,
    required this.documentImageBytes,
    required this.installer,
    required this.tempDirectory,
    this.threads = 4,
  });

  final Uint8List liveImageBytes;
  final Uint8List documentImageBytes;
  final FaceModelInstaller installer;
  final String tempDirectory;
  final int threads;

  @override
  State<FaceVerifyPage> createState() => _FaceVerifyPageState();
}

class _FaceVerifyPageState extends State<FaceVerifyPage> {
  _Phase _phase = _Phase.checkingModel;
  double _downloadProgress = 0;
  FaceVerificationResult? _result;
  bool _errorIsDownload = false;

  @override
  void initState() {
    super.initState();
    _checkModel();
  }

  Future<void> _checkModel() async {
    setState(() => _phase = _Phase.checkingModel);
    final installed = await widget.installer.isInstalled();
    if (!mounted) return;
    if (installed) {
      await _compare();
    } else {
      setState(() => _phase = _Phase.needDownload);
    }
  }

  Future<void> _download() async {
    setState(() {
      _phase = _Phase.downloading;
      _downloadProgress = 0;
    });
    try {
      await widget.installer.ensureInstalled(
        onProgress: (received, total) {
          if (!mounted || total <= 0) return;
          setState(() {
            _downloadProgress = (received / total).clamp(0.0, 1.0);
          });
        },
      );
      if (!mounted) return;
      await _compare();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.error;
        _errorIsDownload = true;
      });
    }
  }

  Future<void> _compare() async {
    setState(() {
      _phase = _Phase.comparing;
      _result = null;
    });
    final thresholds = await loadFaceThresholds();
    final service = FaceVerificationService(
      modelPath: widget.installer.modelFile.path,
      tempDirectory: widget.tempDirectory,
      threads: widget.threads,
      matchThreshold: thresholds.matchThreshold,
      reviewMargin: thresholds.reviewMargin,
    );
    try {
      final result = await service.verify(
        liveImageBytes: widget.liveImageBytes,
        documentImageBytes: widget.documentImageBytes,
      );
      if (!mounted) return;
      setState(() {
        _result = result;
        _phase = _Phase.result;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.error;
        _errorIsDownload = false;
      });
    } finally {
      await service.dispose();
    }
  }

  Future<void> _saveScore(double score, {required bool genuine}) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final folder = Directory('${dir.path}/face_scores');
      if (!folder.existsSync()) folder.createSync(recursive: true);
      final file = File(
        '${folder.path}/${genuine ? 'genuine' : 'impostor'}_scores.txt',
      );
      await file.writeAsString(
        '${score.toStringAsFixed(6)}\n',
        mode: FileMode.append,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'ذخیره شد: ${file.path}',
            textDirection: TextDirection.ltr,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = AppTextScope.of(context);
    return Scaffold(
      backgroundColor: regBg,
      appBar: AppBar(
        backgroundColor: regNavy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(t.text(l10n.regFaceCheckTitle)),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: RegCard(
              padding: const EdgeInsets.all(22),
              child: _body(context, t, l10n),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    AppTextController t,
    AppLocalizations l10n,
  ) {
    switch (_phase) {
      case _Phase.checkingModel:
      case _Phase.comparing:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: regBlue),
            const SizedBox(height: 18),
            Text(
              t.text(l10n.regFaceChecking),
              textAlign: TextAlign.center,
              style: const TextStyle(color: regTextMuted, height: 1.5),
            ),
          ],
        );
      case _Phase.needDownload:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.face_retouching_natural_rounded,
              size: 54,
              color: regBlue,
            ),
            const SizedBox(height: 12),
            Text(
              t.text(l10n.regFaceModelTitle),
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: regTextDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              t.text(l10n.regFaceModelBody),
              textAlign: TextAlign.center,
              style: const TextStyle(color: regTextMuted, height: 1.6),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _download,
                icon: const Icon(Icons.download_rounded),
                label: Text(t.text(l10n.regFaceModelDownload)),
              ),
            ),
          ],
        );
      case _Phase.downloading:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.download_for_offline_rounded,
              size: 54,
              color: regBlue,
            ),
            const SizedBox(height: 12),
            Text(
              t.text(l10n.regFaceModelDownloading),
              style: const TextStyle(color: regTextMuted),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: _downloadProgress,
                minHeight: 7,
                backgroundColor: regBorder,
                valueColor: const AlwaysStoppedAnimation(regTeal),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${(_downloadProgress * 100).round()}%',
              textDirection: TextDirection.ltr,
              style: const TextStyle(color: regTextDark, fontSize: 12),
            ),
          ],
        );
      case _Phase.error:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, size: 54, color: regDanger),
            const SizedBox(height: 12),
            Text(
              t.text(
                _errorIsDownload ? l10n.regFaceModelFailed : l10n.regFaceError,
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(color: regDanger),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _errorIsDownload ? _download : _compare,
              child: Text(t.text(l10n.regFaceRetry)),
            ),
          ],
        );
      case _Phase.result:
        final result = _result!;
        final (
          IconData icon,
          Color color,
          String message,
        ) = switch (result.outcome) {
          FaceMatchOutcome.match => (
            Icons.verified_user_rounded,
            regSuccess,
            t.text(l10n.regFaceMatchOk),
          ),
          FaceMatchOutcome.review => (
            Icons.fact_check_rounded,
            regWarning,
            t.text(l10n.regFaceReview),
          ),
          FaceMatchOutcome.noMatch => (
            Icons.gpp_bad_rounded,
            regDanger,
            t.text(l10n.regFaceNoMatch),
          ),
          FaceMatchOutcome.noFaceLive => (
            Icons.face_retouching_off_rounded,
            regDanger,
            t.text(l10n.regFaceNoFaceLive),
          ),
          FaceMatchOutcome.noFaceDocument => (
            Icons.badge_outlined,
            regDanger,
            t.text(l10n.regFaceNoFaceDocument),
          ),
        };
        final matched = result.outcome == FaceMatchOutcome.match;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 60, color: color),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: color,
                height: 1.5,
              ),
            ),
            if (result.score != null) ...[
              const SizedBox(height: 8),
              Text(
                '${(result.score! * 100).toStringAsFixed(1)}%',
                textDirection: TextDirection.ltr,
                style: const TextStyle(color: regTextMuted, fontSize: 12),
              ),
              const SizedBox(height: 4),
            ],
            if (kDebugMode && result.score != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _saveScore(result.score!, genuine: true),
                      child: const Text('ذخیره genuine'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _saveScore(result.score!, genuine: false),
                      child: const Text('ذخیره impostor'),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: matched
                  ? FilledButton(
                      onPressed: () =>
                          Navigator.of(context)
                              .pop<FaceVerificationResult>(result),
                      child: Text(t.text(l10n.regNext)),
                    )
                  : OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(t.text(l10n.regFaceRetry)),
                    ),
            ),
          ],
        );
    }
  }
}
