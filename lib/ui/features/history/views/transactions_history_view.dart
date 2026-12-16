import 'package:material_ui/material_ui.dart';
import 'package:solar_icons/solar_icons.dart';
import '../../../../domain/models/wallet_models.dart';
import '../../../core/theme/one_wallet_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../../core/widgets/one_wallet_widgets.dart';
import '../../shell/view_models/wallet_view_model.dart';

class TransactionsHistoryView extends StatefulWidget {
  const TransactionsHistoryView({
    super.key,
    required this.viewModel,
    required this.onOpenAnalytics,
    required this.onQuickRecord,
  });

  final WalletViewModel viewModel;
  final VoidCallback onOpenAnalytics;
  final VoidCallback onQuickRecord;

  @override
  State<TransactionsHistoryView> createState() =>
      _TransactionsHistoryViewState();
}

class _TransactionsHistoryViewState extends State<TransactionsHistoryView> {
  String _query = '';
  final Set<String> _collapsedGroups = {};

  void _toggleGroup(String id) {
    setState(() {
      if (_collapsedGroups.contains(id)) {
        _collapsedGroups.remove(id);
      } else {
        _collapsedGroups.add(id);
      }
    });
  }

  Future<void> _showTransactionActions(ExpenseTransaction tx) async {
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
                tx.title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${CurrencyFormatter.formatRupiah(tx.amount)} · ${tx.cardName ?? tx.wallet.label} · ${CurrencyFormatter.formatFullDate(tx.date)}',
                style: TextStyle(
                  fontSize: 13,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              if (!tx.isIncome) ...[
                OneUiSurfaceCard(
                  onTap: () {
                    Navigator.of(context).pop();
                    _pickCategory(tx);
                  },
                  borderRadius: 16,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  color: p.bgSurfaceElevated,
                  child: Row(
                    children: [
                      Icon(SolarIconsOutline.tag, size: 19, color: p.textPrimary),
                      const SizedBox(width: 12),
                      Text(
                        'Ubah Kategori',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
              OneUiSurfaceCard(
                onTap: () async {
                  Navigator.of(context).pop();
                  await widget.viewModel.deleteTransaction(tx.id);
                },
                borderRadius: 16,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                color: OneWalletColors.statusError.withValues(alpha: 0.14),
                child: const Row(
                  children: [
                    Icon(
                      SolarIconsOutline.trashBinTrash,
                      size: 19,
                      color: OneWalletColors.statusError,
                    ),
                    SizedBox(width: 12),
                    Text(
                      'Hapus',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: OneWalletColors.statusError,
                      ),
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

  Future<void> _pickCategory(ExpenseTransaction tx) async {
    final cats = widget.viewModel.categories;
    final picked = await showModalBottomSheet<CategoryItem>(
      context: context,
      builder: (context) {
        final p = OneWalletPalette.of(context);
        return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Kategori',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 360),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: cats.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final cat = cats[i];
                    return OneUiSurfaceCard(
                      onTap: () => Navigator.of(context).pop(cat),
                      borderRadius: 16,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      color: p.bgSurfaceElevated,
                      child: Row(
                        children: [
                          CategoryIconBadge(
                            iconKey: cat.iconKey,
                            colorHex: cat.colorHex,
                            size: 32,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '${cat.name} · ${cat.groupName}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: p.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
      },
    );
    if (picked != null) {
      await widget.viewModel.updateTransactionCategory(
        transactionId: tx.id,
        category: picked,
      );
    }
  }

  Future<void> _exportExcel() async {
    try {
      final result = await widget.viewModel.exportActiveBookToExcel();
      if (result != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('Excel siap: ${result.fileName}'),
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
    final hidden = widget.viewModel.hideBalances;
    final all = widget.viewModel.transactions;
    final filtered = _query.trim().isEmpty
        ? all
        : all.where((t) {
            final q = _query.trim().toLowerCase();
            return t.title.toLowerCase().contains(q) ||
                t.categoryName.toLowerCase().contains(q) ||
                (t.shopName?.toLowerCase().contains(q) ?? false) ||
                (t.cardName?.toLowerCase().contains(q) ?? false);
          }).toList();

    final Map<String, List<ExpenseTransaction>> byDate = {};
    for (final tx in filtered) {
      final key = '${tx.date.year}-${tx.date.month}-${tx.date.day}';
      byDate.putIfAbsent(key, () => []).add(tx);
    }
    final dateBuckets = byDate.values.toList()
      ..sort((a, b) => b.first.date.compareTo(a.first.date));

    final p = OneWalletPalette.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 118),
      children: [
        // Keuangan Anda + Excel + Detail >
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Keuangan Anda',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Material(
                  color: p.isLight
                      ? const Color(0xFFE7F6EC)
                      : const Color(0xFF15291E),
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    onTap: widget.viewModel.isExportingExcel
                        ? null
                        : _exportExcel,
                    borderRadius: BorderRadius.circular(999),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            SolarIconsOutline.downloadMinimalistic,
                            size: 13.5,
                            color: p.isLight
                                ? const Color(0xFF15803D)
                                : const Color(0xFF4ADE80),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            widget.viewModel.isExportingExcel
                                ? 'Menyimpan...'
                                : 'Excel',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: p.isLight
                                  ? const Color(0xFF15803D)
                                  : const Color(0xFF4ADE80),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Material(
                  color: p.bgSurface,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    onTap: widget.onOpenAnalytics,
                    borderRadius: BorderRadius.circular(999),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Detail',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 3),
                          Icon(
                            SolarIconsOutline.altArrowRight,
                            size: 14,
                            color: p.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),

        Row(
          children: [
            Expanded(
              child: OneUiSurfaceCard(
                borderRadius: 20,
                padding: const EdgeInsets.all(14),
                mascotWatermark: true,
                mascotSize: 54,
                mascotOpacity: 0.08,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: OneWalletColors.walletCash
                            .withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        SolarIconsBold.wadOfMoney,
                        size: 18,
                        color: OneWalletColors.walletCash,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Pemasukan',
                      style: TextStyle(
                        fontSize: 12,
                        color: p.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        hidden
                            ? 'Rp ••••••'
                            : CurrencyFormatter.formatRupiah(
                                widget.viewModel.totalIncomeThisMonth,
                              ),
                        style: OneWalletTheme.tabularStyle(
                          TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OneUiSurfaceCard(
                onTap: widget.onOpenAnalytics,
                borderRadius: 20,
                padding: const EdgeInsets.all(14),
                mascotWatermark: true,
                mascotSize: 54,
                mascotOpacity: 0.08,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD9697C).withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        SolarIconsBold.billList,
                        size: 18,
                        color: Color(0xFFE68A9A),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Pengeluaran',
                      style: TextStyle(
                        fontSize: 12,
                        color: p.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        hidden
                            ? 'Rp ••••••'
                            : CurrencyFormatter.formatRupiah(
                                widget.viewModel.totalSpentThisMonth,
                              ),
                        style: OneWalletTheme.tabularStyle(
                          TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        TextField(
          onChanged: (v) => setState(() => _query = v),
          style: TextStyle(fontSize: 14, color: p.textPrimary),
          decoration: InputDecoration(
            hintText: 'Cari transaksi',
            prefixIcon: Icon(
              SolarIconsOutline.magnifier,
              size: 18,
              color: p.textSecondary,
            ),
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),

        const SizedBox(height: 16),

        if (dateBuckets.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 52),
            child: Column(
              children: [
                const StarMascot(size: 58, opacity: 0.85),
                const SizedBox(height: 12),
                Text(
                  _query.isEmpty ? 'Belum ada transaksi' : 'Tidak ditemukan',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: p.textSecondary,
                  ),
                ),
              ],
            ),
          )
        else
          ...dateBuckets.map((items) {
            final date = items.first.date;
            final netDay = items.fold<int>(
              0,
              (s, t) => s + (t.isIncome ? t.amount : -t.amount),
            );

            final Map<String, List<ExpenseTransaction>> receiptGroups = {};
            final List<ExpenseTransaction> standalone = [];
            for (final tx in items) {
              if (tx.receiptGroupId != null &&
                  tx.shopName != null &&
                  tx.shopName!.isNotEmpty) {
                receiptGroups
                    .putIfAbsent(tx.receiptGroupId!, () => [])
                    .add(tx);
              } else {
                standalone.add(tx);
              }
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          CurrencyFormatter.formatFullDate(date),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: p.textSecondary,
                          ),
                        ),
                        Text(
                          hidden
                              ? 'Rp ••••••'
                              : '${netDay >= 0 ? '+' : '-'} ${CurrencyFormatter.formatRupiah(netDay.abs())}',
                          style: OneWalletTheme.tabularStyle(
                            TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: netDay >= 0
                                  ? p.walletCash
                                  : p.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  OneUiSurfaceCard(
                    borderRadius: 20,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Column(
                      children: [
                        ...receiptGroups.entries.map((entry) {
                          final grpItems = entry.value;
                          final grpTotal =
                              grpItems.fold<int>(0, (s, t) => s + t.amount);
                          final expanded =
                              !_collapsedGroups.contains(entry.key);
                          final shopName = grpItems.first.shopName!;
                          final hasLogo =
                              BrandLogoHelper.assetPathForName(shopName) !=
                                  null;
                          return Container(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: p.bgSurfaceElevated,
                              borderRadius: BorderRadius.circular(16),
                              border: p.isLight
                                  ? Border.all(
                                      color: p.hairlineSubtle,
                                      width: 0.8,
                                    )
                                  : null,
                            ),
                            child: Column(
                              children: [
                                InkWell(
                                  onTap: () => _toggleGroup(entry.key),
                                  borderRadius: BorderRadius.circular(10),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        padding: hasLogo
                                            ? const EdgeInsets.all(5)
                                            : EdgeInsets.zero,
                                        decoration: BoxDecoration(
                                          color: hasLogo
                                              ? Colors.white
                                                  .withValues(alpha: 0.94)
                                              : p.bgSurfaceSolid,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Center(
                                          child: BrandLogoWidget(
                                            name: shopName,
                                            height: 18,
                                            maxWidth: 26,
                                            fallbackIcon:
                                                SolarIconsOutline.shop,
                                            fallbackColor: p.textPrimary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              shopName,
                                              style: TextStyle(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w600,
                                                color: p.textPrimary,
                                              ),
                                            ),
                                            Text(
                                              '${grpItems.length} item',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: p.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        hidden
                                            ? 'Rp ••••••'
                                            : '- ${CurrencyFormatter.formatRupiah(grpTotal)}',
                                        style: OneWalletTheme.tabularStyle(
                                          TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: p.textPrimary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(
                                        expanded
                                            ? SolarIconsOutline.altArrowUp
                                            : SolarIconsOutline.altArrowDown,
                                        size: 16,
                                        color: p.textSecondary,
                                      ),
                                    ],
                                  ),
                                ),
                                if (expanded) ...[
                                  const SizedBox(height: 6),
                                  const Divider(height: 1),
                                  ...grpItems.map(
                                    (tx) => _buildTxRow(tx, hidden, p),
                                  ),
                                ],
                              ],
                            ),
                          );
                        }),
                        ...standalone.map((tx) => _buildTxRow(tx, hidden, p)),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildTxRow(
    ExpenseTransaction tx,
    bool hidden,
    OneWalletPalette p,
  ) {
    final colorHex = widget.viewModel.colorForCategoryName(tx.categoryName);
    final iconKey = tx.isIncome
        ? 'income'
        : widget.viewModel.iconKeyForCategoryName(tx.categoryName);
    final hasCardLogo = BrandLogoHelper.assetPathForName(tx.cardName) != null;

    return InkWell(
      onTap: () => _showTransactionActions(tx),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
        child: Row(
          children: [
            CategoryIconBadge(
              iconKey: iconKey,
              colorHex: colorHex,
              size: 38,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tx.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      if (tx.cardName != null && hasCardLogo) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: BrandLogoWidget(
                            name: tx.cardName!,
                            height: 10,
                            maxWidth: 28,
                          ),
                        ),
                        const SizedBox(width: 6),
                      ] else if (tx.cardName != null) ...[
                        Text(
                          '${tx.cardName} · ',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                      Flexible(
                        child: Text(
                          tx.categoryName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: tx.isUncategorized
                                ? OneWalletColors.statusWarn
                                : p.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  hidden
                      ? 'Rp ••••••'
                      : '${tx.isIncome ? '+' : '-'} ${CurrencyFormatter.formatRupiah(tx.amount)}',
                  style: OneWalletTheme.tabularStyle(
                    TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: tx.isIncome ? p.walletCash : p.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    WalletDotGlyph(wallet: tx.wallet, size: 7),
                    const SizedBox(width: 4),
                    Text(
                      tx.wallet.label,
                      style: TextStyle(
                        fontSize: 10.5,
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
    );
  }
}
