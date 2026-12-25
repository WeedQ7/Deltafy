import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:delta_sound/services/app_settings_service.dart';
import 'package:delta_sound/services/theme_accent_service.dart';
import 'package:delta_sound/theme/app_colors.dart';

/// Theme accent picker (Settings → Тема акцента).
class AccentSection extends StatelessWidget {
  const AccentSection({super.key});

  @override
  Widget build(BuildContext context) {
    final accent = context.watch<ThemeAccentService>();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _boxDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Тема акцента',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              for (final a in AccentAccent.values)
                _AccentSwatch(
                  accent: a,
                  selected: accent.accent == a,
                  onTap: () => accent.select(a),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AccentSwatch extends StatelessWidget {
  const _AccentSwatch({
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final AccentAccent accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? accent.themeColor.withValues(alpha: 0.16)
              : AppColors.tile,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? accent.themeColor.withValues(alpha: 0.7)
                : AppColors.tileBorder,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: accent.themeColor,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white24, width: 1.2),
              ),
            ),
            const SizedBox(width: 9),
            Text(
              accent.label,
              style: TextStyle(
                color: selected ? accent.themeColor : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Proxy section (Settings → Прокси).
///
/// Shows the visual chain [Ваш компьютер] ──> [Режим] ──> [Музыка], with
/// honest status dots. The built-in EU gateway is NOT deployed in this
/// build — "Обычный" honestly shows as not-connected (red dot).
class ProxySection extends StatefulWidget {
  const ProxySection({super.key});

  @override
  State<ProxySection> createState() => _ProxySectionState();
}

class _ProxySectionState extends State<ProxySection> {
  late final TextEditingController _hostController =
      TextEditingController();
  late final TextEditingController _portController =
      TextEditingController();
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final settings = context.read<AppSettingsService>();
    _hostController.text = settings.proxyHost;
    _portController.text = settings.proxyPort;
  }

  @override
  void dispose() {
    _hostController.dispose();
    _portController.dispose();
    super.dispose();
  }

  void _save() {
    context.read<AppSettingsService>().setProxy(
      _hostController.text,
      _portController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsService>();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _boxDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Прокси',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 14),
          _Chain(mode: settings.proxyMode, hasCustomProxy: settings.hasCustomProxy),
          const SizedBox(height: 16),
          _RadioRow(
            label: 'Обычный — встроенный EU-шлюз',
            selected: settings.proxyMode == ProxyMode.builtin,
            hint: 'Не развёрнут в этой сборке (нет работающего шлюза)',
            onTap: () => settings.setProxyMode(ProxyMode.builtin),
          ),
          const SizedBox(height: 8),
          _RadioRow(
            label: 'Выключено — прямое подключение',
            selected: settings.proxyMode == ProxyMode.off,
            hint: 'Музыка идёт напрямую без обходов',
            onTap: () => settings.setProxyMode(ProxyMode.off),
          ),
          const SizedBox(height: 8),
          _RadioRow(
            label: 'Свой прокси (HTTP)',
            selected: settings.proxyMode == ProxyMode.custom,
            hint: 'Поля для ввода IP:Port. SOCKS5 не валидируется в этой сборке.',
            onTap: () => settings.setProxyMode(ProxyMode.custom),
          ),
          if (settings.proxyMode == ProxyMode.custom) ...[
            const SizedBox(height: 12),
            _ProxyFields(
              hostController: _hostController,
              portController: _portController,
              onChanged: _save,
            ),
            const SizedBox(height: 10),
            Text(
              settings.hasCustomProxy
                  ? 'Прокси активен: ${settings.proxyHost}:${settings.proxyPort} (HTTP)'
                  : 'Укажите корректный хост и порт (например, 10.0.0.1 и 8080)',
              style: TextStyle(
                color: settings.hasCustomProxy
                    ? const Color(0xFF4ADE80)
                    : AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

Widget _Chain({required ProxyMode mode, required bool hasCustomProxy}) {
  final (leftStatus, rightStatus) = _statuses(mode, hasCustomProxy);
  return Column(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _ChainNode(
            icon: Icons.laptop_mac_rounded,
            label: 'Ваш компьютер',
            status: leftStatus,
          ),
          _Arrow(status: leftStatus),
          _ChainNode(
            icon: Icons.cloud_queue_rounded,
            label: mode == ProxyMode.custom
                ? 'Свой прокси'
                : mode == ProxyMode.off
                    ? 'Прямое подключение'
                    : 'Встроенный EU',
            status: rightStatus,
          ),
          _Arrow(status: rightStatus),
          _ChainNode(
            icon: Icons.headphones_rounded,
            label: 'Музыка',
            status: rightStatus,
          ),
        ],
      ),
    ],
  );
}

(bool, bool) _statuses(ProxyMode mode, bool hasCustomProxy) {
  // left: computer → proxy
  final left = true;
  // proxy → music
  final right = switch (mode) {
    ProxyMode.builtin => false, // not deployed
    ProxyMode.off => true,
    ProxyMode.custom => hasCustomProxy,
  };
  return (left, right);
}

class _ChainNode extends StatelessWidget {
  const _ChainNode({
    required this.icon,
    required this.label,
    required this.status,
  });

  final IconData icon;
  final String label;
  final bool status;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.tileStrong,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.tileBorder),
          ),
          child: Icon(icon, size: 20, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 9,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: status ? const Color(0xFF4ADE80) : const Color(0xFFEF4444),
            boxShadow: [
              BoxShadow(
                color: status
                    ? const Color(0xFF4ADE80).withValues(alpha: 0.5)
                    : const Color(0xFFEF4444).withValues(alpha: 0.5),
                blurRadius: 6,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow({required this.status});

  final bool status;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(top: 20),
        decoration: BoxDecoration(
          color: status
              ? const Color(0xFF4ADE80).withValues(alpha: 0.55)
              : const Color(0xFFEF4444).withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

class _RadioRow extends StatelessWidget {
  const _RadioRow({
    required this.label,
    required this.selected,
    required this.onTap,
    this.hint,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.12)
              : AppColors.tile,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.5)
                : AppColors.tileBorder,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.textMuted,
                  width: 1.5,
                ),
                color: selected ? AppColors.primary : Colors.transparent,
              ),
              child: selected
                  ? Align(
                      alignment: Alignment.center,
                      child: Icon(Icons.check,
                          size: 10, color: Colors.black),
                    )
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: selected
                          ? Colors.white
                          : AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (hint != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        hint ?? '',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 10,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProxyFields extends StatelessWidget {
  const _ProxyFields({
    required this.hostController,
    required this.portController,
    required this.onChanged,
  });

  final TextEditingController hostController;
  final TextEditingController portController;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: hostController,
            onChanged: (_) => onChanged(),
            decoration: InputDecoration(
              hintText: 'Хост (например, 10.0.0.1)',
              hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 12),
              filled: true,
              fillColor: AppColors.tile,
              isDense: true,
              border: _inputBorder(),
              enabledBorder: _inputBorder(),
              focusedBorder: _inputBorder(focused: true),
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 90,
          child: TextField(
            controller: portController,
            onChanged: (_) => onChanged(),
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              hintText: 'Порт',
              hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 12),
              filled: true,
              fillColor: AppColors.tile,
              isDense: true,
              border: _inputBorder(),
              enabledBorder: _inputBorder(),
              focusedBorder: _inputBorder(focused: true),
            ),
          ),
        ),
      ],
    );
  }

  OutlineInputBorder _inputBorder({bool focused = false}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(9),
      borderSide: BorderSide(
        color: focused ? AppColors.primary.withValues(alpha: 0.7) : AppColors.tileBorder,
        width: 1,
      ),
    );
  }
}

BoxDecoration _boxDecoration() {
  return BoxDecoration(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: AppColors.tileBorder),
  );
}
