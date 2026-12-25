import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/services/dsp_service.dart';
import 'package:delta_sound/services/player_service.dart';
import 'package:delta_sound/theme/app_colors.dart';
import 'package:delta_sound/widgets/settings_sections.dart';
import 'package:delta_sound/widgets/speed_popup.dart';

/// Settings tab: audio control, DSP, accent, proxy, app info.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();

    return SingleChildScrollView(
      padding: const EdgeInsets.only(right: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Настройки',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _Section(
            title: 'Звук',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.volume_up, size: 18, color: AppColors.textSecondary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Slider(
                        value: player.volume.clamp(0.0, 1.0),
                        min: 0,
                        max: 1,
                        onChanged: (v) => player.setVolume(v),
                      ),
                    ),
                    SizedBox(
                      width: 40,
                      child: Text(
                        '${(player.volume * 100).round()}%',
                        textAlign: TextAlign.right,
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Скорость',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  children: [
                    for (final p in SpeedPreset.values)
                      _SpeedChip(
                        preset: p,
                        selected: (player.speed - p.factor).abs() < 0.01,
                        onTap: () => player.setSpeed(p.factor),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _Section(
            title: 'DSP пресеты',
            child: const _DsPChips(),
          ),
          const SizedBox(height: 16),
          const AccentSection(),
          const SizedBox(height: 16),
          const ProxySection(),
          const SizedBox(height: 16),
          _Section(
            title: 'Данные',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _CacheRow(player: player),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _Section(
            title: 'О приложении',
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DeltaSound v1.0.0 — Windows Desktop',
                  style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
                ),
                SizedBox(height: 6),
                Text(
                  'Источник музыки — только SoundCloud. Медиапоиск воспроизводится через just_audio (MP3 прогрессивный поток с CDN).',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                ),
                SizedBox(height: 8),
                Text(
                  'YouTube Music и VK Music в этой сборке недоступны — нет публичного API без регистрации. Чтобы увидеть их — включите честный источник (SoundCloud) или добавьте свой рабочий провайдер.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DsPChips extends StatelessWidget {
  const _DsPChips();

  @override
  Widget build(BuildContext context) {
    final dsp = context.watch<DsPService>();

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final preset in DsPPreset.values)
          _DsPChip(
            preset: preset,
            selected: dsp.current == preset,
            onTap: () {
              final applied = dsp.apply(preset);
              if (!applied && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('«${preset.title}» требует нативного DSP — недоступен в этой сборке'),
                    duration: const Duration(seconds: 3),
                  ),
                );
              }
            },
          ),
      ],
    );
  }
}

class _DsPChip extends StatelessWidget {
  const _DsPChip({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final DsPPreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: preset.unsupported ? null : onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.tile,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected ? Colors.transparent : AppColors.tileBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              preset.unsupported ? Icons.block : Icons.graphic_eq,
              size: 13,
              color: preset.unsupported
                  ? AppColors.textMuted
                  : (selected ? Colors.black : AppColors.textSecondary),
            ),
            const SizedBox(width: 7),
            Text(
              preset.title,
              style: TextStyle(
                color: preset.unsupported
                    ? AppColors.textMuted
                    : (selected ? Colors.black : AppColors.textSecondary),
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.tileBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _SpeedChip extends StatelessWidget {
  const _SpeedChip({required this.preset, required this.selected, required this.onTap});

  final SpeedPreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.tile,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected
                ? Colors.transparent
                : AppColors.tileBorder,
          ),
        ),
        child: Text(
          '${preset.title} · ${preset.factor}x',
          style: TextStyle(
            color: selected ? Colors.black : AppColors.textSecondary,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _CacheRow extends StatefulWidget {
  const _CacheRow({required this.player});

  final PlayerService player;

  @override
  State<_CacheRow> createState() => _CacheRowState();
}

class _CacheRowState extends State<_CacheRow> {
  bool _clearing = false;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: const Text(
            'Очистить кэш аудио',
            style: TextStyle(color: AppColors.textPrimary, fontSize: 13),
          ),
        ),
        FilledButton.tonal(
          onPressed: _clearing ? null : _clear,
          child: Text(_clearing ? 'Очистка…' : 'Очистить'),
        ),
      ],
    );
  }

  Future<void> _clear() async {
    setState(() => _clearing = true);
    try {
      await AudioPlayer.clearAssetCache();
    } catch (_) {
      // ignore — cache is best-effort anyway
    }
    if (mounted) {
      setState(() => _clearing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Кэш очищен'), duration: const Duration(seconds: 1)),
      );
    }
  }
}
