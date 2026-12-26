import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:ffi/ffi.dart';

import 'disk_space.dart';
import 'translation_exception.dart';

typedef _LoadNative = Pointer<Void> Function(Pointer<Utf8>, Pointer<Utf8>, IntPtr);
typedef _LoadDart = Pointer<Void> Function(Pointer<Utf8>, Pointer<Utf8>, int);
typedef _TranslateNative = Int32 Function(
    Pointer<Void>, Pointer<Utf8>, Uint32, Pointer<Utf8>, IntPtr);
typedef _TranslateDart = int Function(Pointer<Void>, Pointer<Utf8>, int, Pointer<Utf8>, int);
typedef _CancelNative = Void Function(Pointer<Void>);
typedef _CancelDart = void Function(Pointer<Void>);
typedef _FreeNative = Void Function(Pointer<Void>);
typedef _FreeDart = void Function(Pointer<Void>);

class _Bindings {
  _Bindings(DynamicLibrary lib)
      : load = lib.lookupFunction<_LoadNative, _LoadDart>('gw_engine_load'),
        translate = lib.lookupFunction<_TranslateNative, _TranslateDart>('gw_engine_translate'),
        cancel = lib.lookupFunction<_CancelNative, _CancelDart>('gw_engine_cancel'),
        free = lib.lookupFunction<_FreeNative, _FreeDart>('gw_engine_free');

  final _LoadDart load;
  final _TranslateDart translate;
  final _CancelDart cancel;
  final _FreeDart free;
}

/// Opens the Rust translation library for the current platform.
///
/// Set `GATEWAN_TRANSLATE_LIB` to point at a specific file (used by tests).
DynamicLibrary openTranslateLibrary() {
  final env = Platform.environment['GATEWAN_TRANSLATE_LIB'];
  if (env != null && env.isNotEmpty) return DynamicLibrary.open(env);
  if (Platform.isLinux || Platform.isAndroid) {
    if (Platform.isLinux) {
      for (final rel in [
        'rust/target/release/libgatewan_translate.so',
        'rust/target/debug/libgatewan_translate.so',
      ]) {
        if (File(rel).existsSync()) return DynamicLibrary.open(rel);
      }
    }
    return DynamicLibrary.open('libgatewan_translate.so');
  }
  if (Platform.isWindows) return DynamicLibrary.open('gatewan_translate.dll');
  if (Platform.isMacOS) {
    try {
      return DynamicLibrary.open('libgatewan_translate.dylib');
    } catch (_) {
      return DynamicLibrary.process();
    }
  }
  if (Platform.isIOS) return DynamicLibrary.process();
  throw UnsupportedError('No translation library for ${Platform.operatingSystem}');
}

const int _outBufferSize = 256 * 1024;
const int _errBufferSize = 4096;

void _workerEntry(SendPort mainPort) {
  final receive = ReceivePort();
  mainPort.send(receive.sendPort);
  _Bindings? bindings;
  int handle = 0;

  receive.listen((message) {
    final items = message as List<Object?>;
    final id = items[0] as int;
    final op = items[1] as String;
    try {
      switch (op) {
        case 'load':
          bindings ??= _Bindings(openTranslateLibrary());
          final dirPtr = (items[2] as String).toNativeUtf8();
          final errPtr = calloc<Uint8>(_errBufferSize);
          try {
            final engine = bindings!.load(dirPtr, errPtr.cast<Utf8>(), _errBufferSize);
            if (engine == nullptr) {
              final message = errPtr.cast<Utf8>().toDartString();
              mainPort.send([id, 'err', message, -4]);
            } else {
              handle = engine.address;
              mainPort.send([id, 'ok', handle]);
            }
          } finally {
            calloc.free(dirPtr);
            calloc.free(errPtr);
          }
        case 'translate':
          final textPtr = (items[2] as String).toNativeUtf8();
          final maxTokens = items[3] as int;
          final outPtr = calloc<Uint8>(_outBufferSize);
          try {
            final code = bindings!.translate(
              Pointer.fromAddress(handle),
              textPtr,
              maxTokens,
              outPtr.cast<Utf8>(),
              _outBufferSize,
            );
            final out = outPtr.cast<Utf8>().toDartString();
            if (code == 0) {
              mainPort.send([id, 'ok', out]);
            } else {
              mainPort.send([id, 'err', out, code]);
            }
          } finally {
            calloc.free(textPtr);
            calloc.free(outPtr);
          }
        case 'dispose':
          if (bindings != null && handle != 0) {
            bindings!.free(Pointer.fromAddress(handle));
          }
          handle = 0;
          mainPort.send([id, 'ok', true]);
      }
    } catch (e) {
      mainPort.send([id, 'err', e.toString(), -1]);
    }
  });
}

