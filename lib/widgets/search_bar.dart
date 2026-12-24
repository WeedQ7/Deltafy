import 'package:flutter/material.dart';
import 'package:delta_sound/theme/app_colors.dart';

/// Compact, Dotify-like search field with a SoundCloud source badge.
class DeltaSearchBar extends StatefulWidget {
  const DeltaSearchBar({
    super.key,
    required this.onSubmitted,
    this.autofocus = false,
  });

  final ValueChanged<String> onSubmitted;
  final bool autofocus;

  @override
  State<DeltaSearchBar> createState() => _DeltaSearchBarState();
}

class _DeltaSearchBarState extends State<DeltaSearchBar> {
  final _controller = TextEditingController(text: '');
  final _focusNode = FocusNode();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.autofocus) {
      _focusNode.requestFocus();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.tileBorder),
      ),
      child: Row(
        children: [
          const SizedBox(width: 14),
          const Icon(Icons.search, color: AppColors.textSecondary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              cursorColor: AppColors.primary,
              decoration: const InputDecoration.collapsed(
                hintText: 'Что включить?',
                hintStyle: TextStyle(color: AppColors.textMuted),
              ),
              textInputAction: TextInputAction.search,
              onSubmitted: (v) => widget.onSubmitted(v),
            ),
          ),
          if (_controller.text.isNotEmpty)
            IconButton(
              icon: Icon(Icons.close, color: AppColors.textSecondary, size: 18),
              onPressed: () {
                _controller.clear();
                setState(() {});
              },
            ),
          // SoundCloud source badge.
          Container(
            margin: const EdgeInsets.only(right: 10),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFFF5500).withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFFF5500).withValues(alpha: 0.4)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.cloud, size: 13, color: Color(0xFFFF7A33)),
                SizedBox(width: 4),
                Text(
                  'SoundCloud',
                  style: TextStyle(
                    color: Color(0xFFFF7A33),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 2),
        ],
      ),
    );
  }
}
