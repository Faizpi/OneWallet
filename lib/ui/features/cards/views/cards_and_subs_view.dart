import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:solar_icons/solar_icons.dart';
import '../../../../domain/models/wallet_models.dart';
import '../../../core/theme/one_wallet_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../../core/widgets/one_wallet_widgets.dart';
import '../../shell/view_models/wallet_view_model.dart';

class CardsAndSubsView extends StatefulWidget {
  const CardsAndSubsView({
    super.key,
    required this.viewModel,
    required this.onQuickRecordNote,
  });

  final WalletViewModel viewModel;
  final void Function(String note) onQuickRecordNote;

  @override
  State<CardsAndSubsView> createState() => _CardsAndSubsViewState();
}

class _CardsAndSubsViewState extends State<CardsAndSubsView> {
  int _sectionIndex = 0; // 0: Kartu, 1: Bills
  bool _billsCalendarMode = false; // false: Stacked Bill Cards, true: Calendar
  DateTime _calendarMonth = DateTime(DateTime.now().year, DateTime.now().month);
  int? _selectedCalendarDay;

  WalletViewModel get viewModel => widget.viewModel;

  static const _billPresets = [
    (name: 'Netflix', amount: 186000, color: 0xFFC61C22, cat: 'Hiburan'),
    (name: 'Spotify', amount: 54990, color: 0xFF177A3B, cat: 'Musik'),
    (name: 'YouTube Premium', amount: 69000, color: 0xFFB71C1C, cat: 'Hiburan'),
    (name: 'Google AI Pro', amount: 309000, color: 0xFF1A47A6, cat: 'AI & Kerja'),
    (name: 'ChatGPT Plus', amount: 319000, color: 0xFF18564B, cat: 'AI & Kerja'),
    (name: 'Claude Pro', amount: 320000, color: 0xFFA2522B, cat: 'AI & Kerja'),
    (name: 'Cursor Pro', amount: 320000, color: 0xFF23262E, cat: 'AI & Kerja'),
    (name: 'GitHub Copilot', amount: 160000, color: 0xFF1B57B8, cat: 'AI & Kerja'),
    (name: 'Adobe Creative Cloud', amount: 280000, color: 0xFFC41E1A, cat: 'Desain'),
    (name: 'Figma', amount: 195000, color: 0xFF5B36B5, cat: 'Desain'),
    (name: 'Canva Pro', amount: 95000, color: 0xFF5632B8, cat: 'Desain'),
    (name: 'Notion', amount: 159000, color: 0xFF23252A, cat: 'Produktivitas'),
    (name: 'Microsoft 365', amount: 96000, color: 0xFF2E3A9B, cat: 'Produktivitas'),
    (name: 'iCloud+', amount: 49000, color: 0xFF1D4E89, cat: 'Cloud'),
    (name: 'Dropbox', amount: 165000, color: 0xFF0057E7, cat: 'Cloud'),
    (name: '1Password', amount: 85000, color: 0xFF2065D1, cat: 'Keamanan'),
    (name: 'Disney+', amount: 65000, color: 0xFF0E2C7B, cat: 'Hiburan'),
    (name: 'Prime Video', amount: 59000, color: 0xFF0A5CA8, cat: 'Hiburan'),
    (name: 'Apple Music', amount: 55000, color: 0xFFD62448, cat: 'Musik'),
    (name: 'Vidio', amount: 79000, color: 0xFFD91448, cat: 'Hiburan'),
    (name: 'Xbox Game Pass', amount: 89000, color: 0xFF1E7B2C, cat: 'Gaming'),
    (name: 'PlayStation Plus', amount: 135000, color: 0xFF0B3C91, cat: 'Gaming'),
    (name: 'Duolingo Super', amount: 99000, color: 0xFF429E1C, cat: 'Pendidikan'),
    (name: 'Zoom Pro', amount: 220000, color: 0xFF1C6AE4, cat: 'Produktivitas'),
    (name: 'Telkomsel', amount: 150000, color: 0xFFC5161D, cat: 'Internet'),
    (name: 'Biznet', amount: 375000, color: 0xFF0D62A8, cat: 'Internet'),
    (name: 'PLN Listrik', amount: 450000, color: 0xFF167B8E, cat: 'Tagihan'),
    (name: 'Prudential', amount: 650000, color: 0xFFB81B29, cat: 'Asuransi'),
  ];

