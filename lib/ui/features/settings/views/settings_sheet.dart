import 'package:material_ui/material_ui.dart';
import 'package:solar_icons/solar_icons.dart';
import '../../../core/theme/one_wallet_theme.dart';
import '../../../core/widgets/one_wallet_widgets.dart';
import '../../notifications/views/notification_capture_screen.dart';
import '../../security/views/pin_lock_screen.dart';
import '../../shell/view_models/wallet_view_model.dart';

class SettingsSheet extends StatefulWidget {
  const SettingsSheet({
    super.key,
    required this.viewModel,
  });

  final WalletViewModel viewModel;

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.viewModel.refreshFloatingBubbleState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.viewModel.refreshFloatingBubbleState();
    }
  }

  Future<void> _openPinSetup() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const PinLockScreen(mode: PinScreenMode.setup),
      ),
    );
    if (created == true) {
      await widget.viewModel.refreshSecurityState();
    }
  }

  Future<void> _disablePinFlow() async {
    final verified = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            const PinLockScreen(mode: PinScreenMode.verifyToDisable),
      ),
    );
    if (verified == true) {
      await widget.viewModel.disablePin();
    }
  }

  void _openAutoCaptureScreen() {
    Navigator.of(context).pop();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NotificationCaptureScreen(viewModel: widget.viewModel),
      ),
    );
  }

  Future<void> _exportExcel() async {
    try {
      final result = await widget.viewModel.exportActiveBookToExcel();
      if (result != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('Laporan Excel diekspor: ${result.fileName}'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('Gagal export Excel: $e'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final p = OneWalletPalette.of(context);
        final isLight = widget.viewModel.isLightMode;
        final bubbleOn = widget.viewModel.floatingBubbleEnabled;
        final hasOverlayPerm = widget.viewModel.hasOverlayPermission;
        final pinOn = widget.viewModel.pinEnabled;
        final activeMood = widget.viewModel.activeMood;

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.hairline,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const StarMascot(size: 28),
                    const SizedBox(width: 10),
                    Text(
                      'Pengaturan',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Theme Brightness (Gelap / Terang) + 6 Mood Tints
                OneUiSurfaceCard(
                  borderRadius: 20,
                  padding: const EdgeInsets.all(16),
                  color: p.bgCanvas,
                  borderColor: p.hairlineSubtle,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'NUANSA',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.2,
                              color: p.textSecondary,
                            ),
                          ),
                          // Gelap / Terang Mode Switcher
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: p.bgSurfaceElevated,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: p.hairlineSubtle),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _ModePill(
                                  icon: SolarIconsOutline.moon,
                                  label: 'Gelap',
                                  selected: !isLight,
                                  onTap: () =>
                                      widget.viewModel.setLightMode(false),
                                ),
                                _ModePill(
                                  icon: SolarIconsOutline.sun2,
                                  label: 'Terang',
                                  selected: isLight,
                                  onTap: () =>
                                      widget.viewModel.setLightMode(true),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: BookMoodTint.values.map((m) {
                          final selected = m == activeMood;
                          return GestureDetector(
                            onTap: () => widget.viewModel
                                .updateActiveBookSettings(moodCode: m.code),
                            child: Column(
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        m.highlightFor(isLight),
                                        m.midtoneFor(isLight),
                                      ],
                                    ),
                                    border: Border.all(
                                      color: selected
                                          ? p.textPrimary
                                          : p.hairline,
                                      width: selected ? 2.2 : 1,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  m.label,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    color:
                                        selected ? p.textPrimary : p.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // Auto-Catat Notifikasi (Bank & E-Wallet)
                OneUiSurfaceCard(
                  onTap: _openAutoCaptureScreen,
                  borderRadius: 20,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  color: p.bgCanvas,
                  borderColor: p.hairlineSubtle,
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: activeMood
                              .accentFor(p.isLight)
                              .withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          SolarIconsBold.bellBing,
                          size: 17,
                          color: activeMood.accentFor(p.isLight),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Auto-Catat Notifikasi',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.viewModel.autoCaptureEnabled
                                  ? 'Aktif · ${widget.viewModel.autoCaptureLogs.length} tercatat'
                                  : 'Baca transaksi bank & e-wallet otomatis',
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        SolarIconsOutline.altArrowRight,
                        size: 16,
                        color: p.textSecondary,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // Export Laporan Keuangan ke Excel (.xlsx)
                OneUiSurfaceCard(
                  onTap: widget.viewModel.isExportingExcel
                      ? null
                      : _exportExcel,
                  borderRadius: 20,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  color: p.bgCanvas,
                  borderColor: p.hairlineSubtle,
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: (p.isLight
                                  ? const Color(0xFF15803D)
                                  : const Color(0xFF4ADE80))
                              .withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          SolarIconsOutline.downloadMinimalistic,
                          size: 17,
                          color: p.isLight
                              ? const Color(0xFF15803D)
                              : const Color(0xFF4ADE80),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.viewModel.isExportingExcel
                                  ? 'Membuat Laporan Excel...'
                                  : 'Export Laporan Excel (.xlsx)',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Ringkasan, Transaksi, Kartu & Bills',
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        SolarIconsOutline.altArrowRight,
                        size: 16,
                        color: p.textSecondary,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // Floating Bubble Toggle
                OneUiSurfaceCard(
                  borderRadius: 20,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  color: p.bgCanvas,
                  borderColor: p.hairlineSubtle,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const StarMascot(size: 30),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Floating Bubble',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                          Switch(
                            value: bubbleOn,
                            onChanged: (val) async {
                              final active = await widget.viewModel
                                  .toggleFloatingBubble(val);
                              if (val && !active && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content:
                                        Text('Aktifkan izin Appear on Top'),
                                  ),
                                );
                              }
                            },
                          ),
                        ],
                      ),
                      if (!hasOverlayPerm) ...[
                        const SizedBox(height: 6),
                        TextButton(
                          onPressed:
                              widget.viewModel.openOverlayPermissionSettings,
                          child: const Text('Beri izin Overlay'),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // PIN Security Toggle
                OneUiSurfaceCard(
                  borderRadius: 20,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  color: p.bgCanvas,
                  borderColor: p.hairlineSubtle,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: p.bgSurfaceElevated,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              SolarIconsOutline.lockKeyhole,
                              size: 18,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Kunci PIN',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                          Switch(
                            value: pinOn,
                            onChanged: (val) async {
                              if (val) {
                                await _openPinSetup();
                              } else {
                                await _disablePinFlow();
                              }
                            },
                          ),
                        ],
                      ),
                      if (pinOn) ...[
                        const SizedBox(height: 4),
                        TextButton(
                          onPressed: _openPinSetup,
                          child: const Text('Ubah PIN'),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // Hide Balance Toggle
                OneUiSurfaceCard(
                  borderRadius: 20,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  color: p.bgCanvas,
                  borderColor: p.hairlineSubtle,
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: p.bgSurfaceElevated,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          SolarIconsOutline.eyeClosed,
                          size: 18,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Sembunyikan Saldo',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                      Switch(
                        value: widget.viewModel.hideBalances,
                        onChanged: (_) => widget.viewModel.toggleHideBalances(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? p.bgSurfaceSolid : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          boxShadow: selected && p.isLight
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 13,
              color: selected ? p.textPrimary : p.textMuted,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? p.textPrimary : p.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
