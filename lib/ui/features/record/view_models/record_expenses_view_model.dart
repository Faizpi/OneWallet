import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../data/services/receipt_ocr_service.dart';
import '../../../../data/services/voice_input_service.dart';
import '../../../../domain/models/wallet_models.dart';
import '../../../../domain/use_cases/expense_note_parser.dart';
import '../../shell/view_models/wallet_view_model.dart';

enum CaptureInputMode {
  type,
  voice,
  scan,
}

class RecordExpensesViewModel extends ChangeNotifier {
  RecordExpensesViewModel({
    required WalletViewModel walletViewModel,
    ExpenseNoteParser? parser,
    VoiceInputService? voiceService,
    ReceiptOcrService? ocrService,
    CaptureInputMode initialMode = CaptureInputMode.type,
    String initialText = '',
  })  : _walletViewModel = walletViewModel,
        _parser = parser ?? const ExpenseNoteParser(),
        _voiceService = voiceService ?? VoiceInputService(),
        _ocrService = ocrService ?? ReceiptOcrService(),
        _mode = initialMode,
        _rawText = initialText,
        _selectedBookId = walletViewModel.activeBook?.id ?? 1,
        _defaultWallet = walletViewModel.defaultWallet,
        _bookCategories = walletViewModel.categories,
        _bookShops = walletViewModel.shops {
    _reparse();
  }

  final WalletViewModel _walletViewModel;
  final ExpenseNoteParser _parser;
  final VoiceInputService _voiceService;
  final ReceiptOcrService _ocrService;

  CaptureInputMode _mode;
  CaptureInputMode get mode => _mode;

  int _selectedBookId;
  int get selectedBookId => _selectedBookId;

  WalletSource _defaultWallet;
  WalletSource get defaultWallet => _defaultWallet;

  TransactionType _defaultType = TransactionType.expense;
  TransactionType get defaultType => _defaultType;

  void setDefaultType(TransactionType type) {
    if (_defaultType == type) return;
    _defaultType = type;
    _reparse();
    notifyListeners();
  }

  List<CategoryItem> _bookCategories;
  List<CategoryItem> get bookCategories => _bookCategories;

  List<ShopAlias> _bookShops;
  List<ShopAlias> get bookShops => _bookShops;

  String _rawText;
  String get rawText => _rawText;

  final Map<int, String> _lineCategoryOverrides = {};
  final Map<int, int> _lineAmountOverrides = {};

  ParsedNoteResult _parsed = const ParsedNoteResult(
    sections: [],
    allItems: [],
    lineStatuses: [],
    warningCount: 0,
    errorCount: 0,
  );
  ParsedNoteResult get parsed => _parsed;

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  bool _isListeningVoice = false;
  bool get isListeningVoice => _isListeningVoice;

  String _liveVoiceTranscript = '';
  String get liveVoiceTranscript => _liveVoiceTranscript;

  final List<double> _waveformLevels = List.filled(28, 0.14, growable: true);
  List<double> get waveformLevels => List.unmodifiable(_waveformLevels);

  bool _isScanningReceipt = false;
  bool get isScanningReceipt => _isScanningReceipt;

  String? _statusBanner;
  String? get statusBanner => _statusBanner;

  ({String itemTitle, String categoryName, String iconKey, int colorHex})?
      _learnedToast;
  ({String itemTitle, String categoryName, String iconKey, int colorHex})?
      get learnedToast => _learnedToast;

  final Set<String> _collapsedGroupIds = {};
  bool isGroupExpanded(String groupId) => !_collapsedGroupIds.contains(groupId);

  void toggleGroupExpanded(String groupId) {
    if (_collapsedGroupIds.contains(groupId)) {
      _collapsedGroupIds.remove(groupId);
    } else {
      _collapsedGroupIds.add(groupId);
    }
    notifyListeners();
  }

  void dismissLearnedToast() {
    _learnedToast = null;
    notifyListeners();
  }

  void setMode(CaptureInputMode newMode) {
    if (_mode == newMode) return;
    if (_isListeningVoice && newMode != CaptureInputMode.voice) {
      stopVoiceCapture();
    }
    _mode = newMode;
    _statusBanner = null;
    notifyListeners();
  }

  Future<void> selectBook(int bookId) async {
    _selectedBookId = bookId;
    _bookCategories = await _walletViewModel.getCategoriesForBook(bookId);
    _bookShops = await _walletViewModel.getShopsForBook(bookId);
    _reparse();
    notifyListeners();
  }

  void toggleDefaultWallet() {
    _defaultWallet = _defaultWallet == WalletSource.cash
        ? WalletSource.digital
        : WalletSource.cash;
    _walletViewModel.setDefaultWallet(_defaultWallet);
    _reparse();
    notifyListeners();
  }

  void updateText(String newText) {
    _rawText = newText;
    _reparse();
    notifyListeners();
  }

  Future<void> assignCategoryForLine(
    int lineIndex,
    CategoryItem category, {
    String? itemTitle,
  }) async {
    _lineCategoryOverrides[lineIndex] = category.name;
    if (itemTitle != null && itemTitle.trim().isNotEmpty) {
      await _walletViewModel.learnCategoryForItem(
        bookId: _selectedBookId,
        categoryName: category.name,
        itemTitle: itemTitle,
      );
      _bookCategories =
          await _walletViewModel.getCategoriesForBook(_selectedBookId);
      _learnedToast = (
        itemTitle: itemTitle,
        categoryName: category.name,
        iconKey: category.iconKey,
        colorHex: category.colorHex,
      );
    }
    _reparse();
    notifyListeners();
  }

