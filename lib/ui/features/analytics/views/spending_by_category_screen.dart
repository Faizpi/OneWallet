import 'package:material_ui/material_ui.dart';
import 'package:solar_icons/solar_icons.dart';
import '../../../../domain/models/wallet_models.dart';
import '../../../core/theme/one_wallet_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/one_wallet_widgets.dart';
import '../../shell/view_models/wallet_view_model.dart';

class SpendingByCategoryScreen extends StatefulWidget {
  const SpendingByCategoryScreen({
    super.key,
    required this.viewModel,
  });

  final WalletViewModel viewModel;

  @override
  State<SpendingByCategoryScreen> createState() =>
      _SpendingByCategoryScreenState();
}

class _SpendingByCategoryScreenState extends State<SpendingByCategoryScreen> {
  late DateTime _selectedMonth;
  int? _selectedDay;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = DateTime(now.year, now.month, 1);
  }

  void _shiftMonth(int delta) {
    setState(() {
      _selectedMonth = DateTime(
        _selectedMonth.year,
        _selectedMonth.month + delta,
        1,
      );
      _selectedDay = null;
    });
  }

  Future<void> _openMissingCategoryFixSheet(
    List<ExpenseTransaction> uncategorized,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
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
                'Missing category',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 340),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: uncategorized.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final tx = uncategorized[i];
                    return OneUiSurfaceCard(
                      onTap: () async {
                        Navigator.of(context).pop();
                        await _pickCategoryForTx(tx);
                      },
                      borderRadius: 16,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      color: p.bgSurfaceElevated,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tx.title,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: p.textPrimary,
                                  ),
                                ),
                                Text(
                                  CurrencyFormatter.formatFullDate(tx.date),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: p.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            CurrencyFormatter.formatRupiah(tx.amount),
                            style: OneWalletTheme.tabularStyle(
                              TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            SolarIconsOutline.altArrowRight,
                            size: 15,
                            color: p.textSecondary,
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
  }

  Future<void> _pickCategoryForTx(ExpenseTransaction tx) async {
    final chosen = await showModalBottomSheet<CategoryItem>(
      context: context,
      builder: (context) {
        final p = OneWalletPalette.of(context);
        final cats = widget.viewModel.categories;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.title,
                  style: TextStyle(
                    fontSize: 17,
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
                            Expanded(
                              child: Text(
                                '${cat.name} · ${cat.groupName}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: p.textPrimary,
                                ),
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

    if (chosen != null) {
      await widget.viewModel.updateTransactionCategory(
        transactionId: tx.id,
        category: chosen,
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
        final allMonthTx = widget.viewModel.transactionsForMonth(_selectedMonth);
        final monthTx = allMonthTx.where((t) => !t.isIncome).toList();
        final total = monthTx.fold<int>(0, (s, t) => s + t.amount);
        final breakdown =
            widget.viewModel.categoryBreakdownForMonth(_selectedMonth);
        final uncategorized = monthTx.where((t) => t.isUncategorized).toList();

        return Scaffold(
          backgroundColor: p.bgCanvas,
          body: DiagonalAmbientCanvas(
            mood: widget.viewModel.activeMood,
            intensity: 0.78,
            child: SafeArea(
              child: Column(
                children: [
                  Stack(
                    clipBehavior: Clip.hardEdge,
                    children: [
                      Positioned(
                        right: -30,
                        top: 24,
                        child: IgnorePointer(
                          child: StarMascot(
                            size: 124,
                            opacity: p.isLight ? 0.16 : 0.11,
                            angle: -0.22,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
                        child: Column(
                          children: [
                            Row(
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
                                        SolarIconsOutline.closeCircle,
                                        size: 19,
                                        color: p.textPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  'STATISTIK',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1.2,
                                    color: p.textPrimary,
                                  ),
                                ),
                                const Spacer(),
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
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            SolarIconsOutline
                                                .downloadMinimalistic,
                                            size: 14,
                                            color: p.isLight
                                                ? const Color(0xFF15803D)
                                                : const Color(0xFF4ADE80),
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            widget.viewModel.isExportingExcel
                                                ? 'Proses...'
                                                : 'Export Excel',
                                            style: TextStyle(
                                              fontSize: 11.5,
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
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                IconButton(
                                  onPressed: () => _shiftMonth(-1),
                                  icon: Icon(
                                    SolarIconsOutline.altArrowLeft,
                                    size: 16,
                                    color: p.textSecondary,
                                  ),
                                ),
                                Text(
                                  CurrencyFormatter.formatMonthYear(
                                    _selectedMonth,
                                  ),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1.4,
                                    color: p.textSecondary,
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => _shiftMonth(1),
                                  icon: Icon(
                                    SolarIconsOutline.altArrowRight,
                                    size: 16,
                                    color: p.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    'Rp ',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w500,
                                      color: p.textSecondary,
                                    ),
                                  ),
                                  Text(
                                    widget.viewModel.hideBalances
                                        ? '••••••'
                                        : CurrencyFormatter.formatNumberOnly(
                                            total,
                                          ),
                                    style: OneWalletTheme.tabularStyle(
                                      TextStyle(
                                        fontSize: 38,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -0.9,
                                        color: p.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${monthTx.length} transaksi · ${breakdown.length} kategori',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                      children: [
                        if (breakdown.isNotEmpty) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: SizedBox(
                              height: 10,
                              child: Row(
                                children: breakdown.map((item) {
                                  final flex = (item.percentage * 10)
                                      .round()
                                      .clamp(1, 1000);
                                  return Expanded(
                                    flex: flex,
                                    child: Container(
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 1.2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Color(item.colorHex),
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // GitHub / Periodic-Table Style Daily Activity Calendar Heatmap!
                        _PeriodicActivityCalendarCard(
                          month: _selectedMonth,
                          mood: widget.viewModel.activeMood,
                          transactions: allMonthTx,
                          selectedDay: _selectedDay,
                          hideBalances: widget.viewModel.hideBalances,
                          onSelectDay: (day) {
                            setState(() {
                              _selectedDay = _selectedDay == day ? null : day;
                            });
                          },
                        ),

                        const SizedBox(height: 16),

                        if (breakdown.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: Center(
                              child: Column(
                                children: [
                                  const StarMascot(size: 52, opacity: 0.8),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Belum ada pengeluaran bulan ini',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: p.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          OneUiSurfaceCard(
                            borderRadius: 20,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            child: Column(
                              children: breakdown.map((item) {
                                final row = Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                    horizontal: 4,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 9,
                                        height: 9,
                                        decoration: BoxDecoration(
                                          color: Color(item.colorHex),
                                          borderRadius:
                                              BorderRadius.circular(3),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      SizedBox(
                                        width: 40,
                                        child: Text(
                                          '${item.percentage.round()}%',
                                          style: OneWalletTheme.tabularStyle(
                                            TextStyle(
                                              fontSize: 13,
                                              color: p.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          item.groupName,
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w500,
                                            color: item.isMissingCategory
                                                ? p.textSecondary
                                                : p.textPrimary,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        widget.viewModel.hideBalances
                                            ? 'Rp••••••'
                                            : CurrencyFormatter.formatRupiah(
                                                item.amount,
                                              ),
                                        style: OneWalletTheme.tabularStyle(
                                          TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: p.textPrimary,
                                          ),
                                        ),
                                      ),
                                      if (item.isMissingCategory) ...[
                                        const SizedBox(width: 4),
                                        Icon(
                                          SolarIconsOutline.altArrowRight,
                                          size: 14,
                                          color: p.textSecondary,
                                        ),
                                      ],
                                    ],
                                  ),
                                );

                                if (item.isMissingCategory &&
                                    uncategorized.isNotEmpty) {
                                  return InkWell(
                                    onTap: () => _openMissingCategoryFixSheet(
                                      uncategorized,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    child: row,
                                  );
                                }
                                return row;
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

/// GitHub contribution / Periodic-Table inspired interactive monthly calendar heatmap.
class _PeriodicActivityCalendarCard extends StatelessWidget {
  const _PeriodicActivityCalendarCard({
    required this.month,
    required this.mood,
    required this.transactions,
    required this.selectedDay,
    required this.hideBalances,
    required this.onSelectDay,
  });

  final DateTime month;
  final BookMoodTint mood;
  final List<ExpenseTransaction> transactions;
  final int? selectedDay;
  final bool hideBalances;
  final ValueChanged<int> onSelectDay;

  static const _weekLabels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

  int _intensityLevel(int count, int maxCount) {
    if (count <= 0) return 0;
    if (maxCount <= 1) return 2;
    final ratio = count / maxCount;
    if (ratio <= 0.25) return 1;
    if (ratio <= 0.55) return 2;
    if (ratio <= 0.80) return 3;
    return 4;
  }

  Color _tileFill(int level, OneWalletPalette p) {
    final base = mood.accentFor(p.isLight);
    if (level == 0) {
      return p.isLight
          ? const Color(0x0D0F172A)
          : const Color(0x0FFFFFFF);
    }
    if (p.isLight) {
      return switch (level) {
        1 => base.withValues(alpha: 0.16),
        2 => base.withValues(alpha: 0.34),
        3 => base.withValues(alpha: 0.62),
        _ => base.withValues(alpha: 0.90),
      };
    }
    return switch (level) {
      1 => base.withValues(alpha: 0.20),
      2 => base.withValues(alpha: 0.38),
      3 => base.withValues(alpha: 0.64),
      _ => base.withValues(alpha: 0.92),
    };
  }

  Color _tileBorder(int level, bool isSelected, OneWalletPalette p) {
    final base = mood.accentFor(p.isLight);
    if (isSelected) return p.textPrimary;
    if (level == 0) return p.hairlineSubtle;
    return switch (level) {
      1 => base.withValues(alpha: 0.32),
      2 => base.withValues(alpha: 0.54),
      3 => base.withValues(alpha: 0.80),
      _ => base,
    };
  }

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    // DateTime.weekday: 1=Mon .. 7=Sun -> leading empty slots 0..6
    final leadingBlanks = DateTime(month.year, month.month, 1).weekday - 1;
    final totalCells = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;

    final Map<int, List<ExpenseTransaction>> byDay = {};
    for (final tx in transactions) {
      byDay.putIfAbsent(tx.date.day, () => []).add(tx);
    }
    var maxCount = 0;
    for (final list in byDay.values) {
      if (list.length > maxCount) maxCount = list.length;
    }

    final now = DateTime.now();
    final isCurrentMonth = now.year == month.year && now.month == month.month;
    final selectedList =
        selectedDay != null ? (byDay[selectedDay!] ?? const []) : const <ExpenseTransaction>[];

    return OneUiSurfaceCard(
      borderRadius: 22,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'KALENDER AKTIVITAS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.1,
                  color: p.textSecondary,
                ),
              ),
              const Spacer(),
              Text(
                'Tipis',
                style: TextStyle(fontSize: 10, color: p.textMuted),
              ),
              const SizedBox(width: 5),
              for (var lv = 0; lv <= 4; lv++)
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                  decoration: BoxDecoration(
                    color: _tileFill(lv, p),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(
                      color: _tileBorder(lv, false, p),
                      width: lv >= 3 ? 1.2 : 0.7,
                    ),
                  ),
                ),
              const SizedBox(width: 5),
              Text(
                'Padat',
                style: TextStyle(fontSize: 10, color: p.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Weekday Header Row
          Row(
            children: _weekLabels.map((d) {
              return Expanded(
                child: Center(
                  child: Text(
                    d,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: p.textMuted,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 7),

          // Periodic-Table / GitHub Calendar Grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: totalCells,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: 5,
              mainAxisSpacing: 5,
              childAspectRatio: 0.96,
            ),
            itemBuilder: (context, index) {
              final day = index - leadingBlanks + 1;
              if (day < 1 || day > daysInMonth) {
                return const SizedBox.shrink();
              }

              final dayTx = byDay[day] ?? const [];
              final count = dayTx.length;
              final level = _intensityLevel(count, maxCount);
              final isSelected = selectedDay == day;
              final isToday = isCurrentMonth && now.day == day;
              final highContrastText = level >= 3
                  ? Colors.white
                  : p.textPrimary;
              final moodAccent = mood.accentFor(p.isLight);

              return GestureDetector(
                onTap: () => onSelectDay(day),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 170),
                  curve: Curves.easeOutCubic,
                  decoration: BoxDecoration(
                    color: _tileFill(level, p),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: isSelected
                          ? p.textPrimary
                          : isToday && level == 0
                              ? moodAccent.withValues(alpha: 0.65)
                              : _tileBorder(level, false, p),
                      width: isSelected
                          ? 2.0
                          : level >= 4
                              ? 1.8
                              : level >= 2
                                  ? 1.2
                                  : 0.7,
                    ),
                  ),
                  child: Stack(
                    children: [
                      Center(
                        child: Text(
                          '$day',
                          style: OneWalletTheme.tabularStyle(
                            TextStyle(
                              fontSize: 12,
                              fontWeight: level >= 2 || isToday || isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: level == 0
                                  ? (isToday ? moodAccent : p.textSecondary)
                                  : highContrastText,
                            ),
                          ),
                        ),
                      ),
                      if (count > 0)
                        Positioned(
                          right: 4,
                          top: 3,
                          child: Text(
                            '$count',
                            style: OneWalletTheme.tabularStyle(
                              TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w700,
                                color: highContrastText.withValues(alpha: 0.80),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),

          // Interactive Selected Day Detail Strip
          if (selectedDay != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: p.bgSurfaceElevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.hairlineSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        CurrencyFormatter.formatFullDate(
                          DateTime(month.year, month.month, selectedDay!),
                        ),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                      Text(
                        selectedList.isEmpty
                            ? '0 transaksi'
                            : '${selectedList.length} transaksi · ${hideBalances ? 'Rp ••••••' : CurrencyFormatter.formatRupiah(selectedList.where((t) => !t.isIncome).fold<int>(0, (s, t) => s + t.amount))}',
                        style: OneWalletTheme.tabularStyle(
                          TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: p.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (selectedList.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: selectedList.take(4).map((tx) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: p.bgSurfaceSolid,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: p.hairlineSubtle),
                          ),
                          child: Text(
                            '${tx.title} ${hideBalances ? '•••' : '${tx.isIncome ? '+' : '-'}${CurrencyFormatter.formatRupiah(tx.amount)}'}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: tx.isIncome ? p.walletCash : p.textPrimary,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
