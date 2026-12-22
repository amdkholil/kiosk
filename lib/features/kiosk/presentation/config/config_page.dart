import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/config/config_store.dart';
import '../../../../core/logging/log_file_opener.dart';
import '../../../../core/ui/canvas/kiosk_canvas.dart';
import '../../../../core/ui/theme/kiosk_theme.dart';
import '../../../../core/ui/theme/design_tokens.dart';
import '../../../../core/ui/widgets/kiosk_card.dart';
import '../../../updater/data/github_releases_client.dart';
import '../../../updater/data/updater_service.dart';
import '../../../updater/domain/update_status.dart';

class ConfigPage extends StatefulWidget {
  const ConfigPage({
    super.key,
    required this.store,
    required this.initialConfig,
    required this.onClose,
    required this.onRestart,
    this.updater,
    this.onOpenLog,
  });

  final ConfigStore store;
  final AppConfig initialConfig;
  final VoidCallback onClose;
  final Future<void> Function() onRestart;

  /// Null = section update disembunyikan (mis. test).
  final UpdaterService? updater;

  /// Aksi buka file log; dapat diinjeksi untuk test.
  final Future<void> Function()? onOpenLog;

  @override
  State<ConfigPage> createState() => _ConfigPageState();
}

class _ConfigPageState extends State<ConfigPage> {
  static const _basicFields = <String, String>{
    'crm_base_url': 'CRM Base URL',
    'username': 'Username',
    'password': 'Password',
    'scanner_port': 'Scanner Port',
    'scanner_baud_rate': 'Scanner Baud Rate',
    'camera_index': 'Camera Index',
    'camera_width': 'Camera Width',
    'camera_height': 'Camera Height',
    'idle_timeout_ms': 'Idle Timeout (ms)',
  };

  static const _basicSwitches = <String, String>{
    'fullscreen': 'Fullscreen',
    'manual_entry_enabled': 'Manual / HID input',
    'manual_entry_visible': 'Show visible input (debug)',
    'face_landmark_labels': 'Show face landmark labels (debug)',
    'face_overlay_enabled': 'Show live face overlay',
    'title_bar_visible': 'Show title bar',
  };

  late final Map<String, TextEditingController> _controllers;
  late final Map<String, bool> _switches;
  bool _passwordVisible = false;
  bool _saving = false;
  bool _saved = false;
  String? _error;
  UpdateState _update = const UpdateState();
  int _lastProgressPercent = -1;

  @override
  void initState() {
    super.initState();
    final config = widget.initialConfig;
    _controllers = <String, TextEditingController>{
      'crm_base_url': TextEditingController(text: config.crmBaseUrl.toString()),
      'username': TextEditingController(text: config.username ?? ''),
      'password': TextEditingController(text: config.password ?? ''),
      'scanner_port': TextEditingController(text: config.scannerPort ?? ''),
      'scanner_baud_rate': TextEditingController(
        text: config.scannerBaudRate.toString(),
      ),
      'camera_index': TextEditingController(
        text: config.cameraIndex.toString(),
      ),
      'camera_width': TextEditingController(
        text: config.cameraWidth.toString(),
      ),
      'camera_height': TextEditingController(
        text: config.cameraHeight.toString(),
      ),
      'idle_timeout_ms': TextEditingController(
        text: config.idleTimeout.inMilliseconds.toString(),
      ),
    };
    _switches = <String, bool>{
      'fullscreen': config.fullscreen,
      'manual_entry_enabled': config.manualEntryEnabled,
      'manual_entry_visible': config.manualEntryVisible,
      'face_landmark_labels': config.faceLandmarkLabels,
      'face_overlay_enabled': config.faceOverlayEnabled,
      'title_bar_visible': config.titleBarVisible,
    };
    unawaited(_loadAppVersion());
  }

  Future<void> _loadAppVersion() async {
    final updater = widget.updater;
    if (updater == null) {
      return;
    }
    final current = await updater.currentVersion();
    if (!mounted) {
      return;
    }
    setState(() => _update = _update.copyWith(current: current));
  }

