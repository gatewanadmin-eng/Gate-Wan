import 'dart:convert';
import 'dart:io';

import 'package:gatewan/core/data/app_database.dart';
import 'package:gatewan/core/device/hardware.dart';
import 'package:gatewan/core/models/translation_data.dart';
import 'package:gatewan/core/translation/translation_engine.dart';
import 'package:path/path.dart' as p;

class ScriptValidator {
  static bool hasExpectedScript(String script, String text) {
    if (text.trim().isEmpty) return false;
    bool inRange(int rune, int start, int end) => rune >= start && rune <= end;
    bool any(List<(int, int)> ranges) {
      for (final rune in text.runes) {
        for (final range in ranges) {
          if (inRange(rune, range.$1, range.$2)) return true;
        }
      }
      return false;
    }

    final ranges = switch (script) {
      'Arab' => [(0x0600, 0x06FF), (0x0750, 0x077F), (0x08A0, 0x08FF), (0xFB50, 0xFDFF), (0xFE70, 0xFEFF)],
      'Hebr' => [(0x0590, 0x05FF)],
      'Latn' => [(0x0041, 0x005A), (0x0061, 0x007A), (0x00C0, 0x024F), (0x1E00, 0x1EFF)],
      'Cyrl' => [(0x0400, 0x04FF)],
      'Grek' => [(0x0370, 0x03FF)],
      'Deva' => [(0x0900, 0x097F)],
      'Beng' => [(0x0980, 0x09FF)],
      'Guru' => [(0x0A00, 0x0A7F)],
      'Gujr' => [(0x0A80, 0x0AFF)],
      'Orya' => [(0x0B00, 0x0B7F)],
      'Tamil' => [(0x0B80, 0x0BFF)],
      'Telu' => [(0x0C00, 0x0C7F)],
      'Knda' => [(0x0C80, 0x0CFF)],
      'Mlym' => [(0x0D00, 0x0D7F)],
      'Sinh' => [(0x0D80, 0x0DFF)],
      'Thai' => [(0x0E00, 0x0E7F)],
      'Laoo' => [(0x0E80, 0x0EFF)],
      'Mymr' => [(0x1000, 0x109F)],
      'Geor' => [(0x10A0, 0x10FF)],
      'Hang' => [(0xAC00, 0xD7AF), (0x1100, 0x11FF), (0x3130, 0x318F)],
      'Ethi' => [(0x1200, 0x137F)],
      'Khmr' => [(0x1780, 0x17FF)],
      'Armn' => [(0x0530, 0x058F)],
      'Hans' || 'Hant' => [(0x4E00, 0x9FFF), (0x3400, 0x4DBF)],
      'Jpan' => [(0x4E00, 0x9FFF), (0x3040, 0x309F), (0x30A0, 0x30FF)],
      'Kana' => [(0x30A0, 0x30FF)],
      _ => null,
    };
    if (ranges == null) return text.trim().isNotEmpty;
    return any(ranges);
  }
}

class ModelRecommendation {
  const ModelRecommendation({
    required this.country,
    required this.model,
    required this.supportedLanguages,
    required this.unsupportedLanguages,
  });

  final CountryInfo country;
  final ModelSpec model;
  final List<String> supportedLanguages;
  final List<String> unsupportedLanguages;

  bool get fullCoveragePossible => unsupportedLanguages.isEmpty;
  bool get hasFallback => unsupportedLanguages.isNotEmpty;
}

class ModelTestException implements Exception {
  const ModelTestException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Returns the verified install record for [modelId] if files exist.
class InstalledModel {
  const InstalledModel({
    required this.model,
    required this.directory,
    required this.report,
  });

  final ModelSpec model;
  final String directory;
  final ModelTestReport report;
}

class ModelManager {
  ModelManager({
    required this.manifest,
    required this.catalog,
    required this.db,
    required this.supportDirectory,
    required this.engine,
    required this.threads,
  });

  static const activeModelMetaKey = 'model.active.v1';

  final ModelManifest manifest;
  final LanguageCatalog catalog;
  final AppDatabase db;
  final Directory supportDirectory;
  final TranslationEngine engine;
  final int threads;

  ModelRecommendation recommendFor(CountryInfo country, GraphicsTier tier) {
    final preferredId = tier == GraphicsTier.low ? 'small100' : 'm2m100';
    final model = manifest.models[preferredId]!;
    final supported = <String>[];
    final unsupported = <String>[];
    for (final code in country.officialLanguages) {
      if (model.supportsLanguage(code)) {
        supported.add(code);
      } else {
        unsupported.add(code);
      }
    }
    return ModelRecommendation(
      country: country,
      model: model,
      supportedLanguages: supported,
      unsupportedLanguages: unsupported,
    );
  }

  String modelDirectory(String modelId) =>
      p.join(supportDirectory.path, 'models', modelId);

  File fileFor(ModelSpec model, ModelFileSpec file) =>
      File(p.join(modelDirectory(model.id), file.installedAs));

