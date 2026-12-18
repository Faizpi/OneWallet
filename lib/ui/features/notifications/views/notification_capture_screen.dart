import 'package:material_ui/material_ui.dart';
import 'package:solar_icons/solar_icons.dart';
import '../../../core/theme/one_wallet_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../../core/widgets/one_wallet_widgets.dart';
import '../../shell/view_models/wallet_view_model.dart';

class NotificationCaptureScreen extends StatefulWidget {
  const NotificationCaptureScreen({
    super.key,
    required this.viewModel,
  });

  final WalletViewModel viewModel;

  @override
  State<NotificationCaptureScreen> createState() =>
      _NotificationCaptureScreenState();
}

class _NotificationCaptureScreenState extends State<NotificationCaptureScreen>
    with WidgetsBindingObserver {
  static const List<String> _monitoredBrands = [
    'BCA',
    'Mandiri',
    'BRI',
    'BNI',
    'BSI',
    'GoPay',
    'DANA',
    'OVO',
    'ShopeePay',
    'SeaBank',
    'Jago',
    'blu',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.viewModel.refreshAutoCaptureState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.viewModel.refreshAutoCaptureState();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final p = OneWalletPalette.of(context);
        final mood = widget.viewModel.activeMood;
        final accent = mood.accentFor(p.isLight);
        final enabled = widget.viewModel.autoCaptureEnabled;
        final isAndroid = widget.viewModel.isAndroidNotificationSupported;
        final hasPerm = widget.viewModel.hasNotificationPermission;
        final logs = widget.viewModel.autoCaptureLogs;

        return Scaffold(
          backgroundColor: p.bgCanvas,
          body: DiagonalAmbientCanvas(
            mood: mood,
            intensity: 0.72,
            child: SafeArea(
              child: Column(
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                    child: Row(
                      children: [
                        Material(
                          color: p.iconCircleBg,
                          shape: const CircleBorder(),
                          child: InkWell(
                            onTap: () => Navigator.of(context).pop(),
                            customBorder: const CircleBorder(),
                            child: SizedBox(
                              width: 42,
                              height: 42,
                              child: Icon(
                                SolarIconsOutline.altArrowLeft,
                                size: 19,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'AUTO-CATAT NOTIFIKASI',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: (enabled
                                    ? OneWalletColors.walletCash
                                    : p.textMuted)
                                .withValues(alpha: p.isLight ? 0.14 : 0.20),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: enabled
                                      ? OneWalletColors.walletCash
                                      : p.textMuted,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                enabled ? 'Aktif' : 'Nonaktif',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: enabled
                                      ? (p.isLight
                                          ? const Color(0xFF15803D)
                                          : OneWalletColors.walletCash)
                                      : p.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Body
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
                      children: [
                        // Master Control Card
                        OneUiSurfaceCard(
                          borderRadius: 22,
                          padding: const EdgeInsets.all(16),
                          color: p.bgSurfaceSolid,
                          borderColor: p.hairlineSubtle,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: accent.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                    child: Icon(
                                      SolarIconsBold.bellBing,
                                      size: 20,
                                      color: accent,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Baca Notifikasi Otomatis',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: p.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Catat pemasukan & pengeluaran otomatis ke ${widget.viewModel.activeBook?.name ?? 'My Book'}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: p.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Switch(
                                    value: enabled,
                                    onChanged: (val) async {
                                      final ok = await widget.viewModel
                                          .toggleAutoCapture(val);
                                      if (val &&
                                          !ok &&
                                          isAndroid &&
                                          context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            behavior: SnackBarBehavior.floating,
                                            content: Text(
                                              'Aktifkan izin Akses Notifikasi untuk OneWallet',
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                  ),
                                ],
                              ),
                              if (isAndroid && !hasPerm) ...[
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.tonalIcon(
                                    onPressed: widget.viewModel
                                        .openNotificationPermissionSettings,
                                    icon: const Icon(
                                      SolarIconsOutline.shieldCheck,
                                      size: 17,
                                    ),
                                    label: const Text(
                                      'Beri Izin Akses Notifikasi Android',
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: p.bgSurfaceElevated,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      SolarIconsOutline.lockKeyhole,
                                      size: 15,
                                      color: p.textSecondary,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Diproses 100% lokal di perangkat. Kode OTP dan promo diabaikan otomatis.',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: p.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Supported Bank & E-Wallet Apps Grid
                        Text(
                          'BANK & E-WALLET TERPANTAU',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                            color: p.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        OneUiSurfaceCard(
                          borderRadius: 20,
                          padding: const EdgeInsets.all(14),
                          color: p.bgSurfaceSolid,
                          borderColor: p.hairlineSubtle,
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _monitoredBrands.map((b) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: p.bgSurfaceElevated,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: p.hairlineSubtle,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                      child: BrandLogoWidget(
                                        name: b,
                                        height: 11,
                                        maxWidth: 26,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      b,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: p.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),

                        const SizedBox(height: 18),

                        // Auto-Captured Log
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'TERCATAT OTOMATIS (${logs.length})',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.1,
                                color: p.textSecondary,
                              ),
                            ),
                            if (logs.isNotEmpty)
                              Text(
                                widget.viewModel.activeBook?.name ?? 'My Book',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: p.textMuted,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        if (logs.isEmpty)
                          OneUiSurfaceCard(
                            borderRadius: 20,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 24,
                            ),
                            color: p.bgSurfaceSolid,
                            borderColor: p.hairlineSubtle,
                            child: Column(
                              children: [
                                const StarMascot(size: 46, opacity: 0.9),
                                const SizedBox(height: 10),
                                Text(
                                  'Belum ada notifikasi tercatat',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: p.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Saat notifikasi transfer masuk atau pembayaran QRIS datang, transaksi langsung masuk otomatis ke sini.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: p.textSecondary,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          OneUiSurfaceCard(
                            borderRadius: 20,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            color: p.bgSurfaceSolid,
                            borderColor: p.hairlineSubtle,
                            child: Column(
                              children: logs.asMap().entries.map((entry) {
                                final idx = entry.key;
                                final item = entry.value;
                                return Column(
                                  children: [
                                    if (idx > 0)
                                      Divider(
                                        height: 1,
                                        color: p.hairlineSubtle,
                                      ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 36,
                                            height: 36,
                                            padding: const EdgeInsets.all(5),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(11),
                                              border: Border.all(
                                                color: p.hairlineSubtle,
                                              ),
                                            ),
                                            child: Center(
                                              child: BrandLogoWidget(
                                                name: item.cardName ??
                                                    item.sourceApp,
                                                height: 14,
                                                maxWidth: 24,
                                                fallbackIcon:
                                                    SolarIconsOutline.bellBing,
                                                fallbackColor: p.textPrimary,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 11),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  item.title,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 13.8,
                                                    fontWeight: FontWeight.w600,
                                                    color: p.textPrimary,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  '${item.sourceApp} · ${item.categoryName}',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    color: p.textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                '${item.isIncome ? '+' : '-'} ${CurrencyFormatter.formatRupiah(item.amount)}',
                                                style:
                                                    OneWalletTheme.tabularStyle(
                                                  TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: item.isIncome
                                                        ? (p.isLight
                                                            ? const Color(
                                                                0xFF15803D,
                                                              )
                                                            : OneWalletColors
                                                                .walletCash)
                                                        : p.textPrimary,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    SolarIconsBold.checkCircle,
                                                    size: 11,
                                                    color: p.isLight
                                                        ? const Color(
                                                            0xFF15803D,
                                                          )
                                                        : OneWalletColors
                                                            .walletCash,
                                                  ),
                                                  const SizedBox(width: 3),
                                                  Text(
                                                    'Tercatat',
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: p.textMuted,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
