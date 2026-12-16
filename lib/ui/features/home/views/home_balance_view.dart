import 'package:material_ui/material_ui.dart';
import 'package:solar_icons/solar_icons.dart';
import '../../../../domain/models/wallet_models.dart';
import '../../../core/theme/one_wallet_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../../core/widgets/one_wallet_widgets.dart';
import '../../record/view_models/record_expenses_view_model.dart';
import '../../shell/view_models/wallet_view_model.dart';

class HomeBalanceView extends StatelessWidget {
  const HomeBalanceView({
    super.key,
    required this.viewModel,
    required this.onOpenRecord,
    required this.onOpenAnalytics,
    required this.onOpenCardsTab,
    required this.onOpenHistoryTab,
  });

  final WalletViewModel viewModel;
  final void Function(CaptureInputMode mode, {String initialText}) onOpenRecord;
  final VoidCallback onOpenAnalytics;
  final VoidCallback onOpenCardsTab;
  final VoidCallback onOpenHistoryTab;

  Future<void> _showBookPicker(BuildContext context) async {
    final books = viewModel.books;
    final activeId = viewModel.activeBook?.id;
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        final p = OneWalletPalette.of(context);
        return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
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
              const SizedBox(height: 14),
              Text(
                'Pilih Buku',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              ...books.map(
                (b) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OneUiSurfaceCard(
                    onTap: () async {
                      Navigator.of(context).pop();
                      await viewModel.selectBook(b.id);
                    },
                    borderRadius: 16,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    color: b.id == activeId
                        ? p.bgSurfaceElevated
                        : p.bgCanvas,
                    borderColor:
                        b.id == activeId ? p.hairline : p.hairlineSubtle,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b.kind.label,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.0,
                                color: p.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              b.name,
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                                color: p.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        if (b.id == activeId)
                          const Icon(
                            SolarIconsBold.checkCircle,
                            size: 18,
                            color: OneWalletColors.walletCash,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      },
    );
  }

  /// Dedicated Cash / Digital Wallet Detail & Budget Sheet (fixes bug where tapping opened Settings).
  Future<void> _showWalletQuickSheet(
    BuildContext context,
    WalletSource wallet,
  ) async {
    final book = viewModel.activeBook;
    if (book == null) return;

    final isCash = wallet == WalletSource.cash;
    final budget = isCash ? book.cashBudget : book.digitalBudget;
    final pool = isCash ? viewModel.cashPool : viewModel.digitalPool;
    final spent =
        isCash ? viewModel.cashSpentThisMonth : viewModel.digitalSpentThisMonth;
    final remaining =
        isCash ? viewModel.cashRemaining : viewModel.digitalRemaining;
    final walletTx = viewModel
        .transactionsForMonth(DateTime.now())
        .where((t) => !t.isIncome && t.wallet == wallet)
        .take(4)
        .toList();
    final relatedCards =
        viewModel.cards.where((c) => c.wallet == wallet).toList();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final p = OneWalletPalette.of(context);
        return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
                  WalletDotGlyph(wallet: wallet, size: 11),
                  const SizedBox(width: 9),
                  Text(
                    isCash ? 'CASH' : 'DIGITAL',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: p.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      _showSingleWalletBudgetDialog(context, wallet, budget);
                    },
                    icon: const Icon(SolarIconsOutline.pen2, size: 15),
                    label: const Text('Atur Budget'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              OneUiSurfaceCard(
                color: p.bgCanvas,
                borderColor: p.hairlineSubtle,
                borderRadius: 20,
                padding: const EdgeInsets.all(16),
                mascotWatermark: true,
                mascotSize: 64,
                mascotOpacity: 0.10,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sisa Bulan Ini',
                      style: TextStyle(
                        fontSize: 12,
                        color: p.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      viewModel.hideBalances
                          ? 'Rp ••••••'
                          : CurrencyFormatter.formatRupiah(remaining),
                      style: OneWalletTheme.tabularStyle(
                        TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: remaining < 0
                              ? OneWalletColors.statusError
                              : p.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      viewModel.hideBalances
                          ? 'Terpakai Rp ••••••'
                          : 'Terpakai ${CurrencyFormatter.formatRupiah(spent)} dari ${CurrencyFormatter.formatRupiah(pool)}',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              if (relatedCards.isNotEmpty) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: relatedCards.map((c) {
                    final hasLogo =
                        BrandLogoHelper.assetPathForName(c.name) != null;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: p.bgSurfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: p.hairlineSubtle),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (hasLogo) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: BrandLogoWidget(
                                name: c.name,
                                height: 11,
                                maxWidth: 30,
                              ),
                            ),
                            const SizedBox(width: 7),
                          ] else ...[
                            const Icon(
                              SolarIconsBold.walletMoney,
                              size: 14,
                              color: OneWalletColors.walletCash,
                            ),
                            const SizedBox(width: 6),
                          ],
                          Text(
                            viewModel.hideBalances
                                ? 'Rp ••••••'
                                : CurrencyFormatter.formatRupiah(c.balance),
                            style: OneWalletTheme.tabularStyle(
                              TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],

              if (walletTx.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'TERAKHIR',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                ...walletTx.map(
                  (tx) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        CategoryIconBadge(
                          iconKey: viewModel.iconKeyForCategoryName(
                            tx.categoryName,
                          ),
                          colorHex: viewModel.colorForCategoryName(
                            tx.categoryName,
                          ),
                          size: 32,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            tx.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          viewModel.hideBalances
                              ? 'Rp ••••••'
                              : '- ${CurrencyFormatter.formatRupiah(tx.amount)}',
                          style: OneWalletTheme.tabularStyle(
                            TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  viewModel.setDefaultWallet(wallet);
                  onOpenRecord(CaptureInputMode.type);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: p.textPrimary,
                  foregroundColor:
                      p.isLight ? Colors.white : OneWalletColors.bgPitch,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(SolarIconsOutline.penNewSquare, size: 18),
                label: Text(
                  isCash ? 'Catat Cash' : 'Catat Digital',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      );
      },
    );
  }

  Future<void> _showSingleWalletBudgetDialog(
    BuildContext context,
    WalletSource wallet,
    int currentBudget,
  ) async {
    final ctrl = TextEditingController(
      text: currentBudget > 0 ? '$currentBudget' : '',
    );
    final isCash = wallet == WalletSource.cash;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isCash ? 'Budget Cash' : 'Budget Digital'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Nominal (Rp)',
            hintText: '0',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              final raw = ctrl.text.replaceAll(RegExp(r'[^0-9]'), '');
              final val = raw.isEmpty ? 0 : (int.tryParse(raw) ?? currentBudget);
              await viewModel.updateActiveBookSettings(
                cashBudget: isCash ? val : null,
                digitalBudget: isCash ? null : val,
              );
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _showQuickBudgetDialog(
    BuildContext context,
    WalletBook book,
  ) async {
    final cashCtrl = TextEditingController(
      text: book.cashBudget > 0 ? '${book.cashBudget}' : '',
    );
    final digitalCtrl = TextEditingController(
      text: book.digitalBudget > 0 ? '${book.digitalBudget}' : '',
    );
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Atur Budget'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: cashCtrl,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Budget Cash (Rp)',
                hintText: '0',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: digitalCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Budget Digital (Rp)',
                hintText: '0',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              final cRaw = cashCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
              final dRaw = digitalCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
              final cashVal = cRaw.isEmpty ? 0 : (int.tryParse(cRaw) ?? 0);
              final digitalVal = dRaw.isEmpty ? 0 : (int.tryParse(dRaw) ?? 0);
              await viewModel.updateActiveBookSettings(
                cashBudget: cashVal,
                digitalBudget: digitalVal,
              );
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    final book = viewModel.activeBook;
    if (book == null) return const SizedBox.shrink();

    final isBalanceMode = viewModel.balanceDisplayMode == 0;
    final heroAmount = isBalanceMode
        ? viewModel.totalRemaining
        : viewModel.totalSpentThisMonth;
    final heroLabel = isBalanceMode ? 'BALANCE' : 'SPENT';
    final hidden = viewModel.hideBalances;
    final totalPool = viewModel.totalPool;
    final spentPct = totalPool <= 0
        ? 0
        : ((viewModel.totalSpentThisMonth / totalPool) * 100)
            .round()
            .clamp(0, 999);
    final recentTx = viewModel.transactions.take(3).toList();

    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        // Subtle atmospheric background mascot silhouette on far left edge
        Positioned(
          left: -56,
          top: 120,
          child: IgnorePointer(
            child: StarMascot(
              size: 156,
              opacity: p.isLight ? 0.10 : 0.06,
              angle: 0.24,
            ),
          ),
        ),

        ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 118),
          children: [
            // Row 1: Book Selector Pill + Quick Hide-Balance Eye Toggle
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Material(
                  color: p.bgPill,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    onTap: () => _showBookPicker(context),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: p.hairlineSubtle,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const StarMascot(size: 16),
                          const SizedBox(width: 7),
                          Text(
                            book.name,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Icon(
                            SolarIconsOutline.altArrowDown,
                            size: 13,
                            color: p.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Material(
                  color: p.bgPill,
                  shape: const CircleBorder(),
                  child: InkWell(
                    onTap: viewModel.toggleHideBalances,
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: p.hairlineSubtle,
                        ),
                      ),
                      child: Icon(
                        hidden
                            ? SolarIconsOutline.eyeClosed
                            : SolarIconsOutline.eye,
                        size: 17,
                        color: p.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Row 2: One UI Asymmetric Hero — Left Balance + Right Signature Blue Star Mascot!
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        onTap: viewModel.toggleBalanceDisplayMode,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                heroLabel,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.5,
                                  color: p.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Icon(
                                SolarIconsOutline.transferHorizontal,
                                size: 13,
                                color: p.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: onOpenAnalytics,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 240),
                          transitionBuilder: (child, anim) {
                            return FadeTransition(
                              opacity: anim,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0, 0.16),
                                  end: Offset.zero,
                                ).animate(
                                  CurvedAnimation(
                                    parent: anim,
                                    curve: Curves.easeOutCubic,
                                  ),
                                ),
                                child: child,
                              ),
                            );
                          },
                          child: FittedBox(
                            key: ValueKey('$heroLabel-$hidden-$heroAmount'),
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  'Rp ',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w500,
                                    color: p.textSecondary,
                                  ),
                                ),
                                Text(
                                  hidden
                                      ? '••••••'
                                      : CurrencyFormatter.formatNumberOnly(
                                          heroAmount,
                                        ),
                                  style: OneWalletTheme.tabularStyle(
                                    TextStyle(
                                      fontSize: 38,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -1.1,
                                      color: (!hidden && heroAmount < 0)
                                          ? OneWalletColors.statusError
                                          : p.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (totalPool <= 0)
                        InkWell(
                          onTap: () => _showQuickBudgetDialog(context, book),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: p.bgPill,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: p.hairlineSubtle),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  SolarIconsOutline.pen2,
                                  size: 12,
                                  color: p.accentBlue,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Atur Budget',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: p.accentBlue,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: p.bgPill,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '$spentPct%',
                                style: OneWalletTheme.tabularStyle(
                                  TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: spentPct >= 90
                                        ? OneWalletColors.statusError
                                        : p.accentBlue,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                hidden
                                    ? 'Rp ••••••'
                                    : '${CurrencyFormatter.formatRupiah(viewModel.totalSpentThisMonth)} / ${CurrencyFormatter.formatRupiah(totalPool)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: p.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                // Signature Interactive Blue Star Mascot Hero Companion with lively float & tap bounce!
                BouncyTap(
                  onTap: onOpenAnalytics,
                  pressedScale: 0.88,
                  child: const StarMascot(
                    size: 86,
                    withFocusGlow: true,
                    angle: -0.06,
                    animateFloat: true,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Row 3: Unified OneWallet Budget Capsule (2-row micro-dot bar + Split Cash / Digital)
            OneUiReveal(
              delayMs: 70,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  decoration: BoxDecoration(
                    color: p.bgGlassCard,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: p.hairlineSubtle,
                      width: 0.8,
                    ),
                  ),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                        child: WalletSegmentedBar(
                          cashRemaining: viewModel.cashRemaining,
                          digitalRemaining: viewModel.digitalRemaining,
                          totalBudget: totalPool,
                        ),
                      ),
                      const Divider(height: 1),
                      IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(
                              child: _SplitWalletTile(
                                wallet: WalletSource.cash,
                                remaining: viewModel.cashRemaining,
                                budget: viewModel.cashPool,
                                hidden: hidden,
                                onTap: () => _showWalletQuickSheet(
                                  context,
                                  WalletSource.cash,
                                ),
                              ),
                            ),
                            VerticalDivider(
                              width: 1,
                              thickness: 1,
                              color: p.hairlineSubtle,
                            ),
                            Expanded(
                              child: _SplitWalletTile(
                                wallet: WalletSource.digital,
                                remaining: viewModel.digitalRemaining,
                                budget: viewModel.digitalPool,
                                hidden: hidden,
                                onTap: () => _showWalletQuickSheet(
                                  context,
                                  WalletSource.digital,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14),

            // Row 4: Quick Cards & Subscriptions Pulse Row
            Row(
              children: [
                Expanded(
                  child: OneUiSurfaceCard(
                    onTap: onOpenCardsTab,
                    borderRadius: 20,
                    color: p.isLight ? p.bgSurface : const Color(0x5C07090D),
                    borderColor: p.hairlineSubtle,
                    padding: const EdgeInsets.all(14),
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
                            SolarIconsOutline.card,
                            size: 17,
                            color: p.accentBlue,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${viewModel.cards.length} Kartu',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: p.textSecondary,
                                ),
                              ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  hidden
                                      ? 'Rp ••••••'
                                      : CurrencyFormatter.formatRupiah(
                                          viewModel.totalCardsBalance,
                                        ),
                                  style: OneWalletTheme.tabularStyle(
                                    TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OneUiSurfaceCard(
                    onTap: onOpenCardsTab,
                    borderRadius: 20,
                    color: p.isLight ? p.bgSurface : const Color(0x5C07090D),
                    borderColor: p.hairlineSubtle,
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: p.bgSurfaceElevated,
                            shape: BoxShape.circle,
                          ),
                          child: viewModel.subscriptions.isNotEmpty
                              ? Center(
                                  child: BrandLogoWidget(
                                    name: viewModel.subscriptions.first.name,
                                    height: 16,
                                    maxWidth: 20,
                                    fallbackIcon: SolarIconsOutline.restart,
                                  ),
                                )
                              : Icon(
                                  SolarIconsOutline.restart,
                                  size: 16,
                                  color: p.textSecondary,
                                ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${viewModel.subscriptions.length} Langganan',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: p.textSecondary,
                                ),
                              ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  hidden
                                      ? 'Rp ••••••'
                                      : '${CurrencyFormatter.formatRupiah(viewModel.totalMonthlySubscriptions)}/bln',
                                  style: OneWalletTheme.tabularStyle(
                                    TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Row 5: Latest Activity Mini Card (uniquely OneWallet)
            OneUiSurfaceCard(
              borderRadius: 22,
              color: p.isLight ? p.bgSurface : const Color(0x5C07090D),
              borderColor: p.hairlineSubtle,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              mascotWatermark: recentTx.isEmpty,
              mascotSize: 66,
              mascotOpacity: 0.14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'TERBARU',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.2,
                          color: p.textSecondary,
                        ),
                      ),
                      InkWell(
                        onTap: onOpenHistoryTab,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Semua',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: p.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                SolarIconsOutline.altArrowRight,
                                size: 13,
                                color: p.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (recentTx.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Row(
                        children: [
                          StarMascot(size: 32),
                          SizedBox(width: 12),
                          Text(
                            'Belum ada transaksi',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: OneWalletColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...recentTx.map(
                      (tx) => InkWell(
                        onTap: onOpenHistoryTab,
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Row(
                            children: [
                              CategoryIconBadge(
                                iconKey: tx.isIncome
                                    ? 'income'
                                    : viewModel.iconKeyForCategoryName(
                                        tx.categoryName,
                                      ),
                                colorHex: viewModel.colorForCategoryName(
                                  tx.categoryName,
                                ),
                                size: 34,
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tx.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      tx.cardName != null
                                          ? '${tx.cardName} · ${tx.categoryName}'
                                          : tx.categoryName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: OneWalletColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                                Text(
                                  hidden
                                      ? 'Rp ••••••'
                                      : '${tx.isIncome ? '+' : '-'} ${CurrencyFormatter.formatRupiah(tx.amount)}',
                                  style: OneWalletTheme.tabularStyle(
                                    TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: tx.isIncome
                                          ? p.walletCash
                                          : p.textPrimary,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SplitWalletTile extends StatelessWidget {
  const _SplitWalletTile({
    required this.wallet,
    required this.remaining,
    required this.budget,
    required this.hidden,
    required this.onTap,
  });

  final WalletSource wallet;
  final int remaining;
  final int budget;
  final bool hidden;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    final label = wallet == WalletSource.cash ? 'CASH' : 'DIGITAL';
    return InkWell(
      onTap: onTap,
      splashColor: (p.isLight ? Colors.black : Colors.white)
          .withValues(alpha: 0.05),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            right: -14,
            bottom: -16,
            child: IgnorePointer(
              child: StarMascot(
                size: 48,
                opacity: p.isLight ? 0.12 : 0.07,
                angle: -0.22,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    WalletDotGlyph(wallet: wallet, size: 8),
                    const SizedBox(width: 7),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.0,
                        color: p.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      SolarIconsOutline.altArrowRight,
                      size: 13,
                      color: p.textMuted,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        'Rp ',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: p.textMuted,
                        ),
                      ),
                      Text(
                        hidden
                            ? '••••••'
                            : CurrencyFormatter.formatNumberOnly(remaining),
                        style: OneWalletTheme.tabularStyle(
                          TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: (!hidden && remaining < 0)
                                ? OneWalletColors.statusError
                                : p.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  hidden
                      ? 'of Rp••••••'
                      : budget <= 0
                          ? 'Atur budget'
                          : 'of ${CurrencyFormatter.formatRupiah(budget)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: p.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
