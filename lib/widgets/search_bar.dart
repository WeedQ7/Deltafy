import 'package:flutter/material.dart';
import 'package:delta_sound/theme/app_colors.dart';

/// Compact, Spotify-like search field.
class SearchBar extends StatefulWidget {
  const SearchBar({super.key, required this.onSubmitted});

  final ValueChanged<String> onSubmitted;

  @override
  State<SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<SearchBar> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.surfaceHighlight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          const Icon(Icons.search, color: AppColors.textSecondary, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _controller,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: const InputDecoration.collapsed(
                hintText: 'Search music…',
                hintStyle: TextStyle(color: AppColors.textSecondary),
              ),
              textInputAction: TextInputAction.search,
              onSubmitted: widget.onSubmitted,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: AppColors.textSecondary, size: 18),
            onPressed: _controller.clear,
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}
