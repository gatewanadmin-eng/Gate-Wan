import 'package:gatewan/app/app_controller.dart';
import 'package:gatewan/core/format/local_formatting.dart';
import 'package:gatewan/core/i18n/app_text.dart';
import 'package:gatewan/core/i18n/generated/app_localizations.dart';
import 'package:gatewan/core/translation/model_download.dart';
import 'package:material_ui/material_ui.dart';

class ModelDownloadPage extends StatefulWidget {
  const ModelDownloadPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<ModelDownloadPage> createState() => _ModelDownloadPageState();
}

class _ModelDownloadPageState extends State<ModelDownloadPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.controller.prepareDownload();
    });
  }

  String _failureMessage(
    BuildContext context,
    DownloadFailure failure,
    AppLocalizations l10n,
    AppTextController t,
  ) {
    switch (failure.kind) {
      case 'diskSpace':
        return t.template(l10n.diskSpaceLow('{needed}'), {
          'needed': LocalFormatting.digits(
            '${failure.requiredMb ?? 0}',
            t.language,
          ),
        });
      case 'hash':
        return t.text(l10n.hashMismatch);
      case 'test':
        return t.template(l10n.modelTestFailed('{error}'), {
          'error': failure.detail ?? '',
        });
      default:
        return t.template(l10n.downloadFailed('{error}'), {
          'error': failure.detail ?? '',
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppTextScope.of(context).text(
            AppLocalizations.of(context).downloadTitle,
          ),
        ),
      ),
      body: AnimatedBuilder(
        animation: Listenable.merge([
          widget.controller,
          widget.controller.download,
          widget.controller.text,
        ]),
        builder: (context, _) {
          final t = AppTextScope.of(context);
          final l10n = AppLocalizations.of(context);
          final download = widget.controller.download;
          final recommendation = download.recommendation ??
              widget.controller.recommendation;
          if (recommendation == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(t.text(l10n.countryNotSelected)),
              ),
            );
          }
          final model = recommendation.model;
          final status = download.status;
          switch (status) {
            case DownloadStatus.idle:
            case DownloadStatus.checkingSpace:
              return const Center(child: CircularProgressIndicator());
            case DownloadStatus.needsConfirmation:
              return Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.text(l10n.downloadWarningTitle),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      t.template(l10n.downloadWarningBody('{model}', '{size}'), {
                        'model': model.name,
                        'size': LocalFormatting.megabytes(
                          model.totalBytes,
                          t.language,
                        ),
                      }),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      t.text(l10n.dataDeletionNotice, legal: true),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: Text(t.text(l10n.cancelButton)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: download.confirmAndStart,
                            child: Text(t.text(l10n.startDownload)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            case DownloadStatus.downloading:
            case DownloadStatus.paused:
              final files = model.files;
              final index = download.currentFileIndex;
              final currentName = files.isEmpty
                  ? ''
                  : files[index.clamp(0, files.length - 1)].name;
              final doneMb = LocalFormatting.megabytes(
                download.downloadedBytes,
                t.language,
              );
              final totalMb = LocalFormatting.megabytes(
                download.totalBytes,
                t.language,
              );
              final percent = (download.progress * 100).toStringAsFixed(0);
              return Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.template(l10n.downloadingFile('{index}', '{count}', '{name}'), {
                        'index': LocalFormatting.digits(
                          '${index + 1}',
                          t.language,
                        ),
                        'count': LocalFormatting.digits(
                          '${files.length}',
                          t.language,
                        ),
                        'name': currentName,
                      }),
                    ),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(value: download.progress),
                    const SizedBox(height: 8),
                    Text(
                      t.template(l10n.downloadedOfTotal('{done}', '{total}'), {
                        'done': doneMb,
                        'total': totalMb,
                      }),
                    ),
                    Text(t.template(l10n.percentLabel('{percent}'), {'percent': percent})),
                    if (download.speedBytesPerSecond != null &&
                        download.speedBytesPerSecond! > 0) ...[
                      Text(
                        t.template(l10n.speedLabel('{speed}'), {
                          'speed': LocalFormatting.megabytes(
                            download.speedBytesPerSecond!,
                            t.language,
                          ),
                        }),
                      ),
                    ],
                    if (download.eta != null && download.eta! > Duration.zero)
                      Text(
                        t.template(l10n.etaLabel('{eta}'), {
                          'eta': _formatEta(download.eta!, t, l10n),
                        }),
                      ),
                    if (download.hashRetrying) ...[
                      const SizedBox(height: 8),
                      Text(t.text(l10n.hashMismatch)),
                    ],
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: download.cancel,
                            child: Text(t.text(l10n.cancelButton)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: status == DownloadStatus.paused
                                ? download.resume
                                : download.pause,
                            child: Text(
                              status == DownloadStatus.paused
                                  ? t.text(l10n.resumeButton)
                                  : t.text(l10n.pauseButton),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            case DownloadStatus.verifying:
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 12),
                    Text(t.text(l10n.verifyingFiles)),
                  ],
                ),
              );
            case DownloadStatus.testing:
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 12),
                    Text(t.text(l10n.verifyingModel)),
                  ],
                ),
              );
            case DownloadStatus.installed:
              final report = download.report;
              final unsupported = report?.unsupported ?? const [];
              return Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.text(l10n.downloadComplete),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(t.text(l10n.modelInstalled)),
                    if (report != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        t.text(l10n.testResultsTitle),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      ...report.results.map((result) {
                        return ListTile(
                          dense: true,
                          leading: Icon(
                            result.supported
                                ? Icons.check_circle_rounded
                                : Icons.cancel_rounded,
                            color: result.supported
                                ? Colors.green
                                : Theme.of(context).colorScheme.error,
                          ),
                          title: Text(
                            widget.controller.catalog
                                    .language(result.code)
                                    ?.nameFor(t.language) ??
                                result.code,
                          ),
                          subtitle: Text(
                            result.supported
                                ? t.text(l10n.languageSupported)
                                : t.text(l10n.languageNotSupported),
                          ),
                        );
                      }),
                      const SizedBox(height: 8),
                      Text(
                        report.fullCoverage
                            ? t.text(l10n.fullCoverage)
                            :                         t.template(l10n.partialCoverage('{languages}'), {
                          'languages': unsupported
                              .map((r) => r.code)
                              .join(', '),
                        }),
                      ),
                      if (unsupported.isNotEmpty)
                        Text(t.text(l10n.unsupportedFallbackNotice)),
                    ],
                    const Spacer(),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(t.text(l10n.closeButton)),
                    ),
                  ],
                ),
              );
            case DownloadStatus.failed:
              final failure = download.failure;
              return Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.text(l10n.downloadFailed('')),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      failure == null
                          ? t.text(l10n.downloadFailed(''))
                          : _failureMessage(context, failure, l10n, t),
                    ),
                    if (failure?.kind == 'diskSpace') ...[
                      const SizedBox(height: 8),
                      Text(
                        t.template(l10n.diskSpaceLow('{needed}'), {
                          'needed': LocalFormatting.digits(
                            '${failure!.requiredMb ?? 0}',
                            t.language,
                          ),
                        }),
                      ),
                    ],
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: Text(t.text(l10n.cancelButton)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: download.retry,
                            child: Text(t.text(l10n.retryButton)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            case DownloadStatus.cancelled:
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(t.text(l10n.downloadCancelled)),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: download.retry,
                      child: Text(t.text(l10n.retryButton)),
                    ),
                  ],
                ),
              );
          }
        },
      ),
    );
  }

  String _formatEta(Duration eta, AppTextController t, AppLocalizations l10n) {
    if (eta.inMinutes >= 1) {
      return t.template(l10n.etaMinutes('{minutes}'), {
        'minutes': LocalFormatting.digits('${eta.inMinutes}', t.language),
      });
    }
    return t.template(l10n.etaSeconds('{seconds}'), {
      'seconds': LocalFormatting.digits('${eta.inSeconds}', t.language),
    });
  }
}
