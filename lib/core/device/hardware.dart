import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Graphics level chosen from the measured hardware.
enum GraphicsTier { low, medium, high }

class HardwareInfo {
  const HardwareInfo({
    required this.logicalCores,
    this.totalRamBytes,
    this.cpuModel,
    this.gpuName,
  });

  final int logicalCores;
  final int? totalRamBytes;
  final String? cpuModel;
  final String? gpuName;

  HardwareInfo copyWith({String? gpuName, String? cpuModel}) => HardwareInfo(
    logicalCores: logicalCores,
    totalRamBytes: totalRamBytes,
    cpuModel: cpuModel ?? this.cpuModel,
    gpuName: gpuName ?? this.gpuName,
  );
}

/// Picks the initial graphics level from real measurements.
GraphicsTier selectGraphicsTier(HardwareInfo info) {
  final gpu = info.gpuName?.toLowerCase() ?? '';
  final softwareGpu =
      gpu.contains('swiftshader') ||
      gpu.contains('llvmpipe') ||
      gpu.contains('software');
  const gib = 1024 * 1024 * 1024;
  final ram = info.totalRamBytes;
  if (softwareGpu || info.logicalCores <= 4 || (ram != null && ram <= 4 * gib)) {
    return GraphicsTier.low;
  }
  if (info.logicalCores >= 8 && (ram == null || ram >= 7 * gib + gib ~/ 2)) {
    return GraphicsTier.high;
  }
  return GraphicsTier.medium;
}

abstract interface class HardwareProbe {
  Future<HardwareInfo> read();
}

/// Reads CPU, core count, RAM and GPU from the running device.
///
/// On Android, iOS and macOS the GPU name comes from the native channel
/// `gatewan/device` (EGL / Metal). Linux reads `lspci` or sysfs and Windows
/// asks the video controller through PowerShell. Missing values stay null.
class PlatformHardwareProbe implements HardwareProbe {
  const PlatformHardwareProbe({this.channel = const MethodChannel('gatewan/device')});

  final MethodChannel channel;

  @override
  Future<HardwareInfo> read() async {
    final cores = Platform.numberOfProcessors;
    int? ram;
    String? cpu;
    try {
      if (Platform.isLinux || Platform.isAndroid) {
        ram = _procMemTotal();
        cpu = _procCpuModel();
      } else if (Platform.isMacOS || Platform.isIOS) {
        ram = _sysctlInt('hw.memsize');
        cpu = Platform.isMacOS
            ? _sysctlString('machdep.cpu.brand_string')
            : _sysctlString('hw.machine');
      } else if (Platform.isWindows) {
        ram = _windowsRam();
        cpu = Platform.environment['PROCESSOR_IDENTIFIER'];
      }
    } catch (_) {
      // Missing hardware details are acceptable; keep the real values we have.
    }
    String? gpu;
    try {
      final value = await channel.invokeMethod<String>('gpuInfo');
      if (value != null && value.trim().isNotEmpty) {
        gpu = value.trim();
      }
    } catch (_) {
      // Channel is absent on unsupported platforms; try OS tools below.
    }
    if (gpu == null) {
      try {
        if (Platform.isLinux) {
          gpu = await _linuxGpu();
        } else if (Platform.isWindows) {
          gpu = await _windowsGpu();
        }
      } catch (_) {}
    }
    return HardwareInfo(
      logicalCores: cores,
      totalRamBytes: ram,
      cpuModel: cpu,
      gpuName: gpu,
    );
  }

  int? _procMemTotal() {
    final file = File('/proc/meminfo');
    if (!file.existsSync()) return null;
    for (final line in file.readAsLinesSync()) {
      if (line.startsWith('MemTotal:')) {
        final parts = line.split(RegExp(r'\s+'));
        if (parts.length >= 2) {
          final kb = int.tryParse(parts[1]);
          if (kb != null) return kb * 1024;
        }
      }
    }
    return null;
  }

  String? _procCpuModel() {
    final file = File('/proc/cpuinfo');
    if (!file.existsSync()) return null;
    for (final line in file.readAsLinesSync()) {
      if (line.startsWith('model name') || line.startsWith('Hardware')) {
        final index = line.indexOf(':');
        if (index >= 0) {
          final value = line.substring(index + 1).trim();
          if (value.isNotEmpty) return value;
        }
      }
    }
    return null;
  }

  int? _sysctlInt(String name) {
    final lib = DynamicLibrary.process();
    final sysctl = lib.lookupFunction<
      Int32 Function(Pointer<Utf8>, Pointer<Void>, Pointer<IntPtr>, Pointer<Void>, IntPtr),
      int Function(Pointer<Utf8>, Pointer<Void>, Pointer<IntPtr>, Pointer<Void>, int)
    >('sysctlbyname');
    final cName = name.toNativeUtf8();
    final size = calloc<IntPtr>();
    try {
      if (sysctl(cName, nullptr, size, nullptr, 0) != 0) return null;
      if (size.value == 4) {
        final value = calloc<Uint32>();
        try {
          if (sysctl(cName, value.cast(), size, nullptr, 0) != 0) return null;
          return value.value;
        } finally {
          calloc.free(value);
        }
      }
      final value = calloc<Uint64>();
      try {
        if (sysctl(cName, value.cast(), size, nullptr, 0) != 0) return null;
        return value.value;
      } finally {
        calloc.free(value);
      }
    } finally {
      calloc.free(cName);
      calloc.free(size);
    }
  }

