import 'package:material_ui/material_ui.dart';
import 'package:solar_icons/solar_icons.dart';
import '../../../core/theme/one_wallet_theme.dart';
import '../../../core/widgets/one_wallet_widgets.dart';
import '../../analytics/views/spending_by_category_screen.dart';
import '../../books/views/books_view.dart';
import '../../cards/views/cards_and_subs_view.dart';
import '../../history/views/transactions_history_view.dart';
import '../../home/views/home_balance_view.dart';
import '../../notifications/views/notification_capture_screen.dart';
import '../../record/view_models/record_expenses_view_model.dart';
import '../../record/views/record_expenses_screen.dart';
import '../../settings/views/settings_sheet.dart';
import '../view_models/wallet_view_model.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({
    super.key,
    required this.viewModel,
  });

  final WalletViewModel viewModel;

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen>
    with WidgetsBindingObserver {
  int _tabIndex = 0; // 0: Home, 1: Cards & Subs, 2: Transactions, 3: Books

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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

  void _openAutoCapture() {
    Navigator.of(context).push(
      _oneUiRoute<void>(
        NotificationCaptureScreen(viewModel: widget.viewModel),
      ),
    );
  }

  Future<void> _openRecordExpenses({
    CaptureInputMode mode = CaptureInputMode.type,
    String initialText = '',
  }) async {
    final saved = await Navigator.of(context).push<bool>(
      _oneUiRoute<bool>(
        RecordExpensesScreen(
          walletViewModel: widget.viewModel,
          initialMode: mode,
          initialText: initialText,
        ),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Tersimpan'),
        ),
      );
    }
  }

  void _openAnalytics() {
    Navigator.of(context).push(
      _oneUiRoute<void>(
        SpendingByCategoryScreen(viewModel: widget.viewModel),
      ),
    );
  }

  PageRouteBuilder<T> _oneUiRoute<T>(Widget page) {
    return PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.05),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SettingsSheet(viewModel: widget.viewModel),
    );
  }

  void _openCaptureModePicker() {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        final p = OneWalletPalette.of(context);
        return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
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
                  Expanded(
                    child: OneUiSurfaceCard(
                      onTap: () {
                        Navigator.of(context).pop();
                        _openRecordExpenses(mode: CaptureInputMode.type);
                      },
                      borderRadius: 18,
                      color: p.bgSurfaceElevated,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        children: [
                          Icon(SolarIconsOutline.keyboard, size: 22, color: p.textPrimary),
                          const SizedBox(height: 8),
                          Text(
                            'Ketik',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: p.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OneUiSurfaceCard(
                      onTap: () {
                        Navigator.of(context).pop();
                        _openRecordExpenses(mode: CaptureInputMode.voice);
                      },
                      borderRadius: 18,
                      color: p.bgSurfaceElevated,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        children: [
                          Icon(SolarIconsOutline.soundwave, size: 22, color: p.textPrimary),
                          const SizedBox(height: 8),
                          Text(
                            'Suara',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: p.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OneUiSurfaceCard(
                      onTap: () {
                        Navigator.of(context).pop();
                        _openRecordExpenses(mode: CaptureInputMode.scan);
                      },
                      borderRadius: 18,
                      color: p.bgSurfaceElevated,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        children: [
                          Icon(SolarIconsOutline.scanner, size: 22, color: p.textPrimary),
                          const SizedBox(height: 8),
                          Text(
                            'Scan',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: p.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        if (widget.viewModel.isLoading) {
          return const Scaffold(
            backgroundColor: OneWalletColors.bgPitch,
            body: Center(
              child: StarMascot(size: 60, withFocusGlow: true),
            ),
          );
        }

        if (widget.viewModel.errorMessage != null) {
          return Scaffold(
            backgroundColor: OneWalletColors.bgCanvas,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const StarMascot(size: 56),
                    const SizedBox(height: 14),
                    Text(
                      widget.viewModel.errorMessage!,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: widget.viewModel.initialize,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final p = OneWalletPalette.of(context);
        // Persistent diagonal silk canvas across ALL 4 tabs (Dark & Light!)
        final canvasIntensity = _tabIndex == 0 ? 1.0 : 0.80;

        return Scaffold(
          backgroundColor: p.bgCanvas,
          body: DiagonalAmbientCanvas(
            mood: widget.viewModel.activeMood,
            intensity: canvasIntensity,
            child: Stack(
              children: [
                SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      // Minimal Top Bar: Settings (left) & Statistics (right)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 10, 18, 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Tooltip(
                              message: 'Pengaturan',
                              child: Material(
                                color: p.iconCircleBg,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  onTap: _openSettings,
                                  customBorder: const CircleBorder(),
                                  child: SizedBox(
                                    width: 42,
                                    height: 42,
                                    child: Icon(
                                      SolarIconsOutline.tuning_2,
                                      size: 19,
                                      color: p.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Tooltip(
                                  message: 'Auto-Catat Notifikasi',
                                  child: Material(
                                    color: p.iconCircleBg,
                                    shape: const CircleBorder(),
                                    child: InkWell(
                                      onTap: _openAutoCapture,
                                      customBorder: const CircleBorder(),
                                      child: SizedBox(
                                        width: 42,
                                        height: 42,
                                        child: Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            Icon(
                                              SolarIconsOutline.bellBing,
                                              size: 18,
                                              color: widget.viewModel
                                                      .autoCaptureEnabled
                                                  ? widget.viewModel.activeMood
                                                      .accentFor(p.isLight)
                                                  : p.textSecondary,
                                            ),
                                            if (widget.viewModel
                                                .autoCaptureEnabled)
                                              Positioned(
                                                right: 10,
                                                top: 10,
                                                child: Container(
                                                  width: 7,
                                                  height: 7,
                                                  decoration: BoxDecoration(
                                                    color: OneWalletColors
                                                        .walletCash,
                                                    shape: BoxShape.circle,
                                                    border: Border.all(
                                                      color: p.bgCanvas,
                                                      width: 1.2,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Tooltip(
                                  message: 'Statistik',
                                  child: Material(
                                    color: p.iconCircleBg,
                                    shape: const CircleBorder(),
                                    child: InkWell(
                                      onTap: _openAnalytics,
                                      customBorder: const CircleBorder(),
                                      child: SizedBox(
                                        width: 42,
                                        height: 42,
                                        child: Center(
                                          child: StatusDotMatrixGlyph(
                                            color: p.walletCash,
                                            size: 16,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 240),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, anim) {
                            return FadeTransition(
                              opacity: anim,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0, 0.03),
                                  end: Offset.zero,
                                ).animate(anim),
                                child: child,
                              ),
                            );
                          },
                          child: KeyedSubtree(
                            key: ValueKey(_tabIndex),
                            child: switch (_tabIndex) {
                              0 => HomeBalanceView(
                                  viewModel: widget.viewModel,
                                  onOpenRecord: (mode, {initialText = ''}) =>
                                      _openRecordExpenses(
                                    mode: mode,
                                    initialText: initialText,
                                  ),
                                  onOpenAnalytics: _openAnalytics,
                                  onOpenCardsTab: () =>
                                      setState(() => _tabIndex = 1),
                                  onOpenHistoryTab: () =>
                                      setState(() => _tabIndex = 2),
                                ),
                              1 => CardsAndSubsView(
                                  viewModel: widget.viewModel,
                                  onQuickRecordNote: (note) =>
                                      _openRecordExpenses(
                                    mode: CaptureInputMode.type,
                                    initialText: note,
                                  ),
                                ),
                              2 => TransactionsHistoryView(
                                  viewModel: widget.viewModel,
                                  onOpenAnalytics: _openAnalytics,
                                  onQuickRecord: () => _openRecordExpenses(),
                                ),
                              _ => BooksView(
                                  viewModel: widget.viewModel,
                                  onRunRoutineNote: (note) =>
                                      _openRecordExpenses(
                                    mode: CaptureInputMode.type,
                                    initialText: note,
                                  ),
                                ),
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Floating iPhone-style Liquid Glass 5-Menu Capsule Dock
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: LiquidGlassBottomDock(
                    selectedIndex: _tabIndex,
                    mood: widget.viewModel.activeMood,
                    onSelectTab: (idx) => setState(() => _tabIndex = idx),
                    onTapAdd: () => _openRecordExpenses(),
                    onLongPressAdd: _openCaptureModePicker,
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
