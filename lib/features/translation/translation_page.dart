import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/translate/cancellation.dart';
import '../../core/translate/model_manager.dart';
import '../../core/translate/native_engine.dart';
import '../../core/translate/translation_exception.dart';
import '../../l10n/gen/app_localizations.dart';

class TranslationPage extends StatefulWidget {
  const TranslationPage({super.key, this.catalog, this.modelManager, this.engine});

  /// Injectable for tests; production builds resolve them lazily.
  final ModelCatalog? catalog;
  final ModelManager? modelManager;
  final NativeTranslationEngine? engine;

  @override
  State<TranslationPage> createState() => _TranslationPageState();
}

class _TranslationPageState extends State<TranslationPage> {
  final TextEditingController _input = TextEditingController();

  ModelCatalog? _catalog;
  ModelManager? _manager;
  NativeTranslationEngine? _engine;
  bool _ownsEngine = false;
  TranslationModelSpec? _model;

  bool _installed = false;
  bool _loadingMeta = true;
  bool _downloading = false;
  bool _translating = false;
  bool _engineLoaded = false;
  int _received = 0;
  int _total = 0;
  CancellationToken? _downloadToken;
  String? _result;
  TranslationException? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      _engine = widget.engine ?? NativeTranslationEngine();
      _ownsEngine = widget.engine == null;
      _catalog = widget.catalog ?? await ModelCatalog.load();
      if (widget.modelManager != null) {
        _manager = widget.modelManager;
      } else {
        final support = await getApplicationSupportDirectory();
        _manager = ModelManager(
          modelsRoot: Directory('${support.path}/translation_models'),
        );
      }
      _model = _catalog!.models.isEmpty ? null : _catalog!.models.first;
      if (_model != null) {
        _installed = await _manager!.isInstalled(_model!);
      }
    } catch (e) {
      _error = TranslationException(TranslationErrorKind.translateFailed, detail: e.toString());
    }
    if (mounted) {
      setState(() => _loadingMeta = false);
    }
  }

  @override
  void dispose() {
    _downloadToken?.cancel();
    _input.dispose();
    if (_ownsEngine) {
      unawaited(_engine?.dispose());
    }
    super.dispose();
  }

  String _errorText(AppLocalizations l10n, TranslationException e) {
    switch (e.kind) {
      case TranslationErrorKind.noInternet:
        return l10n.errNoInternet;
      case TranslationErrorKind.noSpace:
        return l10n.errNoSpace(e.neededMb ?? 0, e.availableMb ?? 0);
      case TranslationErrorKind.checksum:
        return l10n.errChecksum;
      case TranslationErrorKind.modelMissing:
        return l10n.errModelMissing;
      case TranslationErrorKind.unsupportedLanguage:
        return l10n.errUnsupportedLanguage;
      case TranslationErrorKind.engineUnavailable:
        return l10n.errEngineUnavailable;
      case TranslationErrorKind.lowRam:
        return l10n.errRamLow;
      case TranslationErrorKind.cancelled:
        return l10n.errCancelled;
      case TranslationErrorKind.downloadFailed:
        return l10n.errDownloadFailed(e.detail ?? '');
      case TranslationErrorKind.translateFailed:
        return l10n.errTranslateFailed(e.detail ?? '');
    }
  }

  Future<void> _startDownload() async {
    final model = _model;
    final manager = _manager;
    if (model == null || manager == null) return;
    final token = CancellationToken();
    setState(() {
      _downloading = true;
      _downloadToken = token;
      _error = null;
      _received = 0;
      _total = model.totalBytes;
    });
    try {
      await manager.download(
        model,
        cancel: token,
        onProgress: (received, total) {
          if (mounted) {
            setState(() {
              _received = received;
              _total = total;
            });
          }
        },
      );
      final ok = await manager.isInstalled(model);
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _installed = ok;
        if (!ok) {
          _error = TranslationException(TranslationErrorKind.downloadFailed,
              detail: 'model files incomplete');
        }
      });
    } on TranslationException catch (e) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _error = e;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _error = TranslationException(TranslationErrorKind.downloadFailed, detail: e.toString());
      });
    }
  }

  void _cancelDownload() {
    _downloadToken?.cancel();
  }

  Future<void> _deleteModel() async {
    final model = _model;
    final manager = _manager;
    if (model == null || manager == null) return;
    await manager.delete(model);
    if (!mounted) return;
    setState(() {
      _installed = false;
      _error = null;
      _result = null;
      _engineLoaded = false;
    });
  }

  Future<void> _translate() async {
    final l10n = AppLocalizations.of(context);
    final model = _model;
    final manager = _manager;
    final engine = _engine;
    if (model == null || manager == null || engine == null) return;
    final text = _input.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _error = null;
      _result = null;
    });
    if (!_installed || !await manager.isInstalled(model)) {
      if (!mounted) return;
      setState(() {
        _installed = false;
        _error = TranslationException(TranslationErrorKind.modelMissing);
      });
      return;
    }
    setState(() => _translating = true);
    try {
      if (!_engineLoaded) {
        final dir = await manager.modelDir(model);
        await engine.load(dir.path);
        _engineLoaded = true;
      }
      final result = await engine.translate(text);
      if (!mounted) return;
      setState(() {
        _translating = false;
        _result = result;
      });
    } on TranslationException catch (e) {
      if (!mounted) return;
      setState(() {
        _translating = false;
        _error = e;
      });
      if (e.kind == TranslationErrorKind.engineUnavailable) {
        // Avoid showing a generic message without any detail in the console.
        debugPrint('translation engine error: ${e.detail}');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _translating = false;
        _error = TranslationException(TranslationErrorKind.translateFailed,
            detail: e.toString());
      });
    }
    // Keep lint quiet about unused local in release builds.
    assert(l10n.slogan.isNotEmpty);
  }

  void _cancelTranslate() {
    _engine?.cancel();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final model = _model;
    final percent = _total <= 0 ? 0 : ((_received * 100) / _total).clamp(0, 100).round();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.translationTitle)),
      body: _loadingMeta
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(l10n.aboutTranslation, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.modelSectionTitle,
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        if (model == null)
                          Text(l10n.errUnsupportedLanguage)
                        else ...[
                          Text(model.title),
                          Text(
                            '${(model.totalBytes / (1024 * 1024)).toStringAsFixed(0)} MB',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 8),
                          Text(_installed ? l10n.modelDownloaded : l10n.modelNotDownloaded),
                          if (_downloading) ...[
                            const SizedBox(height: 8),
                            LinearProgressIndicator(value: percent / 100),
                            const SizedBox(height: 4),
                            Text(l10n.downloadingProgress(percent)),
                          ],
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: [
                              if (!_installed && !_downloading)
                                ElevatedButton(
                                  onPressed: _startDownload,
                                  child: Text(l10n.download),
                                ),
                              if (_downloading)
                                OutlinedButton(
                                  onPressed: _cancelDownload,
                                  child: Text(l10n.cancel),
                                ),
                              if (_installed && !_downloading)
                                OutlinedButton(
                                  onPressed: _deleteModel,
                                  child: Text(l10n.deleteModel),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: Theme.of(context).colorScheme.errorContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(_errorText(l10n, _error!)),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                TextField(
                  controller: _input,
                  enabled: !_translating,
                  decoration: InputDecoration(
                    labelText: l10n.translationInputLabel,
                    hintText: l10n.translationInputHint,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: _translating ? null : _translate,
                      icon: const Icon(Icons.translate),
                      label: Text(l10n.translateButton),
                    ),
                    const SizedBox(width: 12),
                    if (_translating) ...[
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 8),
                      Text(l10n.translating),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: _cancelTranslate,
                        child: Text(l10n.cancel),
                      ),
                    ],
                  ],
                ),
                if (_result != null) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.resultLabel,
                              style: Theme.of(context).textTheme.titleSmall),
                          const SizedBox(height: 8),
                          SelectableText(_result!),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}
