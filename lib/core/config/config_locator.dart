import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Menentukan path konfigurasi yang dibaca dan ditulis kiosk.
class ConfigLocator {
  ConfigLocator({
    this.explicitPath,
    Directory? userDirectory,
    Directory? executableDirectory,
    String? workingDirectory,
    bool Function(String path)? exists,
  }) : _userDirectory = userDirectory,
       _executableDirectory = executableDirectory,
       _workingDirectory = workingDirectory,
       _exists = exists ?? ((String path) => File(path).existsSync());

  final String? explicitPath;
  final Directory? _userDirectory;
  final Directory? _executableDirectory;
  final String? _workingDirectory;
  final bool Function(String path) _exists;

  static const userFileName = 'kiosk_config.json';

  Future<String> resolveReadPath() async {
    final explicit = explicitPath?.trim();
    if (explicit != null && explicit.isNotEmpty) {
      return explicit;
    }
    final userPath = await userConfigPath();
    if (_exists(userPath)) {
      return userPath;
    }
    return _legacyPath();
  }

  Future<String> resolveWritePath() async {
    final explicit = explicitPath?.trim();
    if (explicit != null && explicit.isNotEmpty) {
      return explicit;
    }
    return userConfigPath();
  }

  Future<String> userConfigPath() async {
    final directory = _userDirectory ?? await _defaultUserDirectory();
    await directory.create(recursive: true);
    return p.join(directory.path, 'AREA31 Kiosk', userFileName);
  }

  Future<Directory> _defaultUserDirectory() async {
    if (Platform.isWindows) {
      final local = Platform.environment['LOCALAPPDATA'];
      if (local != null && local.isNotEmpty) {
        return Directory(local);
      }
    }
    return getApplicationSupportDirectory();
  }

  String _legacyPath() {
    final working = p.join(
      _workingDirectory ?? Directory.current.path,
      'config',
      userFileName,
    );
    if (_exists(working)) {
      return working;
    }
    final exeDir =
        _executableDirectory ?? File(Platform.resolvedExecutable).parent;
    return p.join(exeDir.path, 'config', userFileName);
  }
}
