// ignore_for_file: prefer_initializing_formals
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// One CLDR language entry.
class LanguageInfo {
  const LanguageInfo({
    required this.code,
    required this.en,
    required this.fa,
    required this.native,
    required this.script,
    required this.rtl,
  });

  factory LanguageInfo.fromJson(Map<String, dynamic> json) => LanguageInfo(
    code: json['code'] as String,
    en: json['en'] as String,
    fa: json['fa'] as String,
    native: json['native'] as String,
    script: json['script'] as String,
    rtl: json['rtl'] as bool,
  );

  final String code;
  final String en;
  final String fa;
  final String native;
  final String script;
  final bool rtl;

  String nameFor(String uiLanguage) {
    switch (uiLanguage) {
      case 'fa':
        return fa;
      case 'en':
        return en;
      default:
        return native;
    }
  }
}

/// One country with its CLDR official languages.
class CountryInfo {
  const CountryInfo({
    required this.iso2,
    required this.en,
    required this.fa,
    required this.flag,
    required this.officialLanguages,
    required this.officialRule,
  });

  factory CountryInfo.fromJson(Map<String, dynamic> json) => CountryInfo(
    iso2: json['iso2'] as String,
    en: json['en'] as String,
    fa: json['fa'] as String,
    flag: json['flag'] as String? ?? '',
    officialLanguages: (json['officialLanguages'] as List<dynamic>? ?? [])
        .cast<String>(),
    officialRule: json['officialRule'] as String? ?? 'official',
  );

  final String iso2;
  final String en;
  final String fa;
  final String flag;
  final List<String> officialLanguages;
  final String officialRule;

  String nameFor(String uiLanguage) => uiLanguage == 'fa' ? fa : en;

  String get flagOrCode => flag.isEmpty ? iso2 : flag;
}

/// Bundled CLDR data (languages, countries and official languages).
class LanguageCatalog {
  LanguageCatalog({
    required this.languages,
    required this.countries,
    required Map<String, LanguageInfo> languageMap,
    required Map<String, CountryInfo> countryMap,
  }) : _languageMap = languageMap,
       _countryMap = countryMap;

  static const assetPath = 'assets/data/countries_languages.json';

  final List<LanguageInfo> languages;
  final List<CountryInfo> countries;
  final Map<String, LanguageInfo> _languageMap;
  final Map<String, CountryInfo> _countryMap;

  static Future<LanguageCatalog> loadFromAssets() async {
    final raw = await rootBundle.loadString(assetPath);
    return LanguageCatalog.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  factory LanguageCatalog.fromJson(Map<String, dynamic> json) {
    final languagesJson = json['languages'];
    final languageMap = <String, LanguageInfo>{};
    if (languagesJson is Map<String, dynamic>) {
      for (final entry in languagesJson.entries) {
        languageMap[entry.key] = LanguageInfo.fromJson(
          Map<String, dynamic>.from(entry.value as Map),
        );
      }
    } else if (languagesJson is List) {
      for (final item in languagesJson) {
        final info = LanguageInfo.fromJson(
          Map<String, dynamic>.from(item as Map),
        );
        languageMap[info.code] = info;
      }
    }
    final countries = <CountryInfo>[];
    for (final item in (json['countries'] as List<dynamic>? ?? const [])) {
      countries.add(CountryInfo.fromJson(Map<String, dynamic>.from(item as Map)));
    }
    final countryMap = {for (final c in countries) c.iso2: c};
    final languages = languageMap.values.toList()
      ..sort((a, b) => a.en.toLowerCase().compareTo(b.en.toLowerCase()));
    return LanguageCatalog(
      languages: languages,
      countries: countries,
      languageMap: languageMap,
      countryMap: countryMap,
    );
  }

  LanguageInfo? language(String code) => _languageMap[code];

  CountryInfo? country(String iso2) => _countryMap[iso2.toUpperCase()];

  List<LanguageInfo> officialLanguages(CountryInfo country) {
    return [
      for (final code in country.officialLanguages)
        if (_languageMap[code] != null) _languageMap[code]!,
    ];
  }

  List<LanguageInfo> searchLanguages(String query, String uiLanguage) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return languages;
    return languages.where((l) {
      return l.code.toLowerCase().contains(q) ||
          l.en.toLowerCase().contains(q) ||
          l.fa.toLowerCase().contains(q) ||
          l.native.toLowerCase().contains(q);
    }).toList();
  }

  List<CountryInfo> searchCountries(String query, String uiLanguage) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return countries;
    return countries.where((c) {
      return c.iso2.toLowerCase() == q ||
          c.iso2.toLowerCase().contains(q) ||
          c.en.toLowerCase().contains(q) ||
          c.fa.toLowerCase().contains(q);
    }).toList();
  }
}

/// CLDR language code to translation model language code aliases.
const Map<String, String> modelLanguageAliases = {
  'nb': 'no',
  'nn': 'no',
  'iw': 'he',
  'in': 'id',
  'ji': 'yi',
  'jw': 'jv',
  'mo': 'ro',
  'sh': 'sr',
  'fil': 'tl',
  'zh-hant': 'zh',
  'zh-hans': 'zh',
  'pt-br': 'pt',
  'pt-pt': 'pt',
  'sr-latn': 'sr',
  'az-arab': 'az',
  'ku': 'ku',
};