/// Runs the Rust engine in a separate isolate so that translation never blocks
/// the UI thread. Cancellation is sent directly to the native engine.
class NativeTranslationEngine {
  Isolate? _isolate;
  SendPort? _commands;
  ReceivePort? _responses;
  final Map<int, Completer<Object?>> _pending = {};
  int _nextId = 0;
  int _handle = 0;
  _Bindings? _cancelBindings;
  bool _disposed = false;

  /// Minimum RAM we want before loading the model (best effort check).
  static const int minFreeRamBytes = 1200 * 1024 * 1024;

  Future<void> _ensureWorker() async {
    if (_commands != null) return;
    _responses = ReceivePort();
    final ready = Completer<SendPort>();
    _responses!.listen((message) {
      if (message is SendPort) {
        ready.complete(message);
        return;
      }
      final items = message as List<Object?>;
      final id = items[0] as int;
      final completer = _pending.remove(id);
      if (completer == null || completer.isCompleted) return;
      if (items[1] == 'ok') {
        completer.complete(items[2]);
      } else {
        completer.completeError(_NativeError(
          items[2] as String? ?? 'unknown error',
          items.length > 3 ? items[3] as int : -1,
        ));
      }
    });
    _isolate = await Isolate.spawn(
      _workerEntry,
      _responses!.sendPort,
      errorsAreFatal: false,
    );
    _commands = await ready.future;
  }

  Future<Object?> _send(String op, [List<Object?> args = const []]) async {
    if (_disposed) {
      throw TranslationException(TranslationErrorKind.engineUnavailable);
    }
    await _ensureWorker();
    final id = _nextId++;
    final completer = Completer<Object?>();
    _pending[id] = completer;
    _commands!.send([id, op, ...args]);
    return completer.future;
  }

  /// Loads a model folder. Throws [TranslationException] with a clear kind.
  Future<void> load(String modelDir) async {
    final freeRam = await detectAvailableRamBytes();
    if (freeRam != null && freeRam < minFreeRamBytes) {
      throw TranslationException(
        TranslationErrorKind.lowRam,
        detail: 'free RAM ${(freeRam / (1024 * 1024)).round()} MB',
      );
    }
    try {
      final result = await _send('load', [modelDir]);
      _handle = result as int;
    } on _NativeError catch (e) {
      final lower = e.message.toLowerCase();
      if (lower.contains('memory') || lower.contains('alloc') || lower.contains('oom')) {
        throw TranslationException(TranslationErrorKind.lowRam, detail: e.message);
      }
      throw TranslationException(
        TranslationErrorKind.engineUnavailable,
        detail: e.message,
      );
    }
  }

  /// Translates [text]; throws [TranslationException] on failure or cancel.
  Future<String> translate(String text, {int maxNewTokens = 256}) async {
    if (_handle == 0) {
      throw TranslationException(TranslationErrorKind.modelMissing);
    }
    try {
      final result = await _send('translate', [text, maxNewTokens]);
      return result as String;
    } on _NativeError catch (e) {
      if (e.code == -3) {
        throw TranslationException(TranslationErrorKind.cancelled);
      }
      if (e.code == -4) {
        throw TranslationException(TranslationErrorKind.modelMissing, detail: e.message);
      }
      throw TranslationException(TranslationErrorKind.translateFailed, detail: e.message);
    }
  }

  /// Asks a running translation to stop at the next token.
  void cancel() {
    if (_handle == 0) return;
    try {
      _cancelBindings ??= _Bindings(openTranslateLibrary());
      _cancelBindings!.cancel(Pointer.fromAddress(_handle));
    } catch (_) {
      // Cancellation is best effort if the library cannot be opened here.
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    try {
      if (_commands != null && _handle != 0) {
        await _send('dispose').timeout(const Duration(seconds: 5));
      }
    } catch (_) {
      // Ignore shutdown errors.
    }
    _isolate?.kill(priority: Isolate.immediate);
    _responses?.close();
    _commands = null;
    _isolate = null;
    _handle = 0;
    for (final c in _pending.values) {
      if (!c.isCompleted) {
        c.completeError(TranslationException(TranslationErrorKind.cancelled));
      }
    }
    _pending.clear();
  }
}

class _NativeError implements Exception {
  _NativeError(this.message, this.code);
  final String message;
  final int code;

  @override
  String toString() => 'NativeError($code): $message';
}