  String? _sysctlString(String name) {
    final lib = DynamicLibrary.process();
    final sysctl = lib.lookupFunction<
      Int32 Function(Pointer<Utf8>, Pointer<Void>, Pointer<IntPtr>, Pointer<Void>, IntPtr),
      int Function(Pointer<Utf8>, Pointer<Void>, Pointer<IntPtr>, Pointer<Void>, int)
    >('sysctlbyname');
    final cName = name.toNativeUtf8();
    final size = calloc<IntPtr>();
    try {
      if (sysctl(cName, nullptr, size, nullptr, 0) != 0) return null;
      final value = calloc<Uint8>(size.value);
      try {
        if (sysctl(cName, value.cast(), size, nullptr, 0) != 0) return null;
        return value.cast<Utf8>().toDartString(length: size.value - 1);
      } finally {
        calloc.free(value);
      }
    } finally {
      calloc.free(cName);
      calloc.free(size);
    }
  }

  int? _windowsRam() {
    final kernel32 = DynamicLibrary.open('kernel32.dll');
    final globalMemoryStatus = kernel32.lookupFunction<
      Int32 Function(Pointer<_MemoryStatusEx>),
      int Function(Pointer<_MemoryStatusEx>)
    >('GlobalMemoryStatusEx');
    final status = calloc<_MemoryStatusEx>();
    try {
      status.ref.dwLength = sizeOf<_MemoryStatusEx>();
      if (globalMemoryStatus(status) == 0) return null;
      return status.ref.ullTotalPhys;
    } finally {
      calloc.free(status);
    }
  }

  Future<String?> _linuxGpu() async {
    final lspci = await Process.run('lspci', []);
    if (lspci.exitCode == 0) {
      final text = lspci.stdout.toString();
      for (final line in text.split('\n')) {
        if (line.contains('VGA compatible controller') ||
            line.contains('3D controller')) {
          final index = line.indexOf(':');
          final rest = index >= 0 ? line.substring(index + 1).trim() : line;
          if (rest.isNotEmpty) return rest;
        }
      }
    }
    final drm = Directory('/sys/class/drm');
    if (drm.existsSync()) {
      for (final entry in drm.listSync()) {
        final uevent = File('${entry.path}/device/uevent');
        if (!uevent.existsSync()) continue;
        for (final line in uevent.readAsLinesSync()) {
          if (line.startsWith('DRIVER=')) {
            final vendor = line.substring('DRIVER='.length).trim();
            if (vendor.isNotEmpty && vendor != 'simple-framebuffer') {
              return vendor;
            }
          }
        }
      }
    }
    return null;
  }

  Future<String?> _windowsGpu() async {
    final result = await Process.run('powershell', [
      '-NoProfile',
      '-NonInteractive',
      '-Command',
      r'(Get-CimInstance Win32_VideoController | Select-Object -First 1 -ExpandProperty Name)',
    ]).timeout(const Duration(seconds: 6));
    if (result.exitCode != 0) return null;
    final value = result.stdout.toString().trim();
    return value.isEmpty ? null : value;
  }
}

final class _MemoryStatusEx extends Struct {
  @Uint32()
  external int dwLength;

  @Uint32()
  external int dwMemoryLoad;

  @Uint64()
  external int ullTotalPhys;

  @Uint64()
  external int ullAvailPhys;

  @Uint64()
  external int ullTotalPageFile;

  @Uint64()
  external int ullAvailPageFile;

  @Uint64()
  external int ullTotalVirtual;

  @Uint64()
  external int ullAvailVirtual;

  @Uint64()
  external int ullAvailExtendedVirtual;
}

/// Lowers the graphics level automatically when frames drop.
class GraphicsQualityController extends ChangeNotifier {
  GraphicsQualityController({
    required GraphicsTier initialTier,
    this.windowSize = 30,
    this.averageThreshold = const Duration(milliseconds: 22),
    this.jankyThreshold = const Duration(milliseconds: 25),
    this.jankyRatioLimit = 0.3,
  }) : _tier = initialTier;

  final int windowSize;
  final Duration averageThreshold;
  final Duration jankyThreshold;
  final double jankyRatioLimit;
  final List<Duration> _frames = [];
  GraphicsTier _tier;

  GraphicsTier get tier => _tier;

  /// Records the total duration of one presented frame.
  /// Returns true when the tier was lowered.
  bool recordFrame(Duration duration) {
    _frames.add(duration);
    if (_frames.length < windowSize) return false;
    final totalMicros = _frames.fold<int>(0, (sum, f) => sum + f.inMicroseconds);
    final average = totalMicros / _frames.length;
    final janky = _frames.where((f) => f > jankyThreshold).length / _frames.length;
    _frames.clear();
    if (average <= averageThreshold.inMicroseconds && janky <= jankyRatioLimit) {
      return false;
    }
    return lowerTier();
  }

  bool lowerTier() {
    final next = switch (_tier) {
      GraphicsTier.high => GraphicsTier.medium,
      GraphicsTier.medium => GraphicsTier.low,
      GraphicsTier.low => GraphicsTier.low,
    };
    if (next == _tier) return false;
    _tier = next;
    notifyListeners();
    return true;
  }
}
