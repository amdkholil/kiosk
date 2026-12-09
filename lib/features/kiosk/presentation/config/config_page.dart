import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/config/config_store.dart';
import '../../../../core/ui/canvas/kiosk_canvas.dart';
import '../../../../core/ui/theme/design_tokens.dart';
import '../../../../core/ui/widgets/kiosk_card.dart';

class ConfigPage extends StatefulWidget {
  const ConfigPage({
    super.key,
    required this.store,
    required this.initialConfig,
    required this.onClose,
    required this.onRestart,
  });

  final ConfigStore store;
  final AppConfig initialConfig;
  final VoidCallback onClose;
  final Future<void> Function() onRestart;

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
    'title_bar_visible': 'Show title bar',
  };

  late final Map<String, TextEditingController> _controllers;
  late final Map<String, bool> _switches;
  bool _passwordVisible = false;
  bool _saving = false;
  bool _saved = false;
  String? _error;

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
      'title_bar_visible': config.titleBarVisible,
    };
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KioskColors.background,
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
                      color: KioskColors.amber,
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
                        ],
                      ),
                      if (_error != null) ...<Widget>[
                        const SizedBox(height: KioskSpacing.md),
                        Text(
                          _error!,
                          key: const Key('config-error'),
                          style: KioskText.style(
                            size: 13,
                            color: KioskColors.danger,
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
                            color: KioskColors.success,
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
                  backgroundColor: KioskColors.amber,
                  foregroundColor: KioskColors.text,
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
              color: KioskColors.amber,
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
            style: KioskText.style(size: 12, color: KioskColors.textSecondary),
          ),
          const SizedBox(height: KioskSpacing.xs),
          TextField(
            key: Key('config-$key'),
            controller: _controllers[key],
            obscureText: obscure,
            style: KioskText.style(size: 15, color: KioskColors.text),
            decoration: InputDecoration(
              filled: true,
              fillColor: KioskColors.elevated,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(KioskRadii.action),
                borderSide: BorderSide(color: KioskColors.border),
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
        style: KioskText.style(size: 13, color: KioskColors.text),
      ),
      activeColor: KioskColors.amber,
      onChanged: (value) {
        setState(() => _switches[key] = value);
      },
    );
  }

  Widget _revealButton() {
    return IconButton(
      key: const Key('config-password-reveal'),
      icon: Icon(
        _passwordVisible ? Icons.visibility_off : Icons.visibility,
        color: KioskColors.textSecondary,
      ),
      onPressed: () {
        setState(() => _passwordVisible = !_passwordVisible);
      },
    );
  }
}
