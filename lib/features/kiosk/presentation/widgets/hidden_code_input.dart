import 'package:flutter/material.dart';

class HiddenCodeInput extends StatefulWidget {
  const HiddenCodeInput({super.key, required this.onSubmit});

  final Future<void> Function(String code) onSubmit;

  @override
  State<HiddenCodeInput> createState() => _HiddenCodeInputState();
}

class _HiddenCodeInputState extends State<HiddenCodeInput> {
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

  Future<void> _submit(String value) async {
    final code = value.trim();
    _controller.clear();
    if (code.isNotEmpty) {
      await widget.onSubmit(code);
    }
    _requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: ClipRect(
        child: SizedBox(
          width: 1,
          height: 1,
          child: Opacity(
            opacity: 0,
            child: TextField(
              key: const Key('hidden-code-input'),
              controller: _controller,
              focusNode: _focusNode,
              autofocus: true,
              showCursor: false,
              enableInteractiveSelection: false,
              decoration: const InputDecoration(
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                isCollapsed: true,
              ),
              onSubmitted: _submit,
            ),
          ),
        ),
      ),
    );
  }
}
