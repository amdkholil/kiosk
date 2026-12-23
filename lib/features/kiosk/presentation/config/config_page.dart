import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/config/config_store.dart';
import '../../../../core/logging/log_file_opener.dart';
import '../../../../core/ui/canvas/kiosk_canvas.dart';
import '../../../../core/ui/theme/kiosk_theme.dart';
import '../../../../core/ui/theme/design_tokens.dart';
import '../../../../core/ui/widgets/kiosk_card.dart';
import '../../../camera/domain/camera_service.dart';
import '../../data/crm/connection_tester.dart';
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
    this.connectionTester,
    this.cameraService,
    this.onCameraRetry,
    this.onCameraPreviewChanged,
  });

  final ConfigStore store;
  final AppConfig initialConfig;
  final VoidCallback onClose;
  final Future<void> Function() onRestart;

  /// Null = section update disembunyikan (mis. test).
  final UpdaterService? updater;

  /// Aksi buka file log; dapat diinjeksi untuk test.
  final Future<void> Function()? onOpenLog;

  /// Penguji koneksi/login CRM; dapat diinjeksi untuk test.
  final CrmConnectionTester? connectionTester;

  /// Kamera aktif untuk modal Preview Kamera; null di test.
  final CameraService? cameraService;
  final Future<void> Function()? onCameraRetry;

  /// Mengatur demand preview on-demand di composition root; null = dialog
  /// mengaktifkan/menghentikan stream langsung (test/standalone).
  final ValueChanged<bool>? onCameraPreviewChanged;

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
    'idle_timeout_ms': 'Idle Timeout (ms)',
  };

  static const _cameraFields = <String, String>{
    'camera_index': 'Camera Index',
    'camera_width': 'Camera Width',
    'camera_height': 'Camera Height',
  };

  static const _basicSwitches = <String, String>{
    'fullscreen': 'Fullscreen',
    'manual_entry_enabled': 'Manual / HID input',
    'title_bar_visible': 'Show title bar',
  };

  static const _cameraSwitches = <String, String>{
    'camera_mirror': 'Mirror camera preview',
  };

  static const _diagnosticSwitches = <String, String>{
    'manual_entry_visible': 'Show visible input (debug)',
    'face_landmark_labels': 'Show face landmark labels (debug)',
    'face_overlay_enabled': 'Show live face overlay',
    'tls_skip_verify': 'Skip TLS certificate check (unsafe)',
  };

  late final Map<String, TextEditingController> _controllers;
  late final Map<String, bool> _switches;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final GlobalKey _errorKey = GlobalKey();
  bool _passwordVisible = false;
  bool _saving = false;
  bool _saved = false;
  bool _testing = false;
  ConnectionTestResult? _testResult;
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
      'camera_mirror': config.cameraMirror,
      'manual_entry_visible': config.manualEntryVisible,
      'face_landmark_labels': config.faceLandmarkLabels,
      'face_overlay_enabled': config.faceOverlayEnabled,
      'tls_skip_verify': config.tlsSkipVerify,
      'title_bar_visible': config.titleBarVisible,
    };
    unawaited(_loadAppVersion());
  }

  Color _accentTextColor(BuildContext context) {
    final theme = KioskTheme.of(context);
    return theme.brightness == KioskBrightness.light
        ? theme.amberDeep
        : theme.amber;
  }

  Color _controlBorderColor(BuildContext context) {
    final theme = KioskTheme.of(context);
    return theme.brightness == KioskBrightness.light
        ? const Color(0xFF8C7A65)
        : theme.border;
  }

  ButtonStyle _outlinedButtonStyle(BuildContext context) {
    final accent = _accentTextColor(context);
    final border = _controlBorderColor(context);
    return OutlinedButton.styleFrom(
      foregroundColor: accent,
      disabledForegroundColor: accent.withValues(alpha: 0.45),
    ).copyWith(
      side: WidgetStateProperty.resolveWith<BorderSide?>((states) {
        if (states.contains(WidgetState.disabled)) {
          return BorderSide(color: border.withValues(alpha: 0.5));
        }
        return BorderSide(color: border);
      }),
    );
  }

  String? _validateField(String key) {
    final raw = _controllers[key]!.text.trim();
    switch (key) {
      case 'crm_base_url':
        final parsed = Uri.tryParse(raw);
        if (raw.isEmpty ||
            parsed == null ||
            !parsed.hasScheme ||
            parsed.host.isEmpty ||
            !(parsed.scheme == 'http' || parsed.scheme == 'https')) {
          return 'URL harus diawali http:// atau https:// dan valid';
        }
        return null;
      case 'username':
      case 'password':
        final user = _controllers['username']!.text.trim();
        final pass = _controllers['password']!.text;
        if ((user.isEmpty) != (pass.isEmpty)) {
          return 'Username dan password harus diisi bersama-sama';
        }
        return null;
      case 'scanner_baud_rate':
        final value = int.tryParse(raw);
        if (value == null || value <= 0) {
          return 'Baud rate harus bilangan bulat > 0';
        }
        return null;
      case 'camera_index':
        final value = int.tryParse(raw);
        if (value == null || value < 0) {
          return 'Camera index harus bilangan bulat >= 0';
        }
        return null;
      case 'camera_width':
      case 'camera_height':
      case 'idle_timeout_ms':
        final value = int.tryParse(raw);
        if (value == null || value <= 0) {
          final label =
              _basicFields[key] ?? _cameraFields[key] ?? key;
          return '$label harus bilangan bulat > 0';
        }
        return null;
    }
    return null;
  }

  void _scrollToError() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _errorKey.currentContext;
      if (!mounted || target == null) {
        return;
      }
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 250),
        alignment: 0.9,
      );
    });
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
    if (!(_formKey.currentState?.validate() ?? true)) {
      setState(() {
        _error = 'Periksa kembali field yang ditandai.';
        _saved = false;
      });
      _scrollToError();
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
      _saved = false;
      _testResult = null;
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
        _scrollToError();
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Gagal menyimpan: $error');
        _scrollToError();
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

  Future<void> _openCameraPreview() async {
    final camera = widget.cameraService;
    if (camera == null) {
      return;
    }
    final mode = KioskTheme.modeOf(context);
    await showDialog<void>(
      context: context,
      builder: (_) => KioskTheme(
        mode: mode,
        child: _CameraPreviewDialog(
          camera: camera,
          onRetry: widget.onCameraRetry,
          onPreviewActiveChanged: widget.onCameraPreviewChanged,
        ),
      ),
    );
  }

  Future<void> _openLog() async {
    try {
      await (widget.onOpenLog ?? openLatestLog)();
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Gagal membuka file log: $error');
        _scrollToError();
      }
    }
  }

  Future<void> _testConnection() async {
    if (_testing) {
      return;
    }
    setState(() {
      _testing = true;
      _testResult = null;
    });
    final tester =
        widget.connectionTester ??
        CrmConnectionTester(timeout: widget.initialConfig.requestTimeout);
    final result = await tester.test(
      baseUrl: _controllers['crm_base_url']!.text,
      username: _controllers['username']!.text,
      password: _controllers['password']!.text,
      skipTlsVerify: _switches['tls_skip_verify'] ?? false,
    );
    if (mounted) {
      setState(() {
        _testing = false;
        _testResult = result;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = KioskTheme.of(context);
    return Scaffold(
      backgroundColor: theme.background,
      body: SafeArea(
        child: Center(
          child: Container(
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
                        color: _accentTextColor(context),
                        weight: FontWeight.bold,
                      ).copyWith(letterSpacing: 1),
                    ),
                    OutlinedButton(
                      style: _outlinedButtonStyle(context),
                      onPressed: widget.onClose,
                      child: const Text('Kembali'),
                    ),
                  ],
                ),
                const SizedBox(height: KioskSpacing.lg),
                Expanded(
                  child: SingleChildScrollView(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          _section(
                            'Basic',
                            key: const Key('section-basic'),
                            children: <Widget>[
                              for (final entry in _basicFields.entries)
                                _field(
                                  entry.key,
                                  entry.value,
                                  obscure:
                                      entry.key == 'password' &&
                                      !_passwordVisible,
                                  suffix: entry.key == 'password'
                                      ? _revealButton()
                                      : null,
                                ),
                              for (final entry in _basicSwitches.entries)
                                _switch(entry.key, entry.value),
                            ],
                          ),
                          const SizedBox(height: KioskSpacing.lg),
                          _section(
                            'Kamera',
                            key: const Key('section-kamera'),
                            children: <Widget>[
                              for (final entry in _cameraFields.entries)
                                _field(entry.key, entry.value),
                              for (final entry in _cameraSwitches.entries)
                                _switch(entry.key, entry.value),
                              if (widget.cameraService != null) ...<Widget>[
                                const SizedBox(height: KioskSpacing.xs),
                                OutlinedButton(
                                  key: const Key('config-preview-camera'),
                                  style: _outlinedButtonStyle(context),
                                  onPressed: _openCameraPreview,
                                  child: const Text('Preview Kamera'),
                                ),
                              ],
                              const SizedBox(height: KioskSpacing.xs),
                              Text(
                                'Perubahan kamera berlaku setelah Simpan + Restart.',
                                style: KioskText.style(
                                  size: 11,
                                  color: theme.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: KioskSpacing.lg),
                          _section(
                            'Koneksi & Diagnostik',
                            key: const Key('section-diagnostik'),
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: OutlinedButton(
                                      key: const Key('config-open-log'),
                                      style: _outlinedButtonStyle(context),
                                      onPressed: _openLog,
                                      child: const Text('Buka File Log'),
                                    ),
                                  ),
                                  const SizedBox(width: KioskSpacing.sm),
                                  OutlinedButton(
                                    key: const Key('config-test-connection'),
                                    style: _outlinedButtonStyle(context),
                                    onPressed: _testing
                                        ? null
                                        : _testConnection,
                                    child: Text(
                                      _testing ? 'Menguji...' : 'Tes Koneksi',
                                    ),
                                  ),
                                ],
                              ),
                              if (_testResult != null) ...<Widget>[
                                const SizedBox(height: KioskSpacing.sm),
                                Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    _testResult!.message,
                                    key: const Key('config-test-result'),
                                    style: KioskText.style(
                                      size: 13,
                                      color: _testResult!.ok
                                          ? theme.success
                                          : theme.danger,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: KioskSpacing.sm),
                              for (final entry
                                  in _diagnosticSwitches.entries)
                                _switch(
                                  entry.key,
                                  entry.value,
                                  subtitle: entry.key == 'tls_skip_verify'
                                      ? 'Tidak aman — hanya untuk diagnostik darurat.'
                                      : null,
                                ),
                            ],
                          ),
                          if (widget.updater != null) ...<Widget>[
                            const SizedBox(height: KioskSpacing.lg),
                            _updateSection(),
                          ],
                          if (_error != null) ...<Widget>[
                            const SizedBox(height: KioskSpacing.md),
                            KeyedSubtree(
                              key: _errorKey,
                              child: Semantics(
                                liveRegion: true,
                                child: Text(
                                  _error!,
                                  key: const Key('config-error'),
                                  style: KioskText.style(
                                    size: 13,
                                    color: theme.danger,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          if (_saved) ...<Widget>[
                            const SizedBox(height: KioskSpacing.md),
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                'Tersimpan. Restart diperlukan untuk menerapkan perubahan.',
                                key: const Key('config-saved'),
                                style: KioskText.style(
                                  size: 13,
                                  color: theme.success,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: KioskSpacing.xl),
                        ],
                      ),
                    ),
                  ),
                ),
                ElevatedButton(
                  key: const Key('config-save'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.amber,
                    foregroundColor: theme.ink,
                  ),
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Menyimpan...' : 'Simpan Config'),
                ),
                const SizedBox(height: KioskSpacing.md),
                OutlinedButton(
                  key: const Key('config-restart'),
                  style: _outlinedButtonStyle(context),
                  onPressed: _saved ? _restart : null,
                  child: const Text('Restart Now'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _section(
    String title, {
    Key? key,
    required List<Widget> children,
  }) {
    return KioskCard(
      key: key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            title.toUpperCase(),
            style: KioskText.style(
              size: 12,
              color: _accentTextColor(context),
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
    final theme = KioskTheme.of(context);
    final border = _controlBorderColor(context);
    final accent = _accentTextColor(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: KioskSpacing.md),
      child: FormField<String>(
        validator: (_) => _validateField(key),
        autovalidateMode: AutovalidateMode.onUserInteraction,
        builder: (field) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                label,
                style: KioskText.style(
                  size: 12,
                  color: theme.textSecondary,
                ),
              ),
              const SizedBox(height: KioskSpacing.xs),
              TextField(
                key: Key('config-$key'),
                controller: _controllers[key],
                obscureText: obscure,
                onChanged: field.didChange,
                style: KioskText.style(size: 15, color: theme.text),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: theme.elevated,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(KioskRadii.action),
                    borderSide: BorderSide(color: border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(KioskRadii.action),
                    borderSide: BorderSide(color: border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(KioskRadii.action),
                    borderSide: BorderSide(color: accent, width: 1.8),
                  ),
                  suffixIcon: suffix,
                ),
              ),
              if (field.hasError) ...<Widget>[
                const SizedBox(height: KioskSpacing.xs),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    field.errorText!,
                    key: Key('config-$key-error'),
                    style: KioskText.style(size: 12, color: theme.danger),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _switch(String key, String label, {String? subtitle}) {
    final theme = KioskTheme.of(context);
    final danger = key == 'tls_skip_verify';
    return SwitchListTile(
      key: Key('config-$key'),
      value: _switches[key] ?? false,
      title: Text(
        label,
        style: KioskText.style(size: 13, color: theme.text),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle,
              style: KioskText.style(size: 11, color: theme.textMuted),
            ),
      activeColor: danger ? theme.danger : theme.amber,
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
      key: const Key('section-update'),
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
                style: _outlinedButtonStyle(context),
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
                  foregroundColor: KioskTheme.of(context).ink,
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
      tooltip: _passwordVisible
          ? 'Sembunyikan password'
          : 'Tampilkan password',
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

class _CameraPreviewDialog extends StatefulWidget {
  const _CameraPreviewDialog({
    required this.camera,
    this.onRetry,
    this.onPreviewActiveChanged,
  });

  final CameraService camera;
  final Future<void> Function()? onRetry;
  final ValueChanged<bool>? onPreviewActiveChanged;

  @override
  State<_CameraPreviewDialog> createState() => _CameraPreviewDialogState();
}

class _CameraPreviewDialogState extends State<_CameraPreviewDialog> {
  bool _retrying = false;

  @override
  void initState() {
    super.initState();
    final changed = widget.onPreviewActiveChanged;
    if (changed != null) {
      changed(true);
    } else {
      unawaited(_activateDirect());
    }
  }

  Future<void> _activateDirect() async {
    try {
      await widget.camera.activatePreview();
    } catch (_) {
      // Error ditampilkan lewat camera.errorMessage + listenable.
    }
    if (!mounted) {
      await widget.camera.deactivatePreview();
    }
  }

  Future<void> _retry() async {
    if (_retrying) {
      return;
    }
    setState(() => _retrying = true);
    try {
      final retry = widget.onRetry;
      if (retry != null) {
        await retry();
      } else {
        await widget.camera.activatePreview();
      }
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() => _retrying = false);
      }
    }
    if (!mounted && widget.onPreviewActiveChanged == null) {
      await widget.camera.deactivatePreview();
    }
  }

  @override
  void dispose() {
    final changed = widget.onPreviewActiveChanged;
    if (changed != null) {
      changed(false);
    } else {
      unawaited(widget.camera.deactivatePreview());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = KioskTheme.of(context);
    final accent = theme.brightness == KioskBrightness.light
        ? theme.amberDeep
        : theme.amber;
    final border = theme.brightness == KioskBrightness.light
        ? const Color(0xFF8C7A65)
        : theme.border;
    return Dialog(
      key: const Key('camera-preview-dialog'),
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(KioskSpacing.page),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          child: Container(
          padding: const EdgeInsets.all(KioskSpacing.lg),
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: BorderRadius.circular(KioskRadii.card),
            border: Border.all(color: theme.border, width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'PREVIEW KAMERA',
                    style: KioskText.style(
                      size: 13,
                      color: accent,
                      weight: FontWeight.bold,
                    ).copyWith(letterSpacing: 2),
                  ),
                  OutlinedButton(
                    key: const Key('camera-preview-close'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: accent,
                      side: BorderSide(color: border),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Tutup'),
                  ),
                ],
              ),
              const SizedBox(height: KioskSpacing.md),
              ListenableBuilder(
                listenable: widget.camera.listenable,
                builder: (context, _) {
                  final ready =
                      widget.camera.isReady && widget.camera.isPreviewing;
                  final error = widget.camera.errorMessage;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      AspectRatio(
                        aspectRatio: 4 / 3,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(KioskRadii.media),
                          child: ColoredBox(
                            key: const Key('camera-preview-view'),
                            color: theme.viewfinderDeep,
                            child: ready
                                ? FittedBox(
                                    fit: BoxFit.contain,
                                    clipBehavior: Clip.hardEdge,
                                    child: SizedBox(
                                      width: 640,
                                      height: 480,
                                      child: widget.camera.buildPreview(),
                                    ),
                                  )
                                : Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(
                                        KioskSpacing.md,
                                      ),
                                      child: Text(
                                        error ??
                                            (widget.camera.isReady
                                                ? 'Menyiapkan kamera...'
                                                : 'Kamera belum siap'),
                                        key: const Key(
                                          'camera-preview-status',
                                        ),
                                        textAlign: TextAlign.center,
                                        style: KioskText.style(
                                          size: 13,
                                          color: KioskPalette.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(height: KioskSpacing.md),
                      if (!ready && error != null) ...<Widget>[
                        Text(
                          error,
                          key: const Key('camera-preview-error'),
                          textAlign: TextAlign.center,
                          style: KioskText.style(
                            size: 12,
                            color: theme.danger,
                          ),
                        ),
                        const SizedBox(height: KioskSpacing.sm),
                        OutlinedButton(
                          key: const Key('camera-preview-retry'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: accent,
                            side: BorderSide(color: border),
                          ),
                          onPressed: _retrying ? null : _retry,
                          child: Text(_retrying ? 'Mencoba...' : 'Coba Lagi'),
                        ),
                      ] else
                        Text(
                          ready ? 'Kamera siap.' : 'Menyiapkan kamera...',
                          key: const Key('camera-preview-status'),
                          textAlign: TextAlign.center,
                          style: KioskText.style(
                            size: 12,
                            color: theme.textSecondary,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }
}
