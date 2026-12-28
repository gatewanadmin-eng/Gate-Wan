import 'package:material_ui/material_ui.dart';
import 'package:liveness_edge_flutter/liveness_edge_flutter.dart';
import 'package:gatewan/core/i18n/app_text.dart';
import 'package:gatewan/core/i18n/generated/app_localizations.dart';
import 'package:gatewan/features/registration/registration_style.dart';

/// Custom liveness screen. Uses `LivenessEdgeScreen` (API-24 compatible,
/// MediaPipe + MiniFASNetV2, fully on-device) with the project's theme colors
/// and ARB-localized messages where a matching key exists.
/// Pops with [LivenessResult] on success, or null when cancelled/failed.
class LivenessPage extends StatelessWidget {
  const LivenessPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = AppTextScope.of(context);
    return LivenessEdgeScreen(
      configuration: LivenessConfiguration(
        validations: const {
          LivenessValidation.blink,
          LivenessValidation.headTurn,
          LivenessValidation.smile,
          LivenessValidation.openMouth,
          LivenessValidation.passiveAntiSpoof,
        },
        messages: LivenessMessages(
          blink: t.text(l10n.regFaceActionBlink),
          turnLeft: t.text(l10n.regFaceActionTurnLeft),
          turnRight: t.text(l10n.regFaceActionTurnRight),
          smile: t.text(l10n.regFaceActionSmile),
          openMouth: t.text(l10n.regFaceActionOpenMouth),
          returnToNeutral: t.text(l10n.regFaceStatusReady),
          verificationComplete: t.text(l10n.regFacePassed),
          verificationFailed: t.text(l10n.regFaceFailed),
          verificationUnsuccessful: t.text(l10n.regFaceFailed),
          faceVerified: t.text(l10n.regFaceMatchOk),
          spoofingDetected: t.text(l10n.regFaceStatusFake),
          tryAgain: t.text(l10n.regFaceRetry),
          preparingCamera: t.text(l10n.regCameraStarting),
          close: t.text(l10n.regRemove),
        ),
      ),
      theme: const LivenessEdgeTheme(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        primaryColor: regTeal,
        successColor: Color(0xFF39D98A),
        inactiveRingColor: Colors.white24,
        cameraShape: LivenessCameraShape.oval,
      ),
      onSuccess: (result) {
        if (!context.mounted) return;
        if (result.imageBytes == null) return;
        Navigator.of(context).pop<LivenessResult>(result);
      },
      onFailed: (result) {
        // Keep on screen; library shows retry. No auto-pop.
      },
      onCancel: () => Navigator.of(context).pop<LivenessResult>(),
    );
  }
}