  void resolveAmbiguousAmountForLine(int lineIndex, int resolvedAmount) {
    _lineAmountOverrides[lineIndex] = resolvedAmount;
    _reparse();
    notifyListeners();
  }

  void reparseNow() {
    _reparse();
    notifyListeners();
  }

  String appendDateHeader(DateTime date) {
    final dd = date.day.toString().padLeft(2, '0');
    final mm = date.month.toString().padLeft(2, '0');
    final yy = (date.year % 100).toString().padLeft(2, '0');
    final now = DateTime.now();
    final token = (date.year == now.year && date.month == now.month)
        ? '${date.day}'
        : '$dd$mm$yy';
    final prefix = _rawText.trim().isEmpty ? '' : '${_rawText.trimRight()}\n\n';
    _rawText = '$prefix$token\n';
    _reparse();
    notifyListeners();
    return _rawText;
  }

  Future<void> startVoiceCapture({
    required void Function(String newText) onEditorTextUpdated,
  }) async {
    _statusBanner = null;
    _liveVoiceTranscript = '';
    _isListeningVoice = true;
    notifyListeners();

    await _voiceService.startListening(
      onSoundLevel: (level) {
        final normalized = ((level + 2.0) / 12.0).clamp(0.12, 1.0);
        _waveformLevels.removeAt(0);
        _waveformLevels.add(normalized);
        notifyListeners();
      },
      onResult: (transcript, isFinal) {
        _liveVoiceTranscript = transcript;
        if (isFinal && transcript.trim().isNotEmpty) {
          final converted = _parser.voiceTranscriptToDsl(transcript);
          final next = _rawText.trim().isEmpty
              ? converted
              : '${_rawText.trimRight()}\n$converted';
          _rawText = next;
          _reparse();
          onEditorTextUpdated(_rawText);
          _isListeningVoice = false;
        }
        notifyListeners();
      },
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          if (_isListeningVoice && _liveVoiceTranscript.trim().isNotEmpty) {
            final converted =
                _parser.voiceTranscriptToDsl(_liveVoiceTranscript);
            if (converted.isNotEmpty && !_rawText.contains(converted)) {
              final next = _rawText.trim().isEmpty
                  ? converted
                  : '${_rawText.trimRight()}\n$converted';
              _rawText = next;
              _reparse();
              onEditorTextUpdated(_rawText);
            }
          }
          _isListeningVoice = false;
          notifyListeners();
        }
      },
      onError: (err) {
        _isListeningVoice = false;
        _statusBanner = 'Suara belum terbaca: $err';
        notifyListeners();
      },
    );
  }

  Future<void> stopVoiceCapture({
    void Function(String newText)? onEditorTextUpdated,
  }) async {
    await _voiceService.stopListening();
    if (_liveVoiceTranscript.trim().isNotEmpty) {
      final converted = _parser.voiceTranscriptToDsl(_liveVoiceTranscript);
      if (converted.isNotEmpty && !_rawText.contains(converted)) {
        final next = _rawText.trim().isEmpty
            ? converted
            : '${_rawText.trimRight()}\n$converted';
        _rawText = next;
        _reparse();
        onEditorTextUpdated?.call(_rawText);
      }
    }
    _isListeningVoice = false;
    notifyListeners();
  }

  Future<void> scanReceipt({
    required ImageSource source,
    required void Function(String newText) onEditorTextUpdated,
  }) async {
    _isScanningReceipt = true;
    _statusBanner = null;
    notifyListeners();

    try {
      final rawOcr = await _ocrService.scanReceipt(source: source);
      if (rawOcr == null) {
        _isScanningReceipt = false;
        notifyListeners();
        return;
      }
      if (rawOcr.trim().isEmpty) {
        _statusBanner =
            'Teks struk tidak terdeteksi. Coba foto di tempat lebih terang.';
      } else {
        final dsl = _parser.receiptOcrToDsl(rawOcr);
        final next = _rawText.trim().isEmpty
            ? dsl
            : '${_rawText.trimRight()}\n\n$dsl';
        _rawText = next;
        _reparse();
        onEditorTextUpdated(_rawText);
        _statusBanner =
            'Struk diekstrak ke teks. Edit tiap baris sebelum disimpan.';
      }
    } catch (e) {
      _statusBanner = '$e';
    } finally {
      _isScanningReceipt = false;
      notifyListeners();
    }
  }

  Future<bool> saveAll() async {
    if (_parsed.allItems.isEmpty || _parsed.hasBlockingErrors) return false;
    _isSaving = true;
    notifyListeners();
    try {
      await _walletViewModel.saveDraftExpenses(
        bookId: _selectedBookId,
        items: _parsed.allItems,
      );
      return true;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void _reparse() {
    _parsed = _parser.parse(
      text: _rawText,
      defaultWallet: _defaultWallet,
      categories: _bookCategories,
      shops: _bookShops,
      defaultType: _defaultType,
      lineCategoryOverrides: _lineCategoryOverrides,
      lineAmountOverrides: _lineAmountOverrides,
    );
  }

  @override
  void dispose() {
    _voiceService.dispose();
    super.dispose();
  }
}