  bool get _updateBusy =>
      _update.phase == UpdatePhase.checking ||
      _update.phase == UpdatePhase.downloading ||
      _update.phase == UpdatePhase.verifying;

  Future<void> _checkUpdate() async {
    final updater = widget.updater;
    if (updater == null || !_update.canCheck || _updateBusy) {
      return;
    }
    final current = _update.current;
    if (current == null) {
      setState(
        () => _update = _update.copyWith(
          phase: UpdatePhase.failed,
          message: 'Versi aplikasi tidak terbaca.',
        ),
      );
      return;
    }
    setState(
      () => _update = _update.copyWith(
        phase: UpdatePhase.checking,
        message: null,
      ),
    );
    try {
      final release = await updater.checkForUpdate(current);
      if (!mounted) {
        return;
      }
      setState(
        () => _update = _update.copyWith(
          phase: release == null ? UpdatePhase.upToDate : UpdatePhase.available,
          release: release,
          message: release == null
              ? 'Sudah versi terbaru ($current).'
              : null,
        ),
      );
    } on UpdateException catch (error) {
      if (mounted) {
        setState(
          () => _update = _update.copyWith(
            phase: UpdatePhase.failed,
            message: error.message,
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _update = _update.copyWith(
            phase: UpdatePhase.failed,
            message: 'Gagal memeriksa update: $error',
          ),
        );
      }
    }
  }

  Future<void> _downloadAndInstall() async {
    final updater = widget.updater;
    final release = _update.release;
    if (updater == null ||
        release == null ||
        !_update.canInstall ||
        _updateBusy) {
      return;
    }
    _lastProgressPercent = -1;
    setState(
      () => _update = _update.copyWith(phase: UpdatePhase.downloading, progress: 0),
    );
    try {
      final file = await updater.downloadRelease(
        release,
        onProgress: (received, total) {
          if (!mounted || total <= 0) {
            return;
          }
          final percent = (received * 100 ~/ total).clamp(0, 100);
          if (percent != _lastProgressPercent) {
            _lastProgressPercent = percent;
            setState(
              () => _update = _update.copyWith(progress: percent / 100),
            );
          }
        },
      );
      if (!mounted) {
        return;
      }
      setState(() => _update = _update.copyWith(phase: UpdatePhase.verifying));
      final ok = await updater.verifyRelease(release, file);
      if (!mounted) {
        return;
      }
      if (!ok) {
        // Best-effort: jangan blokir umpan balik UI menunggu filesystem.
        unawaited(file.delete().then<void>((_) {}, onError: (_) {}));
        setState(
          () => _update = _update.copyWith(
            phase: UpdatePhase.failed,
            message: 'Checksum tidak cocok, file dibuang.',
          ),
        );
        return;
      }
      setState(() => _update = _update.copyWith(phase: UpdatePhase.ready));
      await updater.installRelease(file);
    } on UpdateException catch (error) {
      if (mounted) {
        setState(
          () => _update = _update.copyWith(
            phase: UpdatePhase.failed,
            message: error.message,
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _update = _update.copyWith(
            phase: UpdatePhase.failed,
            message: 'Gagal mengunduh update: $error',
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Map<String, dynamic> _patch() {
    final patch = <String, dynamic>{
      for (final entry in _controllers.entries)
        entry.key: _value(entry.value.text),
      ..._switches,
    };
    return patch;
  }

  Object _value(String text) {
    final trimmed = text.trim();
    final number = num.tryParse(trimmed);
    return number ?? trimmed;
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
      _saved = false;
    });
    try {
      await widget.store.save(_patch());
      if (!mounted) {
        return;
      }
      setState(() {
        _saved = true;
      });
    } on ConfigException catch (error) {
      if (mounted) {
        setState(() => _error = error.message);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Gagal menyimpan: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _restart() async {
    if (!_saved) {
      return;
    }
    await widget.onRestart();
  }

  Future<void> _openLog() async {
    try {
      await (widget.onOpenLog ?? openLatestLog)();
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Gagal membuka file log: $error');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KioskTheme.of(context).background,
      body: SafeArea(
        child:
       Center(child:
        Container(
          padding: const EdgeInsets.all(KioskSpacing.page),
          width: 500,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'KONFIGURASI KIOSK',
                    style: KioskText.style(
                      size: 14,
                      color: KioskTheme.of(context).amber,
                      weight: FontWeight.bold,
                    ).copyWith(letterSpacing: 1),
                  ),
                  OutlinedButton(
                    onPressed: widget.onClose,
                    child: Text("Kembali"),
                  )
                ],
              ),
              const SizedBox(height: KioskSpacing.lg),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _section(
                        'Basic',
                        children: <Widget>[
                          for (final entry in _basicFields.entries)
                            _field(
                              entry.key,
                              entry.value,
                              obscure:
                                  entry.key == 'password' && !_passwordVisible,
                              suffix: entry.key == 'password'
                                  ? _revealButton()
                                  : null,
                            ),
                          for (final entry in _basicSwitches.entries)
                            _switch(entry.key, entry.value),
                          const SizedBox(height: KioskSpacing.sm),
                          OutlinedButton(
                            key: const Key('config-open-log'),
                            onPressed: _openLog,
                            child: const Text('Buka File Log'),
                          ),
                        ],
                      ),
                      if (widget.updater != null) _updateSection(),
                      if (_error != null) ...<Widget>[
                        const SizedBox(height: KioskSpacing.md),
                        Text(
                          _error!,
                          key: const Key('config-error'),
                          style: KioskText.style(
                            size: 13,
                            color: KioskTheme.of(context).danger,
                          ),
                        ),
                      ],
                      if (_saved) ...<Widget>[
                        const SizedBox(height: KioskSpacing.md),
                        Text(
                          'Tersimpan. Restart diperlukan untuk menerapkan perubahan.',
                          key: const Key('config-saved'),
                          style: KioskText.style(
                            size: 13,
                            color: KioskTheme.of(context).success,
                          ),
                        ),
                      ],
                      const SizedBox(height: KioskSpacing.xl),
                    ],
                  ),
                ),
              ),
              ElevatedButton(
                key: const Key('config-save'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: KioskTheme.of(context).amber,
                  foregroundColor: KioskTheme.of(context).text,
                ),
                onPressed: _saving ? null : _save,
                child: Text( _saving ? 'Menyimpan...' : 'Simpan Config'),
                ),
              const SizedBox(height: KioskSpacing.md),
              OutlinedButton(
                key: const Key('config-restart'),
                onPressed: _saved ? _restart : null,
                child: Text('Restart Now'),
              ),
            ],
          ),
        ),
         )
      ),
    );
  }

  Widget _section(String title, {required List<Widget> children}) {
    return KioskCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            title.toUpperCase(),
            style: KioskText.style(
              size: 12,
              color: KioskTheme.of(context).amber,
              weight: FontWeight.bold,
            ).copyWith(letterSpacing: 2),
          ),
          const SizedBox(height: KioskSpacing.md),
          ...children,
        ],
      ),
    );
  }

  Widget _field(
    String key,
    String label, {
    bool obscure = false,
    Widget? suffix,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: KioskSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            label,
            style: KioskText.style(size: 12, color: KioskTheme.of(context).textSecondary),
          ),
          const SizedBox(height: KioskSpacing.xs),
          TextField(
            key: Key('config-$key'),
            controller: _controllers[key],
            obscureText: obscure,
            style: KioskText.style(size: 15, color: KioskTheme.of(context).text),
            decoration: InputDecoration(
              filled: true,
              fillColor: KioskTheme.of(context).elevated,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(KioskRadii.action),
                borderSide: BorderSide(color: KioskTheme.of(context).border),
              ),
              suffixIcon: suffix,
            ),
          ),
        ],
      ),
    );
  }

  Widget _switch(String key, String label) {
    return SwitchListTile(
      key: Key('config-$key'),
      value: _switches[key] ?? false,
      title: Text(
        label,
        style: KioskText.style(size: 13, color: KioskTheme.of(context).text),
      ),
      activeColor: KioskTheme.of(context).amber,
      onChanged: (value) {
        setState(() => _switches[key] = value);
      },
    );
  }

  Widget _updateSection() {
    final updater = widget.updater;
    final supported = updater?.isSupported ?? false;
    final release = _update.release;
    return _section(
      'Update Aplikasi',
      children: <Widget>[
        Text(
          'Versi terpasang: ${_update.current?.toString() ?? '...'}',
          style: KioskText.style(size: 13, color: KioskTheme.of(context).text),
        ),
        const SizedBox(height: KioskSpacing.xs),
        Text(
          _updateStatusText(),
          key: const Key('update-status'),
          style: KioskText.style(size: 13, color: KioskTheme.of(context).textSecondary),
        ),
        if (_update.phase == UpdatePhase.downloading) ...<Widget>[
          const SizedBox(height: KioskSpacing.xs),
          LinearProgressIndicator(value: _update.progress),
        ],
        const SizedBox(height: KioskSpacing.md),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton(
                key: const Key('update-check'),
                onPressed: !supported || _updateBusy || !_update.canCheck
                    ? null
                    : _checkUpdate,
                child: Text(
                  _update.phase == UpdatePhase.checking
                      ? 'Memeriksa...'
                      : 'Cek Update',
                ),
              ),
            ),
            const SizedBox(width: KioskSpacing.md),
            Expanded(
              child: ElevatedButton(
                key: const Key('update-install'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: KioskTheme.of(context).amber,
                  foregroundColor: KioskTheme.of(context).text,
                ),
                onPressed: !supported ||
                        _updateBusy ||
                        release == null ||
                        !_update.canInstall
                    ? null
                    : _downloadAndInstall,
                child: Text(
                  _update.phase == UpdatePhase.downloading
                      ? 'Mengunduh...'
                      : _update.phase == UpdatePhase.verifying
                          ? 'Memverifikasi...'
                          : 'Download & Install',
                ),
              ),
            ),
          ],
        ),
        if (!supported) ...<Widget>[
          const SizedBox(height: KioskSpacing.xs),
          Text(
            'Update otomatis belum didukung di platform ini.',
            style: KioskText.style(size: 12, color: KioskTheme.of(context).textMuted),
          ),
        ],
        if (release != null &&
            _update.phase == UpdatePhase.available) ...<Widget>[
          const SizedBox(height: KioskSpacing.xs),
          Text(
            'v${release.version} tersedia'
            '${release.installerSize > 0 ? ' (${(release.installerSize / 1048576).toStringAsFixed(1)} MB)' : ''}'
            '${release.notes.isNotEmpty ? '\n${release.notes}' : ''}',
            style: KioskText.style(size: 12, color: KioskTheme.of(context).textSecondary),
          ),
        ],
      ],
    );
  }

  String _updateStatusText() {
    switch (_update.phase) {
      case UpdatePhase.idle:
        return 'Belum pernah cek update.';
      case UpdatePhase.checking:
        return 'Memeriksa versi terbaru...';
      case UpdatePhase.upToDate:
      case UpdatePhase.available:
      case UpdatePhase.failed:
        return _update.message ?? '';
      case UpdatePhase.downloading:
        return 'Mengunduh installer... ${(_update.progress * 100).round()}%';
      case UpdatePhase.verifying:
        return 'Memverifikasi checksum...';
      case UpdatePhase.ready:
        return 'Installer siap, menjalankan...';
    }
  }

  Widget _revealButton() {
    return IconButton(
      key: const Key('config-password-reveal'),
      icon: Icon(
        _passwordVisible ? Icons.visibility_off : Icons.visibility,
        color: KioskTheme.of(context).textSecondary,
      ),
      onPressed: () {
        setState(() => _passwordVisible = !_passwordVisible);
      },
    );
  }
}