  int _daysUntilBilling(int billingDay) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final maxDayThisMonth = DateTime(now.year, now.month + 1, 0).day;
    final clampedThis = billingDay.clamp(1, maxDayThisMonth);
    var target = DateTime(now.year, now.month, clampedThis);
    final diffThis = target.difference(today).inDays;
    if (diffThis >= -2) return diffThis;
    final maxDayNext = DateTime(now.year, now.month + 2, 0).day;
    target = DateTime(now.year, now.month + 1, billingDay.clamp(1, maxDayNext));
    return target.difference(today).inDays;
  }

  String _dueBadgeLabel(int days) {
    if (days < 0) return 'Terlambat';
    if (days == 0) return 'Hari ini';
    if (days == 1) return 'Besok';
    return '$days hari lagi';
  }

  String _categoryLabelForSub(SubscriptionItem sub) {
    for (final p in _billPresets) {
      if (sub.name.toLowerCase().contains(p.name.toLowerCase().split(' ').first)) {
        return p.cat;
      }
    }
    return sub.categoryName == 'Bills & Utilities' ? 'Langganan' : sub.categoryName;
  }

  Future<void> _showAddCardSheet(BuildContext context) async {
    var selectedPreset = CardBrandPreset.bca;
    final nameCtrl = TextEditingController(text: selectedPreset.displayName);
    final balanceCtrl = TextEditingController(text: '0');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          final p = OneWalletPalette.of(context);
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.84,
            minChildSize: 0.55,
            maxChildSize: 0.94,
            builder: (context, scrollCtrl) => Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: Column(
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
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Desain Kartu',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(
                          SolarIconsOutline.closeCircle,
                          size: 22,
                          color: p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView(
                      controller: scrollCtrl,
                      children: [
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: CardBrandPreset.values.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 14,
                            childAspectRatio: 1.44,
                          ),
                          itemBuilder: (context, i) {
                            final preset = CardBrandPreset.values[i];
                            final selected = preset == selectedPreset;
                            return GestureDetector(
                              onTap: () {
                                setModalState(() {
                                  selectedPreset = preset;
                                  nameCtrl.text = preset.displayName;
                                });
                              },
                              child: Column(
                                children: [
                                  Expanded(
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: selected
                                              ? p.textPrimary
                                              : Colors.transparent,
                                          width: 2,
                                        ),
                                      ),
                                      padding: const EdgeInsets.all(2),
                                      child: _BankCardGraphic(
                                        preset: preset,
                                        title: preset.displayName,
                                        compact: true,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    preset.displayName,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: selected
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                      color: selected
                                          ? p.textPrimary
                                          : p.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: nameCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Nama Kartu'),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: balanceCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Saldo (Rp)'),
                        ),
                        const SizedBox(height: 18),
                        FilledButton(
                          onPressed: () async {
                            final name = nameCtrl.text.trim().isEmpty
                                ? selectedPreset.displayName
                                : nameCtrl.text.trim();
                            final bal = int.tryParse(
                                  balanceCtrl.text
                                      .replaceAll(RegExp(r'[^0-9]'), ''),
                                ) ??
                                0;
                            await viewModel.addCard(
                              name: name,
                              brandPreset: selectedPreset,
                              wallet: selectedPreset.defaultWallet,
                              balance: bal,
                              colorHex: selectedPreset.primaryColorHex,
                            );
                            if (context.mounted) Navigator.of(context).pop();
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: p.textPrimary,
                            foregroundColor:
                                p.isLight ? Colors.white : p.bgPitch,
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Simpan Kartu',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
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
        },
      ),
    );
  }

  Future<void> _showCardDetailSheet(
    BuildContext context,
    WalletCard card,
  ) async {
    final balCtrl = TextEditingController(text: '${card.balance}');
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final p = OneWalletPalette.of(context);
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            14,
            20,
            MediaQuery.of(context).viewInsets.bottom + 24,
          ),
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
              SizedBox(
                height: 186,
                child: _BankCardGraphic(
                  preset: card.brandPreset,
                  title: card.name,
                  balanceText: viewModel.hideBalances
                      ? 'Rp ••••••'
                      : CurrencyFormatter.formatRupiah(card.balance),
                  showFullFace: true,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: balCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Saldo (Rp)'),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        final newBal = int.tryParse(
                              balCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                            ) ??
                            card.balance;
                        await viewModel.updateCardBalance(
                          cardId: card.id,
                          newBalance: newBal,
                        );
                        if (context.mounted) Navigator.of(context).pop();
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: p.textPrimary,
                        foregroundColor: p.isLight ? Colors.white : p.bgPitch,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Simpan',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filledTonal(
                    onPressed: () async {
                      await viewModel.deleteCard(card.id);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    style: IconButton.styleFrom(
                      backgroundColor:
                          OneWalletColors.statusError.withValues(alpha: 0.14),
                      foregroundColor: OneWalletColors.statusError,
                      fixedSize: const Size(48, 48),
                    ),
                    icon: const Icon(SolarIconsOutline.trashBinTrash, size: 20),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showTransferSheet(BuildContext context) async {
    if (viewModel.cards.length < 2) return;
    WalletCard fromCard = viewModel.cards.first;
    WalletCard toCard = viewModel.cards[1];
    final amtCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          final p = OneWalletPalette.of(context);
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              14,
              20,
              MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Transfer Antar Kartu',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<int>(
                  initialValue: fromCard.id,
                  decoration: const InputDecoration(labelText: 'Dari'),
                  items: viewModel.cards
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.id,
                          child: Text(
                            '${c.name} (${CurrencyFormatter.formatRupiah(c.balance)})',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (id) {
                    if (id == null) return;
                    setModalState(
                      () => fromCard =
                          viewModel.cards.firstWhere((c) => c.id == id),
                    );
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: toCard.id,
                  decoration: const InputDecoration(labelText: 'Ke'),
                  items: viewModel.cards
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.id,
                          child: Text(
                            '${c.name} (${CurrencyFormatter.formatRupiah(c.balance)})',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (id) {
                    if (id == null) return;
                    setModalState(
                      () => toCard =
                          viewModel.cards.firstWhere((c) => c.id == id),
                    );
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amtCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Nominal (Rp)'),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    final amt = int.tryParse(
                          amtCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                        ) ??
                        0;
                    if (amt <= 0 || fromCard.id == toCard.id) return;
                    await viewModel.transferBetweenCards(
                      from: fromCard,
                      to: toCard,
                      amount: amt,
                    );
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: p.textPrimary,
                    foregroundColor: p.isLight ? Colors.white : p.bgPitch,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Transfer',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showAddSubscriptionSheet(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    final dayCtrl = TextEditingController(
      text: '${_selectedCalendarDay ?? DateTime.now().day}',
    );
    int colorHex = 0xFFC61C22;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          final p = OneWalletPalette.of(context);
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.80,
            minChildSize: 0.55,
            maxChildSize: 0.92,
            builder: (context, scrollCtrl) => Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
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
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Tambah Bill / Langganan',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(
                          SolarIconsOutline.closeCircle,
                          size: 22,
                          color: p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView(
                      controller: scrollCtrl,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _billPresets.map((preset) {
                            return InkWell(
                              onTap: () {
                                setModalState(() {
                                  nameCtrl.text = preset.name;
                                  amtCtrl.text = '${preset.amount}';
                                  colorHex = preset.color;
                                });
                              },
                              borderRadius: BorderRadius.circular(999),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: Color(preset.color),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 18,
                                      height: 18,
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.92),
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                      child: BrandLogoWidget(
                                        name: preset.name,
                                        height: 14,
                                        maxWidth: 14,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      preset.name,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: nameCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Nama Tagihan'),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: amtCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Biaya / Bulan (Rp)',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: dayCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Tgl Jatuh Tempo',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        FilledButton(
                          onPressed: () async {
                            final name = nameCtrl.text.trim();
                            final amt = int.tryParse(
                                  amtCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                                ) ??
                                0;
                            final day =
                                (int.tryParse(dayCtrl.text) ?? 1).clamp(1, 31);
                            if (name.isEmpty || amt <= 0) return;

                            final nextDate = DateTime(
                              DateTime.now().year,
                              DateTime.now().month,
                              day.clamp(
                                1,
                                DateTime(
                                  DateTime.now().year,
                                  DateTime.now().month + 1,
                                  0,
                                ).day,
                              ),
                            );
                            await viewModel.addSubscription(
                              name: name,
                              amount: amt,
                              billingDay: day,
                              billingMonthLabel:
                                  CurrencyFormatter.formatShortDate(nextDate),
                              colorHex: colorHex,
                              wallet: WalletSource.digital,
                              cardName: viewModel.cards.isNotEmpty
                                  ? viewModel.cards.first.name
                                  : null,
                            );
                            if (context.mounted) Navigator.of(context).pop();
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: p.textPrimary,
                            foregroundColor:
                                p.isLight ? Colors.white : p.bgPitch,
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Simpan Bill',
                            style: TextStyle(fontWeight: FontWeight.w700),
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
      ),
    );
  }

  void _recordBillPayment(SubscriptionItem sub) {
    final kVal = (sub.amount / 1000)
        .toStringAsFixed(sub.amount % 1000 == 0 ? 0 : 1);
    final walletToken = (sub.cardName ?? sub.wallet.code).toLowerCase();
    widget.onQuickRecordNote('${sub.name.toLowerCase()} $kVal $walletToken');
  }

  Future<void> _showSubscriptionActions(
    BuildContext context,
    SubscriptionItem sub,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        final days = _daysUntilBilling(sub.billingDay);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 156,
                  child: _BillStackCard(
                    sub: sub,
                    categoryLabel: _categoryLabelForSub(sub),
                    dueLabel: _dueBadgeLabel(days),
                    isOverdue: days < 0,
                    hidden: viewModel.hideBalances,
                    expanded: true,
                    onTap: () {},
                    onMarkPaid: () {
                      Navigator.of(context).pop();
                      _recordBillPayment(sub);
                    },
                  ),
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: () async {
                    await viewModel.deleteSubscription(sub.id);
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: OneWalletColors.statusError,
                  ),
                  icon: const Icon(SolarIconsOutline.trashBinTrash, size: 17),
                  label: const Text('Hapus Tagihan'),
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
    final p = OneWalletPalette.of(context);
    final hidden = viewModel.hideBalances;
    final cards = viewModel.cards;
    final subs = viewModel.subscriptions;
    final moodAccent = viewModel.activeMood.accentFor(p.isLight);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
      children: [
        // Top Segmented Capsule Switcher: [Kartu | Bills] (mirrors Keluar | + Masuk!)
        Center(
          child: Container(
            padding: const EdgeInsets.all(3.5),
            decoration: BoxDecoration(
              color: p.bgGlassCard,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: p.hairlineSubtle, width: 0.9),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SectionPillButton(
                  icon: SolarIconsOutline.card,
                  label: 'Kartu',
                  count: cards.length,
                  selected: _sectionIndex == 0,
                  accent: moodAccent,
                  onTap: () => setState(() => _sectionIndex = 0),
                ),
                _SectionPillButton(
                  icon: SolarIconsOutline.calendarMark,
                  label: 'Bills',
                  count: subs.length,
                  selected: _sectionIndex == 1,
                  accent: moodAccent,
                  onTap: () => setState(() => _sectionIndex = 1),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        AnimatedSwitcher(
          duration: const Duration(milliseconds: 240),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _sectionIndex == 0
              ? _buildCardsSection(context, p, cards, hidden)
              : _buildBillsSection(context, p, subs, hidden, moodAccent),
        ),
      ],
    );
  }

  Widget _buildCardsSection(
    BuildContext context,
    OneWalletPalette p,
    List<WalletCard> cards,
    bool hidden,
  ) {
    const double cardHeight = 194;
    const double cardStep = 66;
    final double stackHeight =
        cards.isEmpty ? 156 : (cards.length - 1) * cardStep + cardHeight;

    return Column(
      key: const ValueKey('cards-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Total Saldo + Action cluster (Eye | Transfer | + Kartu)
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Saldo Kartu',
                    style: TextStyle(fontSize: 12, color: p.textSecondary),
                  ),
                  const SizedBox(height: 2),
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
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.6,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _CompactDarkIconButton(
              icon: hidden
                  ? SolarIconsOutline.eyeClosed
                  : SolarIconsOutline.eye,
              tooltip: hidden ? 'Tampilkan' : 'Sembunyikan',
              onTap: viewModel.toggleHideBalances,
            ),
            const SizedBox(width: 6),
            _CompactDarkIconButton(
              icon: SolarIconsOutline.transferHorizontal,
              tooltip: 'Transfer',
              onTap: () => _showTransferSheet(context),
            ),
            const SizedBox(width: 6),
            _CompactDarkIconButton(
              icon: SolarIconsOutline.addCircle,
              tooltip: 'Tambah Kartu',
              onTap: () => _showAddCardSheet(context),
            ),
          ],
        ),
        const SizedBox(height: 20),

        if (cards.isEmpty)
          OneUiSurfaceCard(
            onTap: () => _showAddCardSheet(context),
            borderRadius: 22,
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                const StarMascot(size: 56, opacity: 0.75),
                const SizedBox(height: 10),
                Text(
                  'Tambah kartu bank atau e-wallet',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: p.textSecondary,
                  ),
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: stackHeight,
            child: Stack(
              children: List.generate(cards.length, (i) {
                final card = cards[i];
                final isFront = i == cards.length - 1;
                return Positioned(
                  top: i * cardStep,
                  left: 0,
                  right: 0,
                  height: cardHeight,
                  child: OneUiReveal(
                    delayMs: i * 45,
                    offsetY: 16,
                    child: BouncyTap(
                      pressedScale: 0.975,
                      onTap: () => _showCardDetailSheet(context, card),
                      child: _BankCardGraphic(
                        preset: card.brandPreset,
                        title: card.name,
                        balanceText: hidden
                            ? 'Rp ••••••'
                            : CurrencyFormatter.formatRupiah(card.balance),
                        showFullFace: isFront,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }

  Widget _buildBillsSection(
    BuildContext context,
    OneWalletPalette p,
    List<SubscriptionItem> subs,
    bool hidden,
    Color moodAccent,
  ) {
    final sortedSubs = [...subs]..sort(
        (a, b) => _daysUntilBilling(a.billingDay)
            .compareTo(_daysUntilBilling(b.billingDay)),
      );

    return Column(
      key: const ValueKey('bills-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Total Bulanan + [Stack | Calendar] Toggle + Add Bill button
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tagihan Bulanan',
                    style: TextStyle(fontSize: 12, color: p.textSecondary),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      hidden
                          ? 'Rp ••••••/bln'
                          : '${CurrencyFormatter.formatRupiah(viewModel.totalMonthlySubscriptions)}/bln',
                      style: OneWalletTheme.tabularStyle(
                        TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Stack vs Calendar view toggle pill (mirrors Worthful Bills switcher!)
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: p.bgSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.hairlineSubtle),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _MiniIconToggle(
                    icon: SolarIconsOutline.layers,
                    tooltip: 'Tumpukan Kartu',
                    selected: !_billsCalendarMode,
                    onTap: () => setState(() => _billsCalendarMode = false),
                  ),
                  _MiniIconToggle(
                    icon: SolarIconsOutline.calendar,
                    tooltip: 'Kalender Tagihan',
                    selected: _billsCalendarMode,
                    onTap: () => setState(() {
                      _billsCalendarMode = true;
                      if (_selectedCalendarDay == null && subs.isNotEmpty) {
                        _selectedCalendarDay = sortedSubs.first.billingDay;
                      }
                    }),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            _CompactDarkIconButton(
              icon: SolarIconsOutline.addCircle,
              tooltip: 'Tambah Tagihan',
              onTap: () => _showAddSubscriptionSheet(context),
            ),
          ],
        ),
        const SizedBox(height: 18),

        if (subs.isEmpty)
          OneUiSurfaceCard(
            onTap: () => _showAddSubscriptionSheet(context),
            borderRadius: 22,
            padding: const EdgeInsets.all(28),
            mascotWatermark: true,
            child: Column(
              children: [
                const StarMascot(size: 56, opacity: 0.78),
                const SizedBox(height: 10),
                Text(
                  'Belum ada tagihan atau langganan',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Ketuk + untuk mencatat Netflix, Spotify, PLN, dll.',
                  style: TextStyle(fontSize: 12, color: p.textSecondary),
                ),
              ],
            ),
          )
        else if (_billsCalendarMode)
          _buildBillsCalendarView(context, p, sortedSubs, hidden, moodAccent)
        else
          _buildBillsStackedCardsView(context, sortedSubs, hidden),
      ],
    );
  }

  Widget _buildBillsStackedCardsView(
    BuildContext context,
    List<SubscriptionItem> sortedSubs,
    bool hidden,
  ) {
    const double cardHeight = 148;
    const double cardStep = 72;
    final double stackHeight =
        (sortedSubs.length - 1) * cardStep + cardHeight;

    return SizedBox(
      height: stackHeight,
      child: Stack(
        children: List.generate(sortedSubs.length, (i) {
          final sub = sortedSubs[i];
          final days = _daysUntilBilling(sub.billingDay);
          final isFront = i == sortedSubs.length - 1;
          return Positioned(
            top: i * cardStep,
            left: 0,
            right: 0,
            height: cardHeight,
            child: OneUiReveal(
              delayMs: i * 40,
              offsetY: 14,
              child: BouncyTap(
                pressedScale: 0.98,
                onTap: () => _showSubscriptionActions(context, sub),
                child: _BillStackCard(
                  sub: sub,
                  categoryLabel: _categoryLabelForSub(sub),
                  dueLabel: _dueBadgeLabel(days),
                  isOverdue: days < 0,
                  hidden: hidden,
                  expanded: isFront,
                  onTap: () => _showSubscriptionActions(context, sub),
                  onMarkPaid: () => _recordBillPayment(sub),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildBillsCalendarView(
    BuildContext context,
    OneWalletPalette p,
    List<SubscriptionItem> sortedSubs,
    bool hidden,
    Color moodAccent,
  ) {
    final year = _calendarMonth.year;
    final month = _calendarMonth.month;
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final firstWeekday = DateTime(year, month, 1).weekday; // 1 = Mon..7 = Sun
    final leadingBlanks = firstWeekday - 1;
    final totalCells = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;

    final Map<int, List<SubscriptionItem>> billsByDay = {};
    for (final s in sortedSubs) {
      final d = s.billingDay.clamp(1, daysInMonth);
      billsByDay.putIfAbsent(d, () => []).add(s);
    }

    final activeDay = _selectedCalendarDay != null &&
            billsByDay.containsKey(_selectedCalendarDay)
        ? _selectedCalendarDay!
        : (billsByDay.keys.isNotEmpty
            ? (billsByDay.keys.toList()..sort()).first
            : DateTime.now().day.clamp(1, daysInMonth));
    final dayBills = billsByDay[activeDay] ?? const <SubscriptionItem>[];
    final dayTotal = dayBills.fold<int>(0, (s, b) => s + b.amount);

    const monthNames = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    const dayHeaders = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Monthly Calendar Card with Brand Logos directly inside Date Cells!
        OneUiSurfaceCard(
          borderRadius: 22,
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: Text(
                      '${monthNames[month - 1]} $year',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => setState(() {
                          _calendarMonth = DateTime(year, month - 1);
                        }),
                        icon: Icon(
                          SolarIconsOutline.altArrowLeft,
                          size: 15,
                          color: p.textSecondary,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => setState(() {
                          _calendarMonth = DateTime(year, month + 1);
                        }),
                        icon: Icon(
                          SolarIconsOutline.altArrowRight,
                          size: 15,
                          color: p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: dayHeaders
                    .map(
                      (h) => Expanded(
                        child: Center(
                          child: Text(
                            h,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: p.textMuted,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 6),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: totalCells,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  crossAxisSpacing: 4,
                  mainAxisSpacing: 4,
                  childAspectRatio: 0.94,
                ),
                itemBuilder: (context, idx) {
                  final dayNum = idx - leadingBlanks + 1;
                  if (dayNum < 1 || dayNum > daysInMonth) {
                    return const SizedBox.shrink();
                  }
                  final cellBills = billsByDay[dayNum] ?? const [];
                  final isSelected = dayNum == activeDay;
                  final hasBills = cellBills.isNotEmpty;

                  return GestureDetector(
                    onTap: () => setState(() => _selectedCalendarDay = dayNum),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.fromLTRB(3, 3, 3, 3),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? moodAccent.withValues(
                                alpha: p.isLight ? 0.14 : 0.22,
                              )
                            : (hasBills
                                ? p.bgSurfaceElevated
                                : p.bgEditor.withValues(
                                    alpha: p.isLight ? 0.55 : 0.35,
                                  )),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected ? moodAccent : Colors.transparent,
                          width: isSelected ? 1.4 : 0.6,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Align(
                            alignment: Alignment.topLeft,
                            child: Padding(
                              padding: const EdgeInsets.only(left: 2),
                              child: Text(
                                '$dayNum',
                                style: OneWalletTheme.tabularStyle(
                                  TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: isSelected || hasBills
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isSelected || hasBills
                                        ? p.textPrimary
                                        : p.textMuted,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (hasBills)
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  width: 22,
                                  height: 22,
                                  padding: const EdgeInsets.all(2.5),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.94),
                                    borderRadius: BorderRadius.circular(6),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Color(cellBills.first.colorHex)
                                            .withValues(alpha: 0.35),
                                        blurRadius: 4,
                                      ),
                                    ],
                                  ),
                                  child: BrandLogoWidget(
                                    name: cellBills.first.name,
                                    height: 16,
                                    maxWidth: 16,
                                    fallbackColor:
                                        Color(cellBills.first.colorHex),
                                  ),
                                ),
                                if (cellBills.length > 1)
                                  Positioned(
                                    right: -5,
                                    top: -5,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 3.5,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: p.isLight
                                            ? const Color(0xFF141821)
                                            : Colors.black,
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(
                                          color: Colors.white24,
                                          width: 0.6,
                                        ),
                                      ),
                                      child: Text(
                                        '+${cellBills.length - 1}',
                                        style: const TextStyle(
                                          fontSize: 7.5,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            )
                          else
                            const SizedBox(height: 18),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Selected Date Detail Header + Stacked Bill Cards due on that day!
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '$activeDay ${monthNames[month - 1]} $year',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: p.textSecondary,
              ),
            ),
            if (dayBills.isNotEmpty)
              Text(
                hidden
                    ? 'Rp ••••••'
                    : CurrencyFormatter.formatRupiah(dayTotal),
                style: OneWalletTheme.tabularStyle(
                  TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),

        if (dayBills.isEmpty)
          OneUiSurfaceCard(
            borderRadius: 18,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(
                  SolarIconsOutline.calendarMinimalistic,
                  size: 18,
                  color: p.textMuted,
                ),
                const SizedBox(width: 10),
                Text(
                  'Tidak ada tagihan di tanggal $activeDay',
                  style: TextStyle(fontSize: 13, color: p.textSecondary),
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: (dayBills.length - 1) * 64.0 + 138.0,
            child: Stack(
              children: List.generate(dayBills.length, (i) {
                final sub = dayBills[i];
                final days = _daysUntilBilling(sub.billingDay);
                final isFront = i == dayBills.length - 1;
                return Positioned(
                  top: i * 64.0,
                  left: 0,
                  right: 0,
                  height: 138,
                  child: BouncyTap(
                    pressedScale: 0.98,
                    onTap: () => _showSubscriptionActions(context, sub),
                    child: _BillStackCard(
                      sub: sub,
                      categoryLabel: _categoryLabelForSub(sub),
                      dueLabel: _dueBadgeLabel(days),
                      isOverdue: days < 0,
                      hidden: hidden,
                      expanded: isFront,
                      onTap: () => _showSubscriptionActions(context, sub),
                      onMarkPaid: () => _recordBillPayment(sub),
                    ),
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }
}

class _SectionPillButton extends StatelessWidget {
  const _SectionPillButton({
    required this.icon,
    required this.label,
    required this.count,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int count;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? p.bgSurfaceElevated : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: selected
              ? Border.all(color: accent.withValues(alpha: 0.35), width: 0.9)
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected ? accent : p.textSecondary,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected ? p.textPrimary : p.textSecondary,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(
                color: selected
                    ? accent.withValues(alpha: 0.16)
                    : p.bgEditor.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count',
                style: OneWalletTheme.tabularStyle(
                  TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? accent : p.textMuted,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniIconToggle extends StatelessWidget {
  const _MiniIconToggle({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: selected ? p.bgSurfaceElevated : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            size: 18,
            color: selected ? p.textPrimary : p.textSecondary,
          ),
        ),
      ),
    );
  }
}

/// Rich colorful stacked Bill Card inspired by physical subscription passes.
class _BillStackCard extends StatelessWidget {
  const _BillStackCard({
    required this.sub,
    required this.categoryLabel,
    required this.dueLabel,
    required this.isOverdue,
    required this.hidden,
    required this.expanded,
    required this.onTap,
    required this.onMarkPaid,
  });

  final SubscriptionItem sub;
  final String categoryLabel;
  final String dueLabel;
  final bool isOverdue;
  final bool hidden;
  final bool expanded;
  final VoidCallback onTap;
  final VoidCallback onMarkPaid;

  @override
  Widget build(BuildContext context) {
    final base = Color(sub.colorHex);
    final darker = Color.lerp(base, Colors.black, 0.34)!;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [base, darker],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.16),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.32),
            blurRadius: 16,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Subtle diagonal satin gloss highlight across bill card
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _BillCardGlossPainter(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(11),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.18),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                      child: BrandLogoWidget(
                        name: sub.name,
                        height: 24,
                        maxWidth: 24,
                        fallbackIcon: SolarIconsBold.billList,
                        fallbackColor: base,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sub.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            categoryLabel,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.76),
                            ),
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
                              : CurrencyFormatter.formatRupiah(sub.amount),
                          style: OneWalletTheme.tabularStyle(
                            const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: isOverdue
                                ? const Color(0xCC7F1D1D)
                                : Colors.black.withValues(alpha: 0.34),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            dueLabel,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (expanded) ...[
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Jatuh Tempo · Tgl ${sub.billingDay}',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Colors.white.withValues(alpha: 0.78),
                            ),
                          ),
                          if (sub.cardName != null)
                            Text(
                              sub.cardName!,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                        ],
                      ),
                      Material(
                        color: Colors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(999),
                        child: InkWell(
                          onTap: onMarkPaid,
                          borderRadius: BorderRadius.circular(999),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 7,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  SolarIconsBold.checkCircle,
                                  size: 14,
                                  color: darker,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'Catat Bayar',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: darker,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BillCardGlossPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sheen = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: 0.14),
          Colors.white.withValues(alpha: 0.02),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, sheen);

    // Subtle geometric arc on bottom-right
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.10);
    canvas.drawCircle(
      Offset(size.width * 0.88, size.height * 1.15),
      size.height * 0.85,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// High-craft realistic Indonesian Bank / E-Wallet / Investment card artwork
/// with bespoke per-bank vector patterns, metallic EMV chip, & NFC waves.
class _BankCardGraphic extends StatelessWidget {
  const _BankCardGraphic({
    required this.preset,
    required this.title,
    this.balanceText,
    this.compact = false,
    this.showFullFace = false,
  });

  final CardBrandPreset preset;
  final String title;
  final String? balanceText;
  final bool compact;
  final bool showFullFace;

  String get _tierLabel => switch (preset) {
        CardBrandPreset.bca => 'PASPOR DEBIT',
        CardBrandPreset.mandiri => 'MANDIRI DEBIT',
        CardBrandPreset.bri => 'BRITAMA DEBIT',
        CardBrandPreset.bni => 'TAPLUS DEBIT',
        CardBrandPreset.bsi => 'HASANAH SYARIAH',
        CardBrandPreset.cimb => 'OCTO CARD',
        CardBrandPreset.jago => 'DEBIT JAGO',
        CardBrandPreset.seabank || CardBrandPreset.blu => 'DIGITAL BANK',
        CardBrandPreset.tunai => 'UANG TUNAI',
        CardBrandPreset.emas => 'TABUNGAN EMAS',
        CardBrandPreset.bibit ||
        CardBrandPreset.stockbit ||
        CardBrandPreset.ajaib ||
        CardBrandPreset.pluang =>
          'PORTOFOLIO INVESTASI',
        CardBrandPreset.gopay ||
        CardBrandPreset.dana ||
        CardBrandPreset.ovo ||
        CardBrandPreset.shopeepay ||
        CardBrandPreset.linkaja =>
          'E-WALLET',
        CardBrandPreset.custom => 'KARTU',
      };

  bool get _hasPhysicalChip =>
      preset == CardBrandPreset.bca ||
      preset == CardBrandPreset.mandiri ||
      preset == CardBrandPreset.bri ||
      preset == CardBrandPreset.bni ||
      preset == CardBrandPreset.bsi ||
      preset == CardBrandPreset.cimb ||
      preset == CardBrandPreset.jago ||
      preset == CardBrandPreset.seabank ||
      preset == CardBrandPreset.blu;

  bool get _useGoldChip =>
      preset == CardBrandPreset.mandiri ||
      preset == CardBrandPreset.bni ||
      preset == CardBrandPreset.bsi ||
      preset == CardBrandPreset.jago;

  @override
  Widget build(BuildContext context) {
    final c1 = Color(preset.primaryColorHex);
    final c2 = Color(preset.secondaryColorHex);
    final ink = preset.isLightSurface
        ? const Color(0xFF142A1E)
        : OneWalletColors.textPrimary;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(compact ? 12 : 22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c1, c2],
        ),
        border: Border.all(
          color: (preset.isLightSurface ? Colors.black : Colors.white)
              .withValues(alpha: preset.isLightSurface ? 0.14 : 0.18),
          width: 0.9,
        ),
        boxShadow: compact
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.44),
                  blurRadius: 18,
                  offset: const Offset(0, -4),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // 1. Bespoke authentic per-bank vector motif (Batik, Guilloche, Waves, Prism, Islamic Star)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _BankCardPatternPainter(
                  preset: preset,
                  isLightSurface: preset.isLightSurface,
                ),
              ),
            ),
          ),

          // 2. Subtle OneWallet Blue Star hologram watermark on lower right
          Positioned(
            right: compact ? -6 : 14,
            bottom: compact ? -10 : -14,
            child: IgnorePointer(
              child: StarMascot(
                size: compact ? 40 : 66,
                opacity: preset.isLightSurface ? 0.18 : 0.13,
                angle: -0.18,
              ),
            ),
          ),

          // 3. Card Typography, EMV Chip, Contactless Wave & Tier Detail
          Padding(
            padding: EdgeInsets.fromLTRB(
              compact ? 11 : 18,
              compact ? 10 : 16,
              compact ? 11 : 18,
              compact ? 10 : 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (BrandLogoHelper.assetPathForName(preset.code) != null)
                      _CardBrandLogo(preset: preset, compact: compact)
                    else ...[
                      Icon(
                        preset == CardBrandPreset.tunai
                            ? SolarIconsBold.walletMoney
                            : SolarIconsOutline.card,
                        size: compact ? 15 : 21,
                        color: ink.withValues(alpha: 0.92),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: compact ? 13.5 : 19,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          color: ink,
                        ),
                      ),
                    ],
                    const Spacer(),
                    if (balanceText != null)
                      Text(
                        balanceText!,
                        style: OneWalletTheme.tabularStyle(
                          TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: ink.withValues(alpha: 0.96),
                          ),
                        ),
                      ),
                  ],
                ),
                if (compact) ...[
                  const Spacer(),
                  if (_hasPhysicalChip)
                    _EmvChipGraphic(width: 24, height: 17, gold: _useGoldChip)
                  else
                    Text(
                      _tierLabel,
                      style: TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: ink.withValues(alpha: 0.65),
                      ),
                    ),
                ] else if (showFullFace) ...[
                  const Spacer(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (_hasPhysicalChip)
                        _EmvChipGraphic(
                          width: 38,
                          height: 27,
                          gold: _useGoldChip,
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: ink.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: ink.withValues(alpha: 0.22),
                              width: 0.7,
                            ),
                          ),
                          child: Text(
                            _tierLabel,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.0,
                              color: ink.withValues(alpha: 0.92),
                            ),
                          ),
                        ),
                      const Spacer(),
                      if (preset != CardBrandPreset.tunai)
                        _ContactlessNfcGlyph(
                          color: ink.withValues(alpha: 0.82),
                          size: 20,
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        title.toUpperCase(),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.4,
                          color: ink.withValues(alpha: 0.82),
                        ),
                      ),
                      if (_hasPhysicalChip)
                        Text(
                          _tierLabel,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                            color: ink.withValues(alpha: 0.70),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Authentic per-bank / per-asset bespoke vector background motifs.
class _BankCardPatternPainter extends CustomPainter {
  const _BankCardPatternPainter({
    required this.preset,
    required this.isLightSurface,
  });

  final CardBrandPreset preset;
  final bool isLightSurface;

  @override
  void paint(Canvas canvas, Size size) {
    final baseInk = isLightSurface ? const Color(0xFF3E341D) : Colors.white;

    // 1. Subtle metallic satin top-left catch-light sheen
    final gloss = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: isLightSurface ? 0.28 : 0.14),
          Colors.transparent,
          Colors.black.withValues(alpha: isLightSurface ? 0.06 : 0.16),
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, gloss);

    switch (preset) {
      case CardBrandPreset.mandiri:
      case CardBrandPreset.emas:
        // Authentic Indonesian Batik Kawung diamond-petal lattice
        _drawBatikKawung(canvas, size, baseInk.withValues(alpha: 0.14));
      case CardBrandPreset.bca:
        // Signature BCA sweeping royal silk ribbons & concentric ocean arcs
        _drawBcaSilkWaves(canvas, size, baseInk);
      case CardBrandPreset.bri:
      case CardBrandPreset.shopeepay:
        // Crisp diagonal architectural pinstripe ribbons + subtle compass arc
        _drawArchitecturalStripes(canvas, size, baseInk);
      case CardBrandPreset.bsi:
        // Intricate 8-point Islamic geometric star lattice
        _drawIslamicStarMesh(canvas, size, baseInk.withValues(alpha: 0.13));
      case CardBrandPreset.cimb:
      case CardBrandPreset.stockbit:
        // Sharp polygonal crystalline diamond shards
        _drawPrismFacets(canvas, size, baseInk);
      case CardBrandPreset.tunai:
        // Classic banknote engraved border filigree + guilloche rosette
        _drawBanknoteFiligree(canvas, size, baseInk);
      case CardBrandPreset.bibit:
      case CardBrandPreset.ajaib:
      case CardBrandPreset.pluang:
        // Ascending portfolio curve ribbons & grid mesh
        _drawInvestmentCurves(canvas, size, baseInk);
      case CardBrandPreset.gopay:
      case CardBrandPreset.dana:
      case CardBrandPreset.ovo:
      case CardBrandPreset.linkaja:
      case CardBrandPreset.jago:
      case CardBrandPreset.seabank:
      case CardBrandPreset.blu:
      case CardBrandPreset.bni:
      case CardBrandPreset.custom:
        // Dynamic concentric fintech topographic contours & wave rings
        _drawFintechContours(canvas, size, baseInk);
    }
  }

  void _drawBatikKawung(Canvas canvas, Size size, Color color) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = color;
    final fill = Paint()
      ..style = PaintingStyle.fill
      ..color = color.withValues(alpha: 0.42);
    const step = 34.0;
    for (double y = -step; y < size.height + step; y += step) {
      for (double x = -step; x < size.width + step; x += step) {
        final cx = x + ((y ~/ step).isOdd ? step / 2 : 0);
        final cy = y;
        // 4 kawung petals radiating from diamond node
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, cy - 8), width: 9, height: 15),
          stroke,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, cy + 8), width: 9, height: 15),
          stroke,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx - 8, cy), width: 15, height: 9),
          stroke,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx + 8, cy), width: 15, height: 9),
          stroke,
        );
        canvas.drawCircle(Offset(cx, cy), 2.2, fill);
      }
    }
  }

  void _drawBcaSilkWaves(Canvas canvas, Size size, Color ink) {
    for (var i = 0; i < 6; i++) {
      final path = Path();
      final yOffset = size.height * (0.28 + i * 0.14);
      path.moveTo(-20, yOffset + 24);
      path.cubicTo(
        size.width * 0.28,
        yOffset - 36,
        size.width * 0.66,
        yOffset + 42,
        size.width + 20,
        yOffset - 18,
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = i == 2 ? 2.4 : 1.1
          ..color = ink.withValues(alpha: i == 2 ? 0.18 : 0.09),
      );
    }
    // Sweeping translucent ribbon band
    final band = Path()
      ..moveTo(size.width * 0.48, 0)
      ..quadraticBezierTo(
        size.width * 0.72,
        size.height * 0.48,
        size.width * 0.96,
        size.height,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(
      band,
      Paint()..color = ink.withValues(alpha: 0.07),
    );
  }

  void _drawArchitecturalStripes(Canvas canvas, Size size, Color ink) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = ink.withValues(alpha: 0.12);
    for (double x = -size.height; x < size.width + size.height; x += 22) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height * 0.75, 0),
        p,
      );
    }
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = ink.withValues(alpha: 0.14);
    for (var r = 40.0; r <= 120.0; r += 26.0) {
      canvas.drawCircle(Offset(size.width * 0.18, size.height * 0.78), r, ring);
    }
  }

  void _drawIslamicStarMesh(Canvas canvas, Size size, Color color) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.95
      ..color = color;
    const step = 42.0;
    for (double y = 0; y <= size.height + step; y += step) {
      for (double x = 0; x <= size.width + step; x += step) {
        final rect = Rect.fromCenter(center: Offset(x, y), width: 22, height: 22);
        canvas.drawRect(rect, p);
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(math.pi / 4);
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: 22, height: 22),
          p,
        );
        canvas.restore();
      }
    }
  }

  void _drawPrismFacets(Canvas canvas, Size size, Color ink) {
    final facets = [
      [
        Offset(0, 0),
        Offset(size.width * 0.34, 0),
        Offset(size.width * 0.18, size.height * 0.62),
      ],
      [
        Offset(size.width * 0.34, 0),
        Offset(size.width * 0.62, size.height * 0.36),
        Offset(size.width * 0.18, size.height * 0.62),
      ],
      [
        Offset(size.width * 0.62, size.height * 0.36),
        Offset(size.width, 0),
        Offset(size.width, size.height * 0.74),
      ],
      [
        Offset(size.width * 0.18, size.height * 0.62),
        Offset(size.width * 0.62, size.height * 0.36),
        Offset(size.width * 0.48, size.height),
      ],
    ];
    for (var i = 0; i < facets.length; i++) {
      final path = Path()..addPolygon(facets[i], true);
      canvas.drawPath(
        path,
        Paint()..color = ink.withValues(alpha: 0.05 + (i % 3) * 0.035),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7
          ..color = ink.withValues(alpha: 0.12),
      );
    }
  }

  void _drawBanknoteFiligree(Canvas canvas, Size size, Color ink) {
    // Classic engraved double inner frame (like vintage currency & Amex cards)
    final frame = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = ink.withValues(alpha: 0.22);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(7, 7, size.width - 14, size.height - 14),
        const Radius.circular(15),
      ),
      frame,
    );
    // Concentric banknote guilloche rosette on right side
    final center = Offset(size.width * 0.78, size.height * 0.56);
    final rosette = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85
      ..color = ink.withValues(alpha: 0.18);
    for (var a = 0; a < 18; a++) {
      final angle = (a / 18.0) * math.pi * 2;
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angle);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 112, height: 34),
        rosette,
      );
      canvas.restore();
    }
  }

  void _drawInvestmentCurves(Canvas canvas, Size size, Color ink) {
    // Subtle ascending chart curve + horizontal portfolio gridlines
    final grid = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = ink.withValues(alpha: 0.08);
    for (double y = 32; y < size.height; y += 28) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final curve = Path()
      ..moveTo(0, size.height * 0.86)
      ..cubicTo(
        size.width * 0.26,
        size.height * 0.78,
        size.width * 0.42,
        size.height * 0.52,
        size.width * 0.66,
        size.height * 0.46,
      )
      ..cubicTo(
        size.width * 0.80,
        size.height * 0.42,
        size.width * 0.90,
        size.height * 0.22,
        size.width,
        size.height * 0.16,
      );
    canvas.drawPath(
      curve,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = ink.withValues(alpha: 0.22),
    );
  }

  void _drawFintechContours(Canvas canvas, Size size, Color ink) {
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = ink.withValues(alpha: 0.12);
    final c = Offset(size.width * 0.84, size.height * 0.76);
    for (var r = 34.0; r <= 190.0; r += 26.0) {
      canvas.drawCircle(c, r, ring);
    }
    final topArc = Offset(size.width * 0.12, -size.height * 0.25);
    for (var r = 64.0; r <= 144.0; r += 28.0) {
      canvas.drawCircle(topArc, r, ring);
    }
  }

  @override
  bool shouldRepaint(covariant _BankCardPatternPainter oldDelegate) =>
      oldDelegate.preset != preset;
}

/// Realistic metallic silver/gold EMV smartcard chip graphic.
class _EmvChipGraphic extends StatelessWidget {
  const _EmvChipGraphic({
    required this.width,
    required this.height,
    this.gold = false,
  });

  final double width;
  final double height;
  final bool gold;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(width * 0.18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gold
              ? const [
                  Color(0xFFF3DFA2),
                  Color(0xFFD6B05A),
                  Color(0xFFA88332),
                ]
              : const [
                  Color(0xFFF2F5F9),
                  Color(0xFFC5CDD8),
                  Color(0xFF9AA4B2),
                ],
        ),
        border: Border.all(
          color: Colors.black.withValues(alpha: 0.28),
          width: 0.6,
        ),
      ),
      child: CustomPaint(
        painter: _EmvChipLinesPainter(),
      ),
    );
  }
}

class _EmvChipLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.75
      ..color = Colors.black.withValues(alpha: 0.34);

    canvas.drawLine(
      Offset(0, size.height * 0.35),
      Offset(size.width, size.height * 0.35),
      p,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.65),
      Offset(size.width, size.height * 0.65),
      p,
    );
    canvas.drawLine(
      Offset(size.width * 0.34, 0),
      Offset(size.width * 0.34, size.height),
      p,
    );
    canvas.drawLine(
      Offset(size.width * 0.66, 0),
      Offset(size.width * 0.66, size.height),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Crisp contactless NFC wave glyph (`))))`) for realistic card faces.
class _ContactlessNfcGlyph extends StatelessWidget {
  const _ContactlessNfcGlyph({
    required this.color,
    this.size = 20,
  });

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ContactlessNfcPainter(color: color),
      ),
    );
  }
}

class _ContactlessNfcPainter extends CustomPainter {
  const _ContactlessNfcPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..color = color;
    final origin = Offset(size.width * 0.14, size.height * 0.5);
    for (var i = 1; i <= 4; i++) {
      final r = size.width * (0.18 * i);
      canvas.drawArc(
        Rect.fromCircle(center: origin, radius: r),
        -0.65,
        1.30,
        false,
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ContactlessNfcPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _CardBrandLogo extends StatelessWidget {
  const _CardBrandLogo({
    required this.preset,
    required this.compact,
  });

  final CardBrandPreset preset;
  final bool compact;

  static const Set<CardBrandPreset> _monoWhitePresets = {
    CardBrandPreset.bca,
    CardBrandPreset.bri,
    CardBrandPreset.mandiri,
    CardBrandPreset.bsi,
    CardBrandPreset.shopeepay,
    CardBrandPreset.ovo,
  };

  static const Set<CardBrandPreset> _iconWithTitlePresets = {
    CardBrandPreset.bibit,
    CardBrandPreset.stockbit,
    CardBrandPreset.ajaib,
    CardBrandPreset.pluang,
    CardBrandPreset.linkaja,
  };

  static const Set<CardBrandPreset> _wideColorPillPresets = {
    CardBrandPreset.seabank,
    CardBrandPreset.blu,
    CardBrandPreset.cimb,
    CardBrandPreset.emas,
  };

  @override
  Widget build(BuildContext context) {
    final path = BrandLogoHelper.cardLogoPathForCode(preset.code)!;

    if (preset == CardBrandPreset.gopay || preset == CardBrandPreset.dana) {
      return ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: compact ? 20 : 28,
          maxWidth: compact ? 80 : 120,
        ),
        child: Image.asset(
          path,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
      );
    }

    if (_iconWithTitlePresets.contains(preset)) {
      final iconSz = compact ? 18.0 : 26.0;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(compact ? 5 : 7),
            child: Container(
              width: iconSz,
              height: iconSz,
              color: Colors.white.withValues(alpha: 0.94),
              padding: const EdgeInsets.all(2),
              child: Image.asset(
                path,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
              ),
            ),
          ),
          SizedBox(width: compact ? 6 : 9),
          Text(
            preset.displayName,
            style: TextStyle(
              fontSize: compact ? 12.5 : 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: Colors.white,
            ),
          ),
        ],
      );
    }

    if (_wideColorPillPresets.contains(preset)) {
      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 6 : 9,
          vertical: compact ? 3 : 5,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(compact ? 6 : 9),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: compact ? 14 : 21,
            maxWidth: compact ? 64 : 104,
          ),
          child: Image.asset(
            path,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
          ),
        ),
      );
    }

    final useWhiteMonochrome = _monoWhitePresets.contains(preset);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: compact ? 20 : 28,
        maxWidth: compact ? 74 : 116,
      ),
      child: Image.asset(
        path,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        color: useWhiteMonochrome ? Colors.white.withValues(alpha: 0.95) : null,
        colorBlendMode: useWhiteMonochrome ? BlendMode.srcIn : null,
      ),
    );
  }
}

class _CompactDarkIconButton extends StatelessWidget {
  const _CompactDarkIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: p.bgSurface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.hairlineSubtle),
            ),
            child: Icon(
              icon,
              size: 19,
              color: p.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
