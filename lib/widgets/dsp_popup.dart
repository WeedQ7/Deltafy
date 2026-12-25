import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/services/dsp_service.dart';
import 'package:delta_sound/theme/app_colors.dart';

/// DSP preset popup — 3 honestly working speed presets + 2 disabled
/// placeholders (native DSP unavailable in this build).
class DsPPopup extends StatelessWidget {
  const DsPPopup({super.key, this.iconSize = 18});

  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final dsp = context.watch<DsPService>();

    return PopupMenuButton<DsPPreset>(
      icon: Icon(Icons.graphic_eq_rounded, size: iconSize),
      tooltip: 'DSP-пресеты',
      color: const Color(0xFF1E1E24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Color.fromRGBO(255, 255, 255, 0.08)),
      ),
      elevation: 10,
      onSelected: (preset) {
        final applied = dsp.apply(preset);
        if (!applied && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Этот эффект требует нативного DSP — в этой сборке недоступен'),
              duration: Duration(seconds: 3),
            ),
          );
        }
      },
      itemBuilder: (context) => DsPPreset.values.map((preset) {
        final selected = dsp.current == preset;
        return PopupMenuItem<DsPPreset>(
          value: preset,
          enabled: !preset.unsupported,
          height: 52,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      preset.title,
                      style: TextStyle(
                        color: preset.unsupported
                            ? AppColors.textMuted
                            : Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      preset.caption,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                Icon(Icons.check, color: AppColors.primary, size: 16),
              if (preset.unsupported)
                const Icon(Icons.block_rounded,
                    color: AppColors.textMuted, size: 16),
            ],
          ),
        );
      }).toList(),
    );
  }
}

/// Reset button — jumps back to NORMAL.
class DsPResetButton extends StatelessWidget {
  const DsPResetButton({super.key});

  @override
  Widget build(BuildContext context) {
    final dsp = context.watch<DsPService>();
    return InkWell(
      onTap: dsp.reset,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: dsp.current != DsPPreset.normal
              ? AppColors.primary.withValues(alpha: 0.15)
              : AppColors.tile,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: AppColors.tileBorder),
        ),
        alignment: Alignment.center,
        child: const Text(
          'Сброс',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
