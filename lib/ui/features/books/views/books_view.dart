import 'package:material_ui/material_ui.dart';
import 'package:solar_icons/solar_icons.dart';
import '../../../../domain/models/wallet_models.dart';
import '../../../core/theme/one_wallet_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../../core/widgets/one_wallet_widgets.dart';
import '../../shell/view_models/wallet_view_model.dart';

class BooksView extends StatelessWidget {
  const BooksView({
    super.key,
    required this.viewModel,
    required this.onRunRoutineNote,
  });

  final WalletViewModel viewModel;
  final void Function(String noteTemplate) onRunRoutineNote;

  Future<void> _showCreateBookDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final cashCtrl = TextEditingController();
    final digitalCtrl = TextEditingController();
    BookKind kind = BookKind.personal;
    BookMoodTint mood = BookMoodTint.midnightBlue;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          final p = OneWalletPalette.of(context);
          final isLight = p.isLight;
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
              Text(
                'Buku Baru',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: BookKind.values.map((k) {
                  final selected = kind == k;
                  return ChoiceChip(
                    label: Text(
                      k.label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.8,
                        color: selected ? p.textPrimary : p.textSecondary,
                      ),
                    ),
                    selected: selected,
                    onSelected: (_) => setModalState(() => kind = k),
                    backgroundColor: p.bgCanvas,
                    selectedColor: p.bgSurfaceElevated,
                    side: BorderSide(
                      color: selected ? p.textPrimary : p.hairlineSubtle,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Nama Buku'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: cashCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Cash (Rp)',
                        hintText: '0',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: digitalCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Digital (Rp)',
                        hintText: '0',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: BookMoodTint.values.map((m) {
                  final sel = m == mood;
                  return GestureDetector(
                    onTap: () => setModalState(() => mood = m),
                    child: Container(
                      width: 34,
                      height: 34,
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
                          color: sel ? p.textPrimary : p.hairline,
                          width: sel ? 2 : 1,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  if (name.isEmpty) return;
                  final cashRaw =
                      cashCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
                  final digitalRaw =
                      digitalCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
                  final cash = cashRaw.isEmpty ? 0 : (int.tryParse(cashRaw) ?? 0);
                  final digital =
                      digitalRaw.isEmpty ? 0 : (int.tryParse(digitalRaw) ?? 0);
                  await viewModel.createBook(
                    name: name,
                    kind: kind,
                    cashBudget: cash,
                    digitalBudget: digital,
                    moodCode: mood.code,
                  );
                  if (context.mounted) Navigator.of(context).pop();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: p.textPrimary,
                  foregroundColor: isLight ? Colors.white : OneWalletColors.bgPitch,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Simpan',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        );
        },
      ),
    );
  }

  Future<void> _showEditBookDialog(
    BuildContext context,
    WalletBook book,
  ) async {
    final nameCtrl = TextEditingController(text: book.name);
    var kind = book.kind;
    var mood = BookMoodTint.fromCode(book.moodCode);
    final canDelete = viewModel.books.length > 1;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          final p = OneWalletPalette.of(context);
          final isLight = p.isLight;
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
                Text(
                  'Edit Buku',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Buku'),
                ),
                const SizedBox(height: 14),
                Text(
                  'TIPE BUKU',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.1,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: BookKind.values.map((k) {
                    final selected = kind == k;
                    return ChoiceChip(
                      label: Text(
                        k.label,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.8,
                          color: selected ? p.textPrimary : p.textSecondary,
                        ),
                      ),
                      selected: selected,
                      onSelected: (_) => setModalState(() => kind = k),
                      backgroundColor: p.bgCanvas,
                      selectedColor: p.bgSurfaceElevated,
                      side: BorderSide(
                        color: selected ? p.textPrimary : p.hairlineSubtle,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Text(
                  'NUANSA',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.1,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: BookMoodTint.values.map((m) {
                    final sel = m == mood;
                    return GestureDetector(
                      onTap: () => setModalState(() => mood = m),
                      child: Container(
                        width: 34,
                        height: 34,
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
                            color: sel ? p.textPrimary : p.hairline,
                            width: sel ? 2.2 : 1,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () async {
                    final trimmed = nameCtrl.text.trim();
                    if (trimmed.isEmpty) return;
                    await viewModel.updateBook(
                      bookId: book.id,
                      name: trimmed,
                      kind: kind,
                      moodCode: mood.code,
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
                    'Simpan Perubahan',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
                if (canDelete) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () async {
                      await viewModel.deleteBook(book.id);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: OneWalletColors.statusError,
                    ),
                    child: const Text('Hapus Buku'),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openBookDetailSheet(
    BuildContext context,
    WalletBook book,
  ) async {
    await viewModel.selectBook(book.id);
    if (!context.mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _OrwalBookHubSheet(
        viewModel: viewModel,
        onRunRoutineNote: (note) {
          Navigator.of(context).pop();
          onRunRoutineNote(note);
        },
      ),
    );
  }

  IconData _iconForBookKind(BookKind kind) => switch (kind) {
        BookKind.personal => SolarIconsBold.userCircle,
        BookKind.savings => SolarIconsBold.safeSquare,
        BookKind.shared => SolarIconsBold.usersGroupRounded,
        BookKind.business => SolarIconsBold.caseMinimalistic,
      };

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    final books = viewModel.books;
    final activeBook = viewModel.activeBook ?? (books.isNotEmpty ? books.first : null);
    final activeId = activeBook?.id;
    final activeCounts = activeBook != null ? viewModel.bookCounts[activeBook.id] : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 118),
      children: [
        // Header: Title + New Book button
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Buku Catatan',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    color: p.textPrimary,
                  ),
                ),
                Text(
                  '${books.length} buku tersimpan lokal',
                  style: TextStyle(
                    fontSize: 12,
                    color: p.textSecondary,
                  ),
                ),
              ],
            ),
            Material(
              color: p.bgSurface,
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                onTap: () => _showCreateBookDialog(context),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: p.hairlineSubtle),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        SolarIconsOutline.addCircle,
                        size: 16,
                        color: p.textPrimary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Baru',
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
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Active Book Compact Matte Summary Card (zero glass/glow)
        if (activeBook != null) ...[
          OneUiSurfaceCard(
            onTap: () => _openBookDetailSheet(context, activeBook),
            borderRadius: 18,
            color: p.bgSurfaceSolid,
            padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
            borderColor: p.hairlineSubtle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: p.bgSurfaceElevated,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        _iconForBookKind(activeBook.kind),
                        size: 18,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'BUKU AKTIF · ${activeBook.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.8,
                              color: p.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            viewModel.hideBalances
                                ? 'Sisa Rp ••••••'
                                : 'Sisa ${CurrencyFormatter.formatRupiah(viewModel.totalRemaining)}',
                            style: OneWalletTheme.tabularStyle(
                              TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _openBookDetailSheet(context, activeBook),
                      style: TextButton.styleFrom(
                        foregroundColor: p.textPrimary,
                        backgroundColor: p.bgSurfaceElevated,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 7,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(SolarIconsOutline.layers, size: 14),
                      label: Text(
                        'Kelola (${activeCounts?.categories ?? 0})',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                WalletSegmentedBar(
                  cashRemaining: viewModel.cashRemaining,
                  digitalRemaining: viewModel.digitalRemaining,
                  totalBudget: viewModel.totalPool,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
        ],

        // Section Label for Matte Physical Bookshelf
        Text(
          'RAK BUKU',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 12),

        // 2-Column Tactile Matte Hardbound Bookshelf (flat cloth cover, paper belly label, zero glow!)
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: books.length + 1,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 20,
            childAspectRatio: 0.74,
          ),
          itemBuilder: (context, index) {
            if (index == books.length) {
              return _NewBookPlaceholder(
                onTap: () => _showCreateBookDialog(context),
              );
            }

            final book = books[index];
            final isSelected = book.id == activeId;
            final mood = BookMoodTint.fromCode(book.moodCode);
            final counts = viewModel.bookCounts[book.id];
            final spent =
                (counts?.cashSpent ?? 0) + (counts?.digitalSpent ?? 0);

            return _PhysicalHardcoverBook(
              book: book,
              mood: mood,
              kindIcon: _iconForBookKind(book.kind),
              isSelected: isSelected,
              subtitle: viewModel.hideBalances
                  ? 'Rp ••••••'
                  : spent > 0
                      ? 'Terpakai\n${CurrencyFormatter.formatRupiah(spent)}'
                      : (book.totalBudget > 0
                          ? 'Budget\n${CurrencyFormatter.formatRupiah(book.totalBudget)}'
                          : 'Siap dicatat'),
              categoryCount: counts?.categories ?? 0,
              onTap: () async {
                if (isSelected) {
                  await _openBookDetailSheet(context, book);
                } else {
                  await viewModel.selectBook(book.id);
                }
              },
              onEdit: () => _showEditBookDialog(context, book),
            );
          },
        ),
      ],
    );
  }
}

/// Calm, matte physical linen/cloth hardcover notebook (zero glass, zero glow).
/// Features a matte cloth spine, crease line, ivory paper page edges,
/// solid paper cover label plate, woven elastic band, and flat bookmark ribbon.
class _PhysicalHardcoverBook extends StatelessWidget {
  const _PhysicalHardcoverBook({
    required this.book,
    required this.mood,
    required this.kindIcon,
    required this.isSelected,
    required this.subtitle,
    required this.categoryCount,
    required this.onTap,
    required this.onEdit,
  });

  final WalletBook book;
  final BookMoodTint mood;
  final IconData kindIcon;
  final bool isSelected;
  final String subtitle;
  final int categoryCount;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  Color _matteCoverColor(BookMoodTint m) => switch (m) {
        BookMoodTint.midnightBlue => const Color(0xFF21344D),
        BookMoodTint.obsidian => const Color(0xFF282C34),
        BookMoodTint.forest => const Color(0xFF223C2F),
        BookMoodTint.plum => const Color(0xFF39294B),
        BookMoodTint.espresso => const Color(0xFF473729),
        BookMoodTint.burgundy => const Color(0xFF4C2332),
      };

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    final isLight = p.isLight;

    final coverColor = _matteCoverColor(mood);
    final spineColor = Color.lerp(coverColor, Colors.black, 0.24)!;
    final strapColor = Color.lerp(coverColor, Colors.black, 0.34)!;
    final ribbonColor = mood.accentFor(false);
    const labelPaperColor = Color(0xFFF6F3EC);
    const labelInkDark = Color(0xFF1C1F26);
    const labelInkSub = Color(0xFF5D6472);

    return BouncyTap(
      pressedScale: 0.97,
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // 1. Flat woven bookmark ribbon tail peeking cleanly from the bottom of active book
          if (isSelected)
            Positioned(
              left: 34,
              bottom: -10,
              child: CustomPaint(
                size: const Size(15, 21),
                painter: _BookmarkRibbonPainter(color: ribbonColor),
              ),
            ),

          // 2. Stacked ivory paper page-edge block on right & bottom
          Positioned.fill(
            child: Container(
              margin: const EdgeInsets.only(top: 4, left: 3),
              decoration: BoxDecoration(
                color: isLight
                    ? const Color(0xFFEDE8DC)
                    : const Color(0xFFCFC9BA),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  bottomLeft: Radius.circular(4),
                  topRight: Radius.circular(13),
                  bottomRight: Radius.circular(13),
                ),
                border: Border.all(
                  color: Colors.black.withValues(alpha: 0.14),
                  width: 0.7,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: isLight ? 0.10 : 0.28,
                    ),
                    blurRadius: 8,
                    offset: const Offset(2, 4),
                  ),
                ],
              ),
              child: CustomPaint(
                painter: _BookPagesEdgePainter(),
              ),
            ),
          ),

          // 3. Solid Matte Cloth Hardcover sitting cleanly over the page edges
          Positioned.fill(
            right: 5,
            bottom: 5,
            child: Container(
              decoration: BoxDecoration(
                color: coverColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  bottomLeft: Radius.circular(4),
                  topRight: Radius.circular(13),
                  bottomRight: Radius.circular(13),
                ),
                border: Border.all(
                  color: Colors.black.withValues(alpha: 0.18),
                  width: 0.8,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  // Matte Spine Band
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: 16,
                    child: Container(color: spineColor),
                  ),
                  // Clean single hinge crease groove (no glossy specular highlight)
                  Positioned(
                    left: 16,
                    top: 0,
                    bottom: 0,
                    width: 1.5,
                    child: Container(
                      color: Colors.black.withValues(alpha: 0.30),
                    ),
                  ),

                  // Matte Vertical Elastic Closure Band on right
                  Positioned(
                    right: 11,
                    top: 0,
                    bottom: 0,
                    width: 7,
                    child: Container(color: strapColor),
                  ),

                  // Cover Contents (clean archival paper label + matte footer)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 13, 24, 13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Icon(
                              kindIcon,
                              size: 18,
                              color: Colors.white.withValues(alpha: 0.80),
                            ),
                            InkWell(
                              onTap: onEdit,
                              borderRadius: BorderRadius.circular(7),
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: Icon(
                                  SolarIconsOutline.pen2,
                                  size: 14,
                                  color: Colors.white.withValues(alpha: 0.72),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        // Solid matte ivory archival paper title plate (like real linen notebooks)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: labelPaperColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                book.kind.label,
                                style: const TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.0,
                                  color: labelInkSub,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                book.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  height: 1.18,
                                  color: labelInkDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: OneWalletTheme.tabularStyle(
                            TextStyle(
                              fontSize: 11,
                              height: 1.32,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.82),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        if (isSelected)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: labelPaperColor,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'AKTIF',
                              style: TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.7,
                                color: coverColor,
                              ),
                            ),
                          )
                        else
                          Text(
                            '$categoryCount kategori',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.white.withValues(alpha: 0.62),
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
    );
  }
}

class _NewBookPlaceholder extends StatelessWidget {
  const _NewBookPlaceholder({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    return BouncyTap(
      pressedScale: 0.97,
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 5, bottom: 5),
        decoration: BoxDecoration(
          color: p.bgSurfaceSolid,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(4),
            bottomLeft: Radius.circular(4),
            topRight: Radius.circular(13),
            bottomRight: Radius.circular(13),
          ),
          border: Border.all(color: p.hairlineSubtle, width: 1.0),
        ),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 15,
              child: Container(
                decoration: BoxDecoration(
                  color: p.bgSurfaceElevated,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(3),
                    bottomLeft: Radius.circular(3),
                  ),
                ),
              ),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: p.bgSurfaceElevated,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        SolarIconsOutline.addCircle,
                        size: 20,
                        color: p.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Buku Baru',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookPagesEdgePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.black.withValues(alpha: 0.14)
      ..strokeWidth = 0.7;
    // Fine vertical paper page-stack lines on right edge
    for (double x = size.width - 4.5; x < size.width - 1; x += 1.6) {
      canvas.drawLine(Offset(x, 8), Offset(x, size.height - 8), p);
    }
    // Fine horizontal paper page-stack lines along bottom edge
    for (double y = size.height - 4.5; y < size.height - 1; y += 1.6) {
      canvas.drawLine(Offset(8, y), Offset(size.width - 8, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BookmarkRibbonPainter extends CustomPainter {
  const _BookmarkRibbonPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width / 2, size.height - 5.5)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _BookmarkRibbonPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _OrwalBookHubSheet extends StatefulWidget {
  const _OrwalBookHubSheet({
    required this.viewModel,
    required this.onRunRoutineNote,
  });

  final WalletViewModel viewModel;
  final void Function(String noteTemplate) onRunRoutineNote;

  @override
  State<_OrwalBookHubSheet> createState() => _OrwalBookHubSheetState();
}

class _OrwalBookHubSheetState extends State<_OrwalBookHubSheet> {
  int _tab = 0; // 0: Budget, 1: Routines, 2: Categories, 3: Shops
  final Set<String> _expandedCategoryGroups = {};

  Future<void> _editBookBudgetDialog(WalletBook book) async {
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
                labelText: 'Cash (Rp)',
                hintText: '0',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: digitalCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Digital (Rp)',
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
              await widget.viewModel.updateActiveBookSettings(
                cashBudget: cRaw.isEmpty ? 0 : (int.tryParse(cRaw) ?? 0),
                digitalBudget: dRaw.isEmpty ? 0 : (int.tryParse(dRaw) ?? 0),
              );
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickStartDay(WalletBook book) async {
    final chosen = book.budgetStartDay;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tanggal Siklus'),
        content: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [1, 5, 10, 15, 20, 25, 28].map((day) {
            return ChoiceChip(
              label: Text('Tgl $day'),
              selected: day == chosen,
              onSelected: (_) async {
                await widget.viewModel
                    .updateActiveBookSettings(budgetStartDay: day);
                if (context.mounted) Navigator.of(context).pop();
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  Future<void> _addRoutineDialog() async {
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    WalletSource wallet = WalletSource.digital;
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDState) => AlertDialog(
          title: const Text('Tambah Routine'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Nama'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Nominal (Rp)'),
              ),
              const SizedBox(height: 10),
              SegmentedButton<WalletSource>(
                segments: const [
                  ButtonSegment(value: WalletSource.cash, label: Text('Cash')),
                  ButtonSegment(
                    value: WalletSource.digital,
                    label: Text('Digital'),
                  ),
                ],
                selected: {wallet},
                onSelectionChanged: (s) => setDState(() => wallet = s.first),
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
                final title = titleCtrl.text.trim();
                final amt = int.tryParse(
                      amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                    ) ??
                    0;
                if (title.isEmpty || amt <= 0) return;
                final kVal =
                    (amt / 1000).toStringAsFixed(amt % 1000 == 0 ? 0 : 1);
                await widget.viewModel.addRoutine(
                  title: title,
                  amount: amt,
                  wallet: wallet,
                  categoryName: 'Bills & Utilities',
                  dayOfMonth: 1,
                  noteTemplate: '${title.toLowerCase()} $kVal ${wallet.code}',
                );
                if (context.mounted) Navigator.of(context).pop();
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addCategoryDialog() async {
    final nameCtrl = TextEditingController();
    final groupCtrl = TextEditingController(text: 'Lifestyle');
    final kwCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tambah Kategori'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Nama Kategori'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: groupCtrl,
              decoration: const InputDecoration(labelText: 'Grup'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: kwCtrl,
              decoration: const InputDecoration(labelText: 'Kata Kunci (koma)'),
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
              if (nameCtrl.text.trim().isEmpty) return;
              final kws = kwCtrl.text
                  .split(',')
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList();
              await widget.viewModel.addCategory(
                name: nameCtrl.text,
                groupName: groupCtrl.text.trim().isEmpty
                    ? 'Lifestyle'
                    : groupCtrl.text,
                iconKey: 'label',
                colorHex: 0xFF5AA9FF,
                keywords: kws,
              );
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _addShopDialog() async {
    final aliasCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tambah Toko (@)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: aliasCtrl,
              decoration: const InputDecoration(labelText: 'Alias (tanpa @)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Nama Toko'),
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
              if (aliasCtrl.text.trim().isEmpty ||
                  nameCtrl.text.trim().isEmpty) {
                return;
              }
              await widget.viewModel.addShop(
                alias: aliasCtrl.text,
                displayName: nameCtrl.text,
                defaultCategory: 'Groceries',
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
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final p = OneWalletPalette.of(context);
        final book = widget.viewModel.activeBook;
        if (book == null) return const SizedBox.shrink();

        final hasBudget = book.totalBudget > 0;
        final totalBudget = hasBudget ? book.totalBudget : 0;
        final cashRatio =
            hasBudget ? (book.cashBudget / totalBudget).clamp(0.0, 1.0) : 0.5;
        final cashPct = hasBudget ? (cashRatio * 100).round() : 0;
        final digitalPct = hasBudget ? (100 - cashPct) : 0;

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          minChildSize: 0.5,
          maxChildSize: 0.92,
          builder: (context, scrollCtrl) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          book.kind.label,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.2,
                            color: p.textSecondary,
                          ),
                        ),
                        Text(
                          book.name,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    if (_tab != 0)
                      Material(
                        color: p.bgSurfaceElevated,
                        borderRadius: BorderRadius.circular(999),
                        child: InkWell(
                          onTap: () {
                            if (_tab == 1) _addRoutineDialog();
                            if (_tab == 2) _addCategoryDialog();
                            if (_tab == 3) _addShopDialog();
                          },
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
                                  SolarIconsOutline.addCircle,
                                  size: 15,
                                  color: p.textPrimary,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'Tambah',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: p.textPrimary,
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
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _HubPill(
                        label: 'Budget',
                        selected: _tab == 0,
                        onTap: () => setState(() => _tab = 0),
                      ),
                      const SizedBox(width: 8),
                      _HubPill(
                        label: 'Routines (${widget.viewModel.routines.length})',
                        selected: _tab == 1,
                        onTap: () => setState(() => _tab = 1),
                      ),
                      const SizedBox(width: 8),
                      _HubPill(
                        label: 'Categories',
                        selected: _tab == 2,
                        onTap: () => setState(() => _tab = 2),
                      ),
                      const SizedBox(width: 8),
                      _HubPill(
                        label: 'Shops (${widget.viewModel.shops.length})',
                        selected: _tab == 3,
                        onTap: () => setState(() => _tab = 3),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView(
                    controller: scrollCtrl,
                    children: [
                      if (_tab == 0) ...[
                        OneUiSurfaceCard(
                          color: p.bgCanvas,
                          borderColor: p.hairlineSubtle,
                          borderRadius: 20,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'BUDGET MONTH',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.2,
                                  color: p.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                children: [
                                  ActionChip(
                                    backgroundColor: p.bgSurfaceElevated,
                                    side: BorderSide(color: p.hairlineSubtle),
                                    avatar: Icon(
                                      SolarIconsOutline.calendar,
                                      size: 15,
                                      color: p.textPrimary,
                                    ),
                                    label: Text(
                                      'Mulai tgl ${book.budgetStartDay}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: p.textPrimary,
                                      ),
                                    ),
                                    onPressed: () => _pickStartDay(book),
                                  ),
                                  Chip(
                                    backgroundColor: p.bgSurfaceElevated,
                                    side: BorderSide(color: p.hairlineSubtle),
                                    avatar: Icon(
                                      SolarIconsOutline.restart,
                                      size: 14,
                                      color: p.textPrimary,
                                    ),
                                    label: Text(
                                      'Bulanan',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: p.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        OneUiSurfaceCard(
                          color: p.bgCanvas,
                          borderColor: p.hairlineSubtle,
                          borderRadius: 20,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'SPLIT BY PAYMENT',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 1.2,
                                      color: p.textSecondary,
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () => _editBookBudgetDialog(book),
                                    borderRadius: BorderRadius.circular(8),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      child: Text(
                                        'Atur',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: p.accentBlue,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              PaymentSplitDotSlider(
                                cashRatio: cashRatio,
                                onChanged: (newRatio) {
                                  if (totalBudget <= 0) return;
                                  final newCash =
                                      (totalBudget * newRatio).round();
                                  final newDigital = totalBudget - newCash;
                                  widget.viewModel.updateActiveBookSettings(
                                    cashBudget: newCash,
                                    digitalBudget: newDigital,
                                  );
                                },
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: ['0%', '25%', '50%', '75%', '100%']
                                    .map(
                                      (lbl) => Text(
                                        lbl,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          color: p.textMuted,
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  const WalletDotGlyph(
                                    wallet: WalletSource.cash,
                                    size: 8,
                                  ),
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    width: 42,
                                    child: Text(
                                      '$cashPct%',
                                      style: OneWalletTheme.tabularStyle(
                                        TextStyle(
                                          fontSize: 13,
                                          color: p.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Text(
                                    'CASH',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    CurrencyFormatter.formatRupiah(
                                      book.cashBudget,
                                    ),
                                    style: OneWalletTheme.tabularStyle(
                                      TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: p.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  const WalletDotGlyph(
                                    wallet: WalletSource.digital,
                                    size: 8,
                                  ),
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    width: 42,
                                    child: Text(
                                      '$digitalPct%',
                                      style: OneWalletTheme.tabularStyle(
                                        TextStyle(
                                          fontSize: 13,
                                          color: p.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Text(
                                    'DIGITAL',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    CurrencyFormatter.formatRupiah(
                                      book.digitalBudget,
                                    ),
                                    style: OneWalletTheme.tabularStyle(
                                      TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: p.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],

                      if (_tab == 1)
                        OneUiSurfaceCard(
                          color: p.bgCanvas,
                          borderColor: p.hairlineSubtle,
                          borderRadius: 20,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ACTIVE ROUTINES',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.2,
                                  color: p.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              ...widget.viewModel.routines.map(
                                (r) => InkWell(
                                  onTap: () =>
                                      widget.onRunRoutineNote(r.noteTemplate),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 9,
                                      horizontal: 4,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          SolarIconsOutline.bolt,
                                          size: 17,
                                          color: p.textSecondary,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            r.title,
                                            style: TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w500,
                                              color: p.textPrimary,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          CurrencyFormatter.formatRupiah(
                                            r.amount,
                                          ),
                                          style: OneWalletTheme.tabularStyle(
                                            TextStyle(
                                              fontSize: 13.5,
                                              color: p.textSecondary,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: () => widget.viewModel
                                              .deleteRoutine(r.id),
                                          icon: Icon(
                                            SolarIconsOutline.trashBinTrash,
                                            size: 16,
                                            color: p.textMuted,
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

                      if (_tab == 2) _buildCategoryTree(p),

                      if (_tab == 3)
                        OneUiSurfaceCard(
                          color: p.bgCanvas,
                          borderColor: p.hairlineSubtle,
                          borderRadius: 20,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: widget.viewModel.shops.map((shop) {
                              final stat = widget.viewModel.shopVisitStats
                                  .where(
                                    (s) => s.shopName == shop.displayName,
                                  )
                                  .firstOrNull;
                              final hasLogo = BrandLogoHelper.assetPathForName(
                                    shop.displayName,
                                  ) !=
                                  null;
                              final visits = stat?.visits ?? 0;
                              final sub = stat?.lastVisit == null
                                  ? '@${shop.alias} · $visits visits'
                                  : '@${shop.alias} · $visits visits · ${CurrencyFormatter.formatShortDate(stat!.lastVisit!)}';
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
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
                                            : p.bgSurfaceElevated,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Center(
                                        child: BrandLogoWidget(
                                          name: shop.displayName,
                                          height: 18,
                                          maxWidth: 26,
                                          fallbackIcon: SolarIconsOutline.shop,
                                          fallbackColor: p.textPrimary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            shop.displayName,
                                            style: TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w600,
                                              color: p.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            sub,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: p.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () =>
                                          widget.viewModel.deleteShop(shop.id),
                                      icon: Icon(
                                        SolarIconsOutline.trashBinTrash,
                                        size: 16,
                                        color: p.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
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
        );
      },
    );
  }

  Widget _buildCategoryTree(OneWalletPalette p) {
    final Map<String, List<CategoryItem>> grouped = {};
    for (final c in widget.viewModel.categories) {
      grouped.putIfAbsent(c.groupName, () => []).add(c);
    }

    return OneUiSurfaceCard(
      color: p.bgCanvas,
      borderColor: p.hairlineSubtle,
      borderRadius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        children: grouped.entries.map((entry) {
          final groupName = entry.key;
          final subs = entry.value;
          final first = subs.first;
          final expanded = _expandedCategoryGroups.contains(groupName);
          final entries = widget.viewModel.entriesCountForGroup(groupName);

          return Column(
            children: [
              InkWell(
                onTap: () {
                  setState(() {
                    if (expanded) {
                      _expandedCategoryGroups.remove(groupName);
                    } else {
                      _expandedCategoryGroups.add(groupName);
                    }
                  });
                },
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      CategoryIconBadge(
                        iconKey: first.iconKey,
                        colorHex: first.colorHex,
                        size: 38,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              groupName,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: p.textPrimary,
                              ),
                            ),
                            Text(
                              '${subs.length} subs · $entries entries',
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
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
              ),
              if (expanded)
                Padding(
                  padding: const EdgeInsets.only(left: 50, bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: subs
                        .map(
                          (sub) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    sub.name,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${sub.keywords.length}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: p.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _HubPill extends StatelessWidget {
  const _HubPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    return Material(
      color: selected ? p.textPrimary : p.bgSurfaceElevated,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: selected
                ? null
                : Border.all(color: p.hairlineSubtle, width: 0.8),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: selected
                  ? (p.isLight ? Colors.white : OneWalletColors.bgPitch)
                  : p.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
