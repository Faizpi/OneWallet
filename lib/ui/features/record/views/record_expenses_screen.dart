import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:solar_icons/solar_icons.dart';
import '../../../../domain/models/wallet_models.dart';
import '../../../core/theme/one_wallet_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../../core/widgets/one_wallet_widgets.dart';
import '../../shell/view_models/wallet_view_model.dart';
import '../view_models/record_expenses_view_model.dart';

class RecordExpensesScreen extends StatefulWidget {
  const RecordExpensesScreen({
    super.key,
    required this.walletViewModel,
    this.initialMode = CaptureInputMode.type,
    this.initialText = '',
  });

  final WalletViewModel walletViewModel;
  final CaptureInputMode initialMode;
  final String initialText;

  @override
  State<RecordExpensesScreen> createState() => _RecordExpensesScreenState();
}

class _RecordExpensesScreenState extends State<RecordExpensesScreen> {
  late final RecordExpensesViewModel _vm;
  late final TextEditingController _editorController;
  final FocusNode _editorFocus = FocusNode();
  final ScrollController _previewScrollController = ScrollController();
  int _lastPreviewItemCount = 0;

  @override
  void initState() {
    super.initState();
    _vm = RecordExpensesViewModel(
      walletViewModel: widget.walletViewModel,
      initialMode: widget.initialMode,
      initialText: widget.initialText,
    );
    _editorController = TextEditingController(text: widget.initialText);
    _vm.addListener(_handleParsedChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.initialMode == CaptureInputMode.type) {
        _editorFocus.requestFocus();
      } else if (widget.initialMode == CaptureInputMode.voice) {
        _vm.startVoiceCapture(onEditorTextUpdated: _syncControllerText);
      }
    });
  }

  void _handleParsedChanged() {
    final count = _vm.parsed.allItems.length;
    if (count > _lastPreviewItemCount) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_previewScrollController.hasClients) return;
        _previewScrollController.animateTo(
          _previewScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
        );
      });
    }
    _lastPreviewItemCount = count;
  }

  void _syncControllerText(String newText) {
    if (_editorController.text == newText) return;
    _editorController.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: newText.length),
    );
  }

  int _currentCursorLine() {
    final sel = _editorController.selection;
    final offset = sel.isValid
        ? sel.baseOffset.clamp(0, _editorController.text.length)
        : _editorController.text.length;
    return '\n'.allMatches(_editorController.text.substring(0, offset)).length;
  }

  ParsedLineStatus? _activeLineStatus() {
    final lineIdx = _currentCursorLine();
    for (final st in _vm.parsed.lineStatuses) {
      if (st.lineIndex == lineIdx) return st;
    }
    return null;
  }

  @override
  void dispose() {
    _vm.removeListener(_handleParsedChanged);
    _previewScrollController.dispose();
    _editorController.dispose();
    _editorFocus.dispose();
    _vm.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    final ok = await _vm.saveAll();
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    }
  }

  void _showSyntaxGuide() {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        final p = OneWalletPalette.of(context);
        return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 26),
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
              const SizedBox(height: 16),
              Text(
                'Format Singkat',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              _syntaxChip('kopi 25 bca', p),
              _syntaxChip('+gajian 5jt bca', p),
              _syntaxChip('@indo digital\n|gas 120\n|galon 40', p),
              _syntaxChip('12  /  131026', p),
            ],
          ),
        ),
      );
      },
    );
  }

  Widget _syntaxChip(String code, OneWalletPalette p) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: p.bgEditor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.hairlineSubtle),
      ),
      child: Text(
        code,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: p.textPrimary,
        ),
      ),
    );
  }

  Future<void> _pickCategoryForLine(int lineIndex, {String? itemTitle}) async {
    final chosen = await showModalBottomSheet<CategoryItem>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.62,
          minChildSize: 0.4,
          maxChildSize: 0.85,
          builder: (context, scrollController) {
            final p = OneWalletPalette.of(context);
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Column(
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
                    'Kategori',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.separated(
                      controller: scrollController,
                      itemCount: _vm.bookCategories.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final cat = _vm.bookCategories[i];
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
                                size: 34,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      cat.name,
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w600,
                                        color: p.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      cat.groupName,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: p.textSecondary,
                                      ),
                                    ),
                                  ],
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
            );
          },
        );
      },
    );

    if (chosen != null) {
      await _vm.assignCategoryForLine(
        lineIndex,
        chosen,
        itemTitle: itemTitle,
      );
    }
  }

  Future<void> _pickBook() async {
    final books = widget.walletViewModel.books;
    final selected = await showModalBottomSheet<WalletBook>(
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
                'Buku',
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
                    onTap: () => Navigator.of(context).pop(b),
                    borderRadius: 16,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    color: b.id == _vm.selectedBookId
                        ? p.bgSurfaceElevated
                        : p.bgCanvas,
                    borderColor: b.id == _vm.selectedBookId
                        ? p.hairline
                        : p.hairlineSubtle,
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
                        if (b.id == _vm.selectedBookId)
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

    if (selected != null) {
      await _vm.selectBook(selected.id);
    }
  }

  Future<void> _pickDateAndAppend() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 1),
    );
    if (picked != null) {
      final updated = _vm.appendDateHeader(picked);
      _syncControllerText(updated);
      _editorFocus.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        final p = OneWalletPalette.of(context);
        final activeBookName = widget.walletViewModel.books
                .where((b) => b.id == _vm.selectedBookId)
                .firstOrNull
                ?.name ??
            'My Book';
        final canSave = _vm.parsed.allItems.isNotEmpty &&
            !_vm.parsed.hasBlockingErrors &&
            !_vm.isSaving;
        final activeLine = _activeLineStatus();

        final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
        final keyboardOpen = keyboardInset > 80;
        final moodAccent =
            widget.walletViewModel.activeMood.accentFor(p.isLight);
        final itemCount = _vm.parsed.allItems.length;

        return Scaffold(
          backgroundColor: p.bgCanvas,
          resizeToAvoidBottomInset: true,
          body: DiagonalAmbientCanvas(
            mood: widget.walletViewModel.activeMood,
            intensity: 0.72,
            child: SafeArea(
              bottom: !keyboardOpen,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final availH = constraints.maxHeight;
                  final compact = keyboardOpen || availH < 520;
                  final editorHeight = compact
                      ? (availH * 0.18).clamp(58.0, 82.0)
                      : (_vm.mode == CaptureInputMode.type ? 104.0 : 84.0);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. TOP HEADER: Back | Book Picker Pill | Primary Save Pill
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          14,
                          compact ? 6 : 10,
                          14,
                          compact ? 6 : 8,
                        ),
                        child: Row(
                          children: [
                            _OrwalCircleButton(
                              icon: SolarIconsOutline.altArrowLeft,
                              tooltip: 'Kembali',
                              onTap: () => Navigator.of(context).pop(false),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Center(
                                child: InkWell(
                                  onTap: _pickBook,
                                  borderRadius: BorderRadius.circular(999),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.bgPill,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: p.hairlineSubtle,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const StarMascot(size: 16),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            activeBookName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: p.textPrimary,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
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
                            ),
                            const SizedBox(width: 10),
                            FilledButton.icon(
                              onPressed: canSave ? _handleSave : null,
                              style: FilledButton.styleFrom(
                                backgroundColor:
                                    canSave ? moodAccent : p.iconCircleBg,
                                foregroundColor:
                                    canSave ? Colors.white : p.textMuted,
                                disabledBackgroundColor: p.iconCircleBg,
                                disabledForegroundColor: p.textMuted,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                minimumSize: const Size(0, 40),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              icon: _vm.isSaving
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(
                                      SolarIconsBold.checkCircle,
                                      size: 16,
                                    ),
                              label: Text(
                                itemCount > 0 ? 'Simpan ($itemCount)' : 'Simpan',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // 2. TOP MODE & TYPE BAR: [Keluar | + Masuk] on left, [Ketik | Suara | Scan] on right
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          compact ? 8 : 10,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: p.bgGlassCard,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: p.hairlineSubtle,
                                  width: 0.8,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _TypeToggleChip(
                                    label: 'Keluar',
                                    selected: _vm.defaultType ==
                                        TransactionType.expense,
                                    activeColor: p.bgSurfaceElevated,
                                    activeTextColor: p.textPrimary,
                                    onTap: () => _vm.setDefaultType(
                                      TransactionType.expense,
                                    ),
                                  ),
                                  _TypeToggleChip(
                                    label: '+ Masuk',
                                    selected: _vm.defaultType ==
                                        TransactionType.income,
                                    activeColor:
                                        p.walletCash.withValues(alpha: 0.22),
                                    activeTextColor: p.walletCash,
                                    onTap: () => _vm.setDefaultType(
                                      TransactionType.income,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: p.bgGlassCard,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: p.hairlineSubtle,
                                  width: 0.8,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _TopModeIconChip(
                                    icon: SolarIconsOutline.keyboard,
                                    tooltip: 'Ketik',
                                    selected: _vm.mode == CaptureInputMode.type,
                                    onTap: () {
                                      _vm.setMode(CaptureInputMode.type);
                                      _editorFocus.requestFocus();
                                    },
                                  ),
                                  _TopModeIconChip(
                                    icon: SolarIconsOutline.soundwave,
                                    tooltip: 'Suara',
                                    selected:
                                        _vm.mode == CaptureInputMode.voice,
                                    onTap: () {
                                      _editorFocus.unfocus();
                                      _vm.setMode(CaptureInputMode.voice);
                                    },
                                  ),
                                  _TopModeIconChip(
                                    icon: SolarIconsOutline.scanner,
                                    tooltip: 'Scan Struk',
                                    selected: _vm.mode == CaptureInputMode.scan,
                                    onTap: () {
                                      _editorFocus.unfocus();
                                      _vm.setMode(CaptureInputMode.scan);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // 3. FLOATING TOP COMPOSER CARD (100% original OneWallet layout!)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Container(
                          decoration: BoxDecoration(
                            color: p.bgSurfaceSolid,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: _editorFocus.hasFocus
                                  ? moodAccent.withValues(alpha: 0.45)
                                  : p.hairlineSubtle,
                              width: 1.0,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: p.isLight ? 0.06 : 0.30,
                                ),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Composer Top Status Micro-Bar
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  10,
                                  10,
                                  4,
                                ),
                                child: Row(
                                  children: [
                                    _ComposerStatusPill(
                                      itemCount: itemCount,
                                      warnings: _vm.parsed.warningCount,
                                      errors: _vm.parsed.errorCount,
                                      accent: moodAccent,
                                    ),
                                    const Spacer(),
                                    InkWell(
                                      onTap: _showSyntaxGuide,
                                      borderRadius: BorderRadius.circular(999),
                                      child: Padding(
                                        padding: const EdgeInsets.all(5),
                                        child: Icon(
                                          SolarIconsOutline.infoCircle,
                                          size: 16,
                                          color: p.textSecondary,
                                        ),
                                      ),
                                    ),
                                    if (keyboardOpen) ...[
                                      const SizedBox(width: 2),
                                      InkWell(
                                        onTap: () => _editorFocus.unfocus(),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        child: Padding(
                                          padding: const EdgeInsets.all(5),
                                          child: Icon(
                                            SolarIconsOutline.altArrowDown,
                                            size: 16,
                                            color: p.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),

                              // Clean Full-Width Note Area
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  curve: Curves.easeOutCubic,
                                  height: editorHeight,
                                  child: TextField(
                                    controller: _editorController,
                                    focusNode: _editorFocus,
                                    maxLines: null,
                                    expands: true,
                                    cursorColor: moodAccent,
                                    keyboardType: TextInputType.multiline,
                                    textInputAction: TextInputAction.newline,
                                    style: TextStyle(
                                      fontFamily: OneWalletTheme.fontFamily,
                                      fontSize: 15,
                                      height: 1.50,
                                      color: p.textPrimary,
                                    ),
                                    decoration: InputDecoration(
                                      filled: false,
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      contentPadding: EdgeInsets.zero,
                                      hintText: _vm.defaultType ==
                                              TransactionType.income
                                          ? 'Tulis pemasukan... misal: gajian 5jt bca'
                                          : 'Tulis transaksi... misal: kopi 28 gopay',
                                      hintStyle: TextStyle(
                                        fontSize: 14.2,
                                        height: 1.50,
                                        color: p.textMuted,
                                      ),
                                    ),
                                    onChanged: _vm.updateText,
                                    onTap: () => setState(() {}),
                                  ),
                                ),
                              ),

                              if (_vm.mode == CaptureInputMode.voice)
                                _buildInlineVoiceBar(p),

                              if (_vm.mode == CaptureInputMode.scan)
                                _buildInlineScanBar(p, moodAccent),

                              if (_vm.statusBanner != null)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    14,
                                    4,
                                    14,
                                    4,
                                  ),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      _vm.statusBanner!,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: p.textSecondary,
                                      ),
                                    ),
                                  ),
                                ),

                              Divider(
                                height: 1,
                                color: p.hairlineSubtle,
                              ),

                              // Composer Footer: Original [Tunai | Digital] Segmented Pill + Quick Chips
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  10,
                                  8,
                                  10,
                                  8,
                                ),
                                child: Row(
                                  children: [
                                    // Original 2-segment wallet selector (replaces Orwal's single flip button!)
                                    Container(
                                      padding: const EdgeInsets.all(2.5),
                                      decoration: BoxDecoration(
                                        color: p.bgEditor,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          _WalletMiniPill(
                                            wallet: WalletSource.cash,
                                            label: 'Tunai',
                                            selected: _vm.defaultWallet ==
                                                WalletSource.cash,
                                            onTap: () {
                                              if (_vm.defaultWallet !=
                                                  WalletSource.cash) {
                                                _vm.toggleDefaultWallet();
                                              }
                                            },
                                          ),
                                          _WalletMiniPill(
                                            wallet: WalletSource.digital,
                                            label: 'Digital',
                                            selected: _vm.defaultWallet ==
                                                WalletSource.digital,
                                            onTap: () {
                                              if (_vm.defaultWallet !=
                                                  WalletSource.digital) {
                                                _vm.toggleDefaultWallet();
                                              }
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: SizedBox(
                                        height: 30,
                                        child: ListView(
                                          scrollDirection: Axis.horizontal,
                                          children:
                                              _buildContextPills(activeLine),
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

                      if (_vm.learnedToast != null && !compact)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: p.bgSurface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: p.hairlineSubtle),
                            ),
                            child: Row(
                              children: [
                                CategoryIconBadge(
                                  iconKey: _vm.learnedToast!.iconKey,
                                  colorHex: _vm.learnedToast!.colorHex,
                                  size: 24,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    '${_vm.learnedToast!.itemTitle} -> ${_vm.learnedToast!.categoryName}',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                ),
                                InkWell(
                                  onTap: _vm.dismissLearnedToast,
                                  child: Icon(
                                    SolarIconsOutline.closeCircle,
                                    size: 16,
                                    color: p.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                      // 4. LIVE PARSED FEED BELOW COMPOSER (Always visible & scrolls above keyboard!)
                      if (_vm.parsed.sections.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'HASIL TERBACA',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.1,
                                  color: p.textSecondary,
                                ),
                              ),
                              Text(
                                CurrencyFormatter.formatRupiah(
                                  _vm.parsed.grandTotal,
                                ),
                                style: OneWalletTheme.tabularStyle(
                                  TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: p.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      Expanded(
                        child: _buildLivePreview(),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLivePreview() {
    if (_vm.parsed.sections.isEmpty) {
      return const Center(
        child: IgnorePointer(
          child: StarMascot(size: 74, opacity: 0.24),
        ),
      );
    }

    return ListView.separated(
      controller: _previewScrollController,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      itemCount: _vm.parsed.sections.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final p = OneWalletPalette.of(context);
        final section = _vm.parsed.sections[index];
        return OneUiSurfaceCard(
          borderRadius: 20,
          color: p.bgSurface,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${CurrencyFormatter.formatFullDate(section.date)} · ${section.itemCount} items',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: p.textSecondary,
                    ),
                  ),
                  Text(
                    CurrencyFormatter.formatRupiah(section.totalAmount),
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
              const SizedBox(height: 10),
              ...section.shopGroups.map((group) {
                final expanded = _vm.isGroupExpanded(group.groupId);
                final hasRealShopLogo =
                    BrandLogoHelper.assetPathForName(group.shopName) != null;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: p.bgSurfaceElevated,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      InkWell(
                        onTap: () => _vm.toggleGroupExpanded(group.groupId),
                        borderRadius: BorderRadius.circular(10),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              padding: hasRealShopLogo
                                  ? const EdgeInsets.all(5)
                                  : EdgeInsets.zero,
                              decoration: BoxDecoration(
                                color: hasRealShopLogo
                                    ? Colors.white.withValues(alpha: 0.94)
                                    : OneWalletColors.bgSurfaceSolid,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: BrandLogoWidget(
                                  name: group.shopName,
                                  height: 18,
                                  maxWidth: 26,
                                  fallbackIcon: SolarIconsOutline.shop,
                                  fallbackColor: OneWalletColors.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    group.shopName,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    group.categoryName,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: OneWalletColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              CurrencyFormatter.formatRupiah(group.totalAmount),
                              style: OneWalletTheme.tabularStyle(
                                const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            WalletDotGlyph(wallet: group.wallet, size: 8),
                            const SizedBox(width: 4),
                            Icon(
                              expanded
                                  ? SolarIconsOutline.altArrowUp
                                  : SolarIconsOutline.altArrowDown,
                              size: 16,
                              color: OneWalletColors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                      if (expanded) ...[
                        const SizedBox(height: 6),
                        const Divider(height: 1),
                        const SizedBox(height: 4),
                        ...group.items.map(
                          (item) => _DraftItemRow(
                            item: item,
                            colorHex: widget.walletViewModel
                                .colorForCategoryName(item.categoryName),
                            iconKey: widget.walletViewModel
                                .iconKeyForCategoryName(item.categoryName),
                            onTap: () => _pickCategoryForLine(
                              item.lineIndex,
                              itemTitle: item.title,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }),
              ...section.standaloneItems.map(
                (item) => _DraftItemRow(
                  item: item,
                  colorHex: widget.walletViewModel
                      .colorForCategoryName(item.categoryName),
                  iconKey: widget.walletViewModel
                      .iconKeyForCategoryName(item.categoryName),
                  onTap: () => _pickCategoryForLine(
                    item.lineIndex,
                    itemTitle: item.title,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInlineVoiceBar(OneWalletPalette p) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_vm.liveVoiceTranscript.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _vm.liveVoiceTranscript,
                  style: TextStyle(fontSize: 12.5, color: p.textPrimary),
                ),
              ),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: p.bgEditor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 28,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: _vm.waveformLevels.map((lvl) {
                        final h = 4 + (lvl * 22);
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 90),
                          width: 2.5,
                          height: _vm.isListeningVoice ? h : 4,
                          decoration: BoxDecoration(
                            color: _vm.isListeningVoice
                                ? p.textPrimary
                                : p.textMuted,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Material(
                  color: _vm.isListeningVoice
                      ? OneWalletColors.statusError
                      : p.bgSurfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    onTap: () {
                      if (_vm.isListeningVoice) {
                        _vm.stopVoiceCapture(
                          onEditorTextUpdated: _syncControllerText,
                        );
                      } else {
                        _vm.startVoiceCapture(
                          onEditorTextUpdated: _syncControllerText,
                        );
                      }
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: 38,
                      height: 38,
                      child: Icon(
                        _vm.isListeningVoice
                            ? SolarIconsBold.stop
                            : SolarIconsBold.microphone2,
                        size: 18,
                        color: _vm.isListeningVoice
                            ? Colors.white
                            : p.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInlineScanBar(OneWalletPalette p, Color accent) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _vm.isScanningReceipt
                  ? null
                  : () => _vm.scanReceipt(
                        source: ImageSource.gallery,
                        onEditorTextUpdated: _syncControllerText,
                      ),
              style: OutlinedButton.styleFrom(
                foregroundColor: p.textPrimary,
                side: BorderSide(color: p.hairlineSubtle),
                backgroundColor: p.bgEditor,
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(SolarIconsOutline.gallery, size: 17),
              label: const Text(
                'Galeri',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton.icon(
              onPressed: _vm.isScanningReceipt
                  ? null
                  : () => _vm.scanReceipt(
                        source: ImageSource.camera,
                        onEditorTextUpdated: _syncControllerText,
                      ),
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: _vm.isScanningReceipt
                  ? const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(SolarIconsOutline.camera, size: 17),
              label: const Text(
                'Scan Kamera',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildContextPills(ParsedLineStatus? activeLine) {
    if (activeLine != null &&
        activeLine.state == ParsedLineState.warningCheckAmount &&
        activeLine.ambiguousOptions.isNotEmpty) {
      return activeLine.ambiguousOptions
          .map(
            (opt) => Padding(
              padding: const EdgeInsets.only(right: 6),
              child: _DarkPillChip(
                label: CurrencyFormatter.formatRupiah(opt),
                onTap: () => _vm.resolveAmbiguousAmountForLine(
                  activeLine.lineIndex,
                  opt,
                ),
              ),
            ),
          )
          .toList();
    }

    if (activeLine != null &&
        activeLine.state == ParsedLineState.warningNoCategory) {
      final quickCats = _vm.bookCategories.take(2).toList();
      return [
        ...quickCats.map(
          (cat) => Padding(
            padding: const EdgeInsets.only(right: 6),
            child: _DarkPillChip(
              label: cat.name,
              onTap: () => _vm.assignCategoryForLine(
                activeLine.lineIndex,
                cat,
                itemTitle: activeLine.itemTitle,
              ),
            ),
          ),
        ),
        _DarkPillChip(
          label: 'Lainnya...',
          onTap: () => _pickCategoryForLine(
            activeLine.lineIndex,
            itemTitle: activeLine.itemTitle,
          ),
        ),
      ];
    }

    if (activeLine != null && activeLine.state == ParsedLineState.errorNoPrice) {
      return const [
        Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              'Tambahkan nominal harga',
              style: TextStyle(
                fontSize: 12,
                color: OneWalletColors.statusError,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ];
    }

    return [
      _DarkPillChip(
        label: 'Kategori',
        onTap: () => _pickCategoryForLine(
          _currentCursorLine(),
          itemTitle: activeLine?.itemTitle,
        ),
      ),
      const SizedBox(width: 6),
      _DarkPillChip(
        label: 'Hari ini',
        onTap: () {
          final updated = _vm.appendDateHeader(DateTime.now());
          _syncControllerText(updated);
        },
      ),
      const SizedBox(width: 6),
      _DarkPillChip(
        label: 'Kemarin',
        onTap: () {
          final updated = _vm.appendDateHeader(
            DateTime.now().subtract(const Duration(days: 1)),
          );
          _syncControllerText(updated);
        },
      ),
      const SizedBox(width: 6),
      _DarkPillChip(
        label: 'Tanggal',
        onTap: _pickDateAndAppend,
      ),
    ];
  }
}

class _DraftItemRow extends StatelessWidget {
  const _DraftItemRow({
    required this.item,
    required this.colorHex,
    required this.iconKey,
    required this.onTap,
  });

  final ParsedDraftItem item;
  final int colorHex;
  final String iconKey;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    final isIncome = item.type == TransactionType.income;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        child: Row(
          children: [
            CategoryIconBadge(
              iconKey: isIncome ? 'income' : iconKey,
              colorHex: colorHex,
              size: 34,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  Row(
                    children: [
                      if (item.cardName != null) ...[
                        Text(
                          '${item.cardName} · ',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                      Flexible(
                        child: Text(
                          item.categoryName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: item.categoryName == 'Missing category'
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
            Text(
              '${isIncome ? '+' : ''}${CurrencyFormatter.formatRupiah(item.amount)}',
              style: OneWalletTheme.tabularStyle(
                TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: isIncome ? p.walletCash : p.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 6),
            WalletDotGlyph(wallet: item.wallet, size: 8),
          ],
        ),
      ),
    );
  }
}

class _TopModeIconChip extends StatelessWidget {
  const _TopModeIconChip({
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
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? p.bgSurfaceElevated : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Icon(
            icon,
            size: 16,
            color: selected ? p.textPrimary : p.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _ComposerStatusPill extends StatelessWidget {
  const _ComposerStatusPill({
    required this.itemCount,
    required this.warnings,
    required this.errors,
    required this.accent,
  });

  final int itemCount;
  final int warnings;
  final int errors;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    if (errors > 0) {
      return _pill(
        color: OneWalletColors.statusError,
        icon: SolarIconsBold.closeCircle,
        label: '$errors perlu harga',
      );
    }
    if (warnings > 0) {
      return _pill(
        color: OneWalletColors.statusWarn,
        icon: SolarIconsBold.dangerTriangle,
        label: '$warnings perlu cek',
      );
    }
    if (itemCount > 0) {
      return _pill(
        color: p.walletCash,
        icon: SolarIconsBold.checkCircle,
        label: '$itemCount siap simpan',
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(SolarIconsOutline.penNewSquare, size: 14, color: accent),
        const SizedBox(width: 5),
        Text(
          'Catatan Cepat',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: p.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _pill({
    required Color color,
    required IconData icon,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _WalletMiniPill extends StatelessWidget {
  const _WalletMiniPill({
    required this.wallet,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final WalletSource wallet;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    final isCash = wallet == WalletSource.cash;
    final tint = isCash ? p.walletCash : p.walletDigital;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? p.bgSurfaceElevated : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: selected
              ? Border.all(color: tint.withValues(alpha: 0.45), width: 0.8)
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isCash ? SolarIconsBold.banknote2 : SolarIconsBold.smartphone2,
              size: 13,
              color: selected ? tint : p.textMuted,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? p.textPrimary : p.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DarkPillChip extends StatelessWidget {
  const _DarkPillChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    return Material(
      color: p.bgEditor,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: p.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _TypeToggleChip extends StatelessWidget {
  const _TypeToggleChip({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.activeTextColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final Color activeTextColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected ? activeTextColor : OneWalletColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _OrwalCircleButton extends StatelessWidget {
  const _OrwalCircleButton({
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
        color: p.iconCircleBg,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, size: 19, color: p.textPrimary),
          ),
        ),
      ),
    );
  }
}