String modelCodeFor(String languageCode) {
  final normalized = languageCode.toLowerCase().replaceAll('_', '-');
  final direct = modelLanguageAliases[normalized];
  if (direct != null) return direct;
  return normalized.split('-').first;
}

class ModelFileSpec {
  const ModelFileSpec({
    required this.name,
    required this.role,
    required this.size,
    required this.sha256,
    required this.url,
    required this.installedAs,
    this.mirrors = const [],
  });

  factory ModelFileSpec.fromJson(Map<String, dynamic> json) => ModelFileSpec(
    name: json['name'] as String,
    role: json['role'] as String,
    size: (json['size'] as num).toInt(),
    sha256: json['sha256'] as String,
    url: json['url'] as String,
    installedAs: json['installedAs'] as String,
    mirrors: (json['mirrors'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .toList(),
  );

  final String name;
  final String role;
  final int size;
  final String sha256;
  final String url;
  final String installedAs;

  /// Fallback URLs tried in order when [url] fails with a network error.
  final List<String> mirrors;
}

class ModelSpec {
  const ModelSpec({
    required this.id,
    required this.name,
    required this.kind,
    required this.recommendedTier,
    required this.description,
    required this.totalBytes,
    required this.files,
    required this.languages,
    required this.source,
    required this.license,
    required this.conversionSource,
  });

  factory ModelSpec.fromJson(Map<String, dynamic> json) => ModelSpec(
    id: json['id'] as String,
    name: json['name'] as String,
    kind: json['kind'] as String,
    recommendedTier: json['recommendedTier'] as String,
    description: json['description'] as String? ?? '',
    totalBytes: (json['totalBytes'] as num).toInt(),
    files: [
      for (final f in (json['files'] as List<dynamic>))
        ModelFileSpec.fromJson(Map<String, dynamic>.from(f as Map)),
    ],
    languages: (json['languages'] as List<dynamic>).cast<String>().toSet(),
    source: json['source'] as String? ?? '',
    license: json['license'] as String? ?? '',
    conversionSource: json['conversionSource'] as String? ?? '',
  );

  final String id;
  final String name;
  final String kind;
  final String recommendedTier;
  final String description;
  final int totalBytes;
  final List<ModelFileSpec> files;
  final Set<String> languages;
  final String source;
  final String license;
  final String conversionSource;

  bool supportsLanguage(String languageCode) =>
      languages.contains(modelCodeFor(languageCode));

  int get totalMegabytes => (totalBytes / (1024 * 1024)).ceil();
}

class ModelManifest {
  const ModelManifest({
    required this.schemaVersion,
    required this.releaseTag,
    required this.models,
    required this.phase2MadladAvailable,
  });

  static const assetPath = 'assets/models/model_manifest.json';

  final int schemaVersion;
  final String releaseTag;
  final Map<String, ModelSpec> models;
  final bool phase2MadladAvailable;

  static Future<ModelManifest> loadFromAssets() async {
    final raw = await rootBundle.loadString(assetPath);
    return ModelManifest.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  factory ModelManifest.fromJson(Map<String, dynamic> json) {
    final modelsJson = json['models'] as Map<String, dynamic>;
    final models = <String, ModelSpec>{};
    for (final entry in modelsJson.entries) {
      final map = Map<String, dynamic>.from(entry.value as Map);
      map['id'] = entry.key;
      models[entry.key] = ModelSpec.fromJson(map);
    }
    final phase2 = json['phase2'] as Map<String, dynamic>? ?? const {};
    final madlad = phase2['madlad400'] as Map<String, dynamic>? ?? const {};
    return ModelManifest(
      schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? 1,
      releaseTag: json['releaseTag'] as String? ?? '',
      models: models,
      phase2MadladAvailable: madlad['available'] == true,
    );
  }
}

class LanguageTestResult {
  const LanguageTestResult({
    required this.code,
    required this.supported,
    this.output,
  });

  factory LanguageTestResult.fromJson(Map<String, dynamic> json) =>
      LanguageTestResult(
        code: json['code'] as String,
        supported: json['supported'] as bool,
        output: json['output'] as String?,
      );

  final String code;
  final bool supported;
  final String? output;

  Map<String, dynamic> toJson() => {
    'code': code,
    'supported': supported,
    'output': output,
  };
}

class ModelTestReport {
  const ModelTestReport({
    required this.modelId,
    required this.kind,
    required this.countryCode,
    required this.testedAt,
    required this.results,
  });

  factory ModelTestReport.fromJson(Map<String, dynamic> json) =>
      ModelTestReport(
        modelId: json['modelId'] as String,
        kind: json['kind'] as String,
        countryCode: json['countryCode'] as String?,
        testedAt:
            DateTime.tryParse(json['testedAt'] as String? ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
        results: [
          for (final r in (json['results'] as List<dynamic>? ?? const []))
            LanguageTestResult.fromJson(Map<String, dynamic>.from(r as Map)),
        ],
      );

  final String modelId;
  final String kind;
  final String? countryCode;
  final DateTime testedAt;
  final List<LanguageTestResult> results;

  bool get fullCoverage =>
      results.isNotEmpty && results.every((r) => r.supported);

  List<LanguageTestResult> get unsupported =>
      results.where((r) => !r.supported).toList();

  Map<String, dynamic> toJson() => {
    'modelId': modelId,
    'kind': kind,
    'countryCode': countryCode,
    'testedAt': testedAt.toUtc().toIso8601String(),
    'results': [for (final r in results) r.toJson()],
  };
}
