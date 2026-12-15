import 'package:flutter/material.dart';

import '../../../../core/ui/canvas/kiosk_canvas.dart';
import '../../../../../core/ui/theme/kiosk_theme.dart';

class VisibleCodeInput extends StatefulWidget {
  const VisibleCodeInput({super.key, required this.onSubmit});

  final Future<void> Function(String code) onSubmit;

  @override
  State<VisibleCodeInput> createState() => _VisibleCodeInputState();
}

class _VisibleCodeInputState extends State<VisibleCodeInput> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _requestFocus();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _requestFocus() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  Future<void> _submit() async {
    final code = _controller.text.trim();
    if (code.isEmpty) {
      _requestFocus();
      return;
    }
    _controller.clear();
    await widget.onSubmit(code);
    _requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.78),
        border: Border.all(color: KioskTheme.of(context).yellow, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(
            child: TextField(
              key: const Key('visible-code-input'),
              controller: _controller,
              focusNode: _focusNode,
              autofocus: true,
              showCursor: true,
              style: KioskText.style(size: 28, color: Colors.white),
              cursorColor: KioskTheme.of(context).yellow,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                border: InputBorder.none,
                isCollapsed: true,
                hintText: 'Masukkan kode pengunjung',
                hintStyle: KioskText.style(size: 26, color: Colors.white54),
              ),
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            key: const Key('visible-code-submit'),
            onPressed: () => _submit(),
            style: ElevatedButton.styleFrom(
              backgroundColor: KioskTheme.of(context).checkin,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            ),
            child: Text(
              'Cari',
              style: KioskText.style(
                size: 24,
                color: Colors.black,
                weight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
