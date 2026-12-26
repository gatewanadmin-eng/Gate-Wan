import 'dart:io';

/// Returns free bytes on the volume that holds [path], or null when unknown.
typedef FreeSpaceProvider = Future<int?> Function(String path);

/// Best-effort free disk space using the operating system tools.
/// Returns null when the value cannot be determined; callers must cope.
Future<int?> defaultFreeSpace(String path) async {
  try {
    if (Platform.isLinux || Platform.isMacOS) {
      final result = await Process.run('df', ['-k', path]);
      if (result.exitCode != 0) return null;
      final lines = (result.stdout as String)
          .trim()
          .split('\n')
          .where((l) => l.trim().isNotEmpty)
          .toList();
      if (lines.length < 2) return null;
      final cols = lines.last.trim().split(RegExp(r'\s+'));
      if (cols.length < 4) return null;
      final kb = int.tryParse(cols[3]);
      return kb == null ? null : kb * 1024;
    }
    if (Platform.isWindows) {
      final drive = path.length >= 2 && path[1] == ':' ? path.substring(0, 2) : 'C:';
      final result = await Process.run('powershell', [
        '-NoProfile',
        '-Command',
        "(Get-CimInstance Win32_LogicalDisk -Filter \"DeviceID='$drive'\").FreeSpace",
      ]);
      if (result.exitCode != 0) return null;
      return int.tryParse((result.stdout as String).trim());
    }
  } catch (_) {
    return null;
  }
  return null;
}

/// Returns available RAM bytes when it can be read, otherwise null.
Future<int?> detectAvailableRamBytes() async {
  try {
    if (Platform.isLinux) {
      final f = File('/proc/meminfo');
      if (!await f.exists()) return null;
      final text = await f.readAsString();
      final match = RegExp(r'^MemAvailable:\s+(\d+)\s+kB', multiLine: true).firstMatch(text);
      if (match == null) return null;
      return int.parse(match.group(1)!) * 1024;
    }
  } catch (_) {
    return null;
  }
  return null;
}