  /// Returns the stored verified install when all model files exist.
  Future<InstalledModel?> installedModel(String modelId) async {
    final model = manifest.models[modelId];
    if (model == null) return null;
    final stored = db.readModelInstall(modelId);
    if (stored == null) return null;
    try {
      final report = ModelTestReport.fromJson(
        jsonDecode(stored) as Map<String, dynamic>,
      );
      for (final file in model.files) {
        final f = fileFor(model, file);
        if (!f.existsSync() || f.lengthSync() != file.size) return null;
      }
      return InstalledModel(
        model: model,
        directory: modelDirectory(modelId),
        report: report,
      );
    } catch (_) {
      return null;
    }
  }

  /// Loads the active verified model into the Rust engine if one exists.
  Future<InstalledModel?> initializeEngine() async {
    final active = db.readMeta(activeModelMetaKey);
    final candidates = [
      if (active != null && manifest.models.containsKey(active)) active,
      for (final id in manifest.models.keys)
        if (id != active) id,
    ];
    for (final id in candidates) {
      final installed = await installedModel(id);
      if (installed == null) continue;
      try {
        if (engine.isReady && engine.loadedKind == installed.model.kind) {
          db.writeMeta(activeModelMetaKey, id);
          return installed;
        }
        await engine.unload();
        await engine.load(
          modelDir: installed.directory,
          kind: installed.model.kind,
          threads: threads,
        );
        db.writeMeta(activeModelMetaKey, id);
        return installed;
      } catch (_) {
        await engine.unload();
        continue;
      }
    }
    db.deleteMeta(activeModelMetaKey);
    return null;
  }

  /// Loads the model into the engine, runs translation tests for every
  /// official language of [countryCode] and stores the verified report.
  Future<ModelTestReport> testAndStore({
    required ModelSpec model,
    required String? countryCode,
  }) async {
    final directory = modelDirectory(model.id);
    await engine.unload();
    try {
      await engine.load(
        modelDir: directory,
        kind: model.kind,
        threads: threads,
      );
    } catch (e) {
      throw ModelTestException(e.toString());
    }
    final country = countryCode == null ? null : catalog.country(countryCode);
    final official = country?.officialLanguages ?? const <String>['en'];
    final results = <LanguageTestResult>[];
    final tested = <String>{};
    for (final code in official) {
      if (!tested.add(code)) continue;
      if (!model.supportsLanguage(code)) {
        results.add(LanguageTestResult(code: code, supported: false));
        continue;
      }
      final target = modelCodeFor(code);
      final sourceLang = target == 'en' ? 'fa' : 'en';
      final sourceText = target == 'en'
          ? 'سلام، حال شما چطور است؟'
          : 'Where is the pharmacy?';
      try {
        final output = (await engine.translate(
          text: sourceText,
          sourceLang: sourceLang,
          targetLang: target,
        )).trim();
        final script = catalog.language(code)?.script ?? 'Latn';
        final ok = ScriptValidator.hasExpectedScript(script, output);
        results.add(
          LanguageTestResult(code: code, supported: ok, output: output),
        );
      } catch (_) {
        results.add(LanguageTestResult(code: code, supported: false));
      }
    }
    final report = ModelTestReport(
      modelId: model.id,
      kind: model.kind,
      countryCode: countryCode,
      testedAt: DateTime.now().toUtc(),
      results: results,
    );
    db.saveModelInstall(
      modelId: model.id,
      kind: model.kind,
      countryCode: countryCode,
      resultJson: jsonEncode(report.toJson()),
    );
    db.writeMeta(activeModelMetaKey, model.id);
    return report;
  }

  bool supportsLanguageByEngine(String languageCode) {
    final modelId = db.readMeta(activeModelMetaKey);
    if (modelId == null) return false;
    final model = manifest.models[modelId];
    return model?.supportsLanguage(languageCode) ?? false;
  }

  /// Phase-2 interface for model management. Phase 1 only exposes the data
  /// needed later; no extra model download flow is built yet.
  List<ModelUpgradeOption> optionsForLanguage(String languageCode) {
    final model = manifest.models[db.readMeta(activeModelMetaKey)];
    if (model != null && model.supportsLanguage(languageCode)) return const [];
    final options = <ModelUpgradeOption>[];
    for (final candidate in manifest.models.values) {
      if (candidate.supportsLanguage(languageCode)) {
        options.add(
          ModelUpgradeOption(
            kind: 'otherModel',
            modelId: candidate.id,
            sizeBytes: candidate.totalBytes,
            available: true,
          ),
        );
      }
    }
    if (manifest.phase2MadladAvailable) {
      options.add(
        ModelUpgradeOption(
          kind: 'fullModel',
          modelId: 'madlad400',
          sizeBytes: manifest.models['madlad400']?.totalBytes ?? 0,
          available: true,
        ),
      );
    }
    return options;
  }
}

/// Phase-2 model upgrade option (interface only in phase 1).
class ModelUpgradeOption {
  const ModelUpgradeOption({
    required this.kind,
    required this.modelId,
    required this.sizeBytes,
    required this.available,
  });

  final String kind;
  final String modelId;
  final int sizeBytes;
  final bool available;
}
