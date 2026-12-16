import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../data/repositories/wallet_repository.dart';
import '../../../../data/services/excel_export_service.dart';
import '../../../../data/services/floating_bubble_service.dart';
import '../../../../data/services/notification_capture_service.dart';
import '../../../../data/services/security_service.dart';
import '../../../../domain/models/wallet_models.dart';
import '../../../../domain/use_cases/notification_transaction_parser.dart';
import '../../../core/theme/one_wallet_theme.dart';
import '../../../core/utils/currency_formatter.dart';

class CategoryShareSummary {
  const CategoryShareSummary({
    required this.groupName,
    required this.amount,
    required this.percentage,
    required this.colorHex,
    required this.isMissingCategory,
    required this.transactionCount,
  });

  final String groupName;
  final int amount;
  final double percentage;
  final int colorHex;
  final bool isMissingCategory;
  final int transactionCount;
}

class ShopVisitStat {
  const ShopVisitStat({
    required this.shopName,
    required this.visits,
    this.lastVisit,
  });

  final String shopName;
  final int visits;
  final DateTime? lastVisit;
}

class WalletViewModel extends ChangeNotifier {
  WalletViewModel({
    required this._repository,
    required this._securityService,
    FloatingBubbleService? bubbleService,
    NotificationCaptureService? notificationCaptureService,
    ExcelExportService? excelExportService,
  })  : _bubbleService = bubbleService ?? FloatingBubbleService.instance,
        _notifService =
            notificationCaptureService ?? NotificationCaptureService.instance,
        _excelService = excelExportService ?? ExcelExportService.instance;

  static const _activeBookPrefKey = 'one_wallet_active_book_id';
  static const _defaultWalletPrefKey = 'one_wallet_default_wallet';
  static const _hideBalancesPrefKey = 'one_wallet_hide_balances';
  static const _lightModePrefKey = 'one_wallet_light_mode';

  final WalletRepository _repository;
  final SecurityService _securityService;
  final FloatingBubbleService _bubbleService;
  final NotificationCaptureService _notifService;
  final ExcelExportService _excelService;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<WalletBook> _books = const [];
  List<WalletBook> get books => _books;

  WalletBook? _activeBook;
  WalletBook? get activeBook => _activeBook;

  BookMoodTint get activeMood => BookMoodTint.fromCode(_activeBook?.moodCode);

  List<ExpenseTransaction> _transactions = const [];
  List<ExpenseTransaction> get transactions => _transactions;

  List<CategoryItem> _categories = const [];
  List<CategoryItem> get categories => _categories;

  List<ShopAlias> _shops = const [];
  List<ShopAlias> get shops => _shops;

  List<RoutineItem> _routines = const [];
  List<RoutineItem> get routines => _routines;

  List<WalletCard> _cards = const [];
  List<WalletCard> get cards => _cards;

  List<SubscriptionItem> _subscriptions = const [];
  List<SubscriptionItem> get subscriptions => _subscriptions;

  Map<int, BookSummaryCounts> _bookCounts = const {};
  Map<int, BookSummaryCounts> get bookCounts => _bookCounts;

  WalletSource _defaultWallet = WalletSource.digital;
  WalletSource get defaultWallet => _defaultWallet;

  bool _hideBalances = false;
  bool get hideBalances => _hideBalances;

  bool _isLightMode = false;
  bool get isLightMode => _isLightMode;

  bool _pinEnabled = false;
  bool get pinEnabled => _pinEnabled;

  bool _floatingBubbleEnabled = false;
  bool get floatingBubbleEnabled => _floatingBubbleEnabled;

  bool _hasOverlayPermission = false;
  bool get hasOverlayPermission => _hasOverlayPermission;

  bool _autoCaptureEnabled = false;
  bool get autoCaptureEnabled => _autoCaptureEnabled;

  bool _hasNotificationPermission = false;
  bool get hasNotificationPermission => _hasNotificationPermission;

  bool get isAndroidNotificationSupported => _notifService.isAndroidSupported;

  final List<AutoCaptureLogEntry> _autoCaptureLogs = [];
  List<AutoCaptureLogEntry> get autoCaptureLogs =>
      List.unmodifiable(_autoCaptureLogs);

  bool _isExportingExcel = false;
  bool get isExportingExcel => _isExportingExcel;

  int _balanceDisplayMode = 0;
  int get balanceDisplayMode => _balanceDisplayMode;

  Future<void> initialize() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      _defaultWallet = WalletSource.fromCode(
        prefs.getString(_defaultWalletPrefKey),
      );
      _hideBalances = prefs.getBool(_hideBalancesPrefKey) ?? false;
      _isLightMode = prefs.getBool(_lightModePrefKey) ?? false;
      _pinEnabled = await _securityService.isPinEnabled();

      _hasOverlayPermission = await _bubbleService.hasOverlayPermission();
      final savedBubble = await _bubbleService.isSavedEnabled();
      final runningBubble = await _bubbleService.isRunning();
      if (savedBubble && _hasOverlayPermission && !runningBubble) {
        _floatingBubbleEnabled = await _bubbleService.setEnabled(true);
      } else {
        _floatingBubbleEnabled =
            runningBubble || (savedBubble && _hasOverlayPermission);
      }

      _books = await _repository.getBooks();
      final savedBookId = prefs.getInt(_activeBookPrefKey);
      if (_books.isNotEmpty) {
        _activeBook = _books.firstWhere(
          (b) => b.id == savedBookId,
          orElse: () => _books.first,
        );
        await _loadActiveBookData();
      }

      _notifService.attachListener((incoming) {
        processIncomingNotification(incoming);
      });
      await _syncAutoCaptureState(notify: false);
    } catch (e) {
      _errorMessage = 'Gagal memuat data dompet lokal: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadActiveBookData() async {
    final book = _activeBook;
    if (book == null) return;
    _transactions = await _repository.getTransactionsForBook(book.id);
    _categories = await _repository.getCategories(book.id);
    _shops = await _repository.getShops(book.id);
    _routines = await _repository.getRoutines(book.id);
    _cards = await _repository.getCards(book.id);
    _subscriptions = await _repository.getSubscriptions(book.id);
    _bookCounts = await _repository.getBookCounts();
  }

  Future<void> selectBook(int bookId) async {
    final found = _books.where((b) => b.id == bookId).firstOrNull;
    if (found == null) return;
    _activeBook = found;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_activeBookPrefKey, bookId);
    await _loadActiveBookData();
    notifyListeners();
  }

  Future<void> toggleHideBalances() async {
    _hideBalances = !_hideBalances;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_hideBalancesPrefKey, _hideBalances);
    notifyListeners();
  }

  Future<void> setLightMode(bool value) async {
    if (_isLightMode == value) return;
    _isLightMode = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_lightModePrefKey, _isLightMode);
    notifyListeners();
  }

  Future<void> setDefaultWallet(WalletSource source) async {
    _defaultWallet = source;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_defaultWalletPrefKey, source.code);
    notifyListeners();
  }

  void toggleBalanceDisplayMode() {
    _balanceDisplayMode = _balanceDisplayMode == 0 ? 1 : 0;
    notifyListeners();
  }

  List<ExpenseTransaction> transactionsForMonth(DateTime month) {
    return _transactions
        .where((t) => t.date.year == month.year && t.date.month == month.month)
        .toList();
  }

  int get totalCardsBalance =>
      _cards.fold<int>(0, (sum, card) => sum + card.balance);

  int get totalMonthlySubscriptions =>
      _subscriptions.fold<int>(0, (sum, sub) => sum + sub.amount);

  int get cashIncomeThisMonth {
    final now = DateTime.now();
    return transactionsForMonth(now)
        .where((t) => t.isIncome && t.wallet == WalletSource.cash)
        .fold(0, (s, t) => s + t.amount);
  }

  int get digitalIncomeThisMonth {
    final now = DateTime.now();
    return transactionsForMonth(now)
        .where((t) => t.isIncome && t.wallet == WalletSource.digital)
        .fold(0, (s, t) => s + t.amount);
  }

  int get totalIncomeThisMonth => cashIncomeThisMonth + digitalIncomeThisMonth;

  int get cashSpentThisMonth {
    final now = DateTime.now();
    return transactionsForMonth(now)
        .where((t) => !t.isIncome && t.wallet == WalletSource.cash)
        .fold(0, (s, t) => s + t.amount);
  }

  int get digitalSpentThisMonth {
    final now = DateTime.now();
    return transactionsForMonth(now)
        .where((t) => !t.isIncome && t.wallet == WalletSource.digital)
        .fold(0, (s, t) => s + t.amount);
  }

  int get totalSpentThisMonth => cashSpentThisMonth + digitalSpentThisMonth;

  /// Unified wallet pools: book budget + recorded income this month.
  int get cashPool => (_activeBook?.cashBudget ?? 0) + cashIncomeThisMonth;

  int get digitalPool =>
      (_activeBook?.digitalBudget ?? 0) + digitalIncomeThisMonth;

  int get totalPool => cashPool + digitalPool;

  int get cashRemaining => cashPool - cashSpentThisMonth;

  int get digitalRemaining => digitalPool - digitalSpentThisMonth;

  int get totalRemaining => cashRemaining + digitalRemaining;

  String get heroInsightLine {
    final book = _activeBook;
    if (book == null) return '';
    if (_hideBalances) return 'Saldo disembunyikan';
    final expenses = transactionsForMonth(DateTime.now())
        .where((t) => !t.isIncome)
        .toList();
    if (expenses.isEmpty) {
      return 'Rp0 spent of ${CurrencyFormatter.formatRupiah(book.totalBudget)}';
    }
    if (_balanceDisplayMode == 0) {
      return '${CurrencyFormatter.formatRupiah(totalSpentThisMonth)} spent of ${CurrencyFormatter.formatRupiah(book.totalBudget)}';
    }
    final breakdown = categoryBreakdownForMonth(DateTime.now());
    if (breakdown.isNotEmpty) {
      final top = breakdown.first;
      return '${top.groupName} ${CurrencyFormatter.formatRupiah(top.amount)} (${top.percentage.round()}%)';
    }
    return '${expenses.length} transactions this month';
  }

  List<CategoryShareSummary> categoryBreakdownForMonth(DateTime month) {
    final list = transactionsForMonth(month).where((t) => !t.isIncome).toList();
    if (list.isEmpty) return const [];

    final total = list.fold<int>(0, (s, t) => s + t.amount);
    if (total <= 0) return const [];

    final Map<String, ({int amount, int count})> grouped = {};
    for (final tx in list) {
      final key = tx.isUncategorized ? 'Missing category' : tx.categoryGroup;
      final prev = grouped[key] ?? (amount: 0, count: 0);
      grouped[key] = (amount: prev.amount + tx.amount, count: prev.count + 1);
    }

    final List<CategoryShareSummary> result = [];
    for (final entry in grouped.entries) {
      final isMissing = entry.key == 'Missing category';
      final colorHex = _colorForGroup(entry.key, isMissing);
      result.add(
        CategoryShareSummary(
          groupName: entry.key,
          amount: entry.value.amount,
          percentage: (entry.value.amount / total) * 100.0,
          colorHex: colorHex,
          isMissingCategory: isMissing,
          transactionCount: entry.value.count,
        ),
      );
    }

    result.sort((a, b) {
      if (a.isMissingCategory && !b.isMissingCategory) return 1;
      if (!a.isMissingCategory && b.isMissingCategory) return -1;
      return b.amount.compareTo(a.amount);
    });
    return result;
  }

  List<ShopVisitStat> get shopVisitStats {
    final Map<String, ({int count, DateTime? last})> stats = {};
    for (final s in _shops) {
      stats[s.displayName] = (count: 0, last: null);
    }
    final seenGroups = <String>{};
    for (final tx in _transactions) {
      final shop = tx.shopName;
      if (shop == null || shop.isEmpty) continue;
      final groupKey = tx.receiptGroupId ?? 'tx_${tx.id}';
      if (seenGroups.contains(groupKey)) continue;
      seenGroups.add(groupKey);
      final prev = stats[shop] ?? (count: 0, last: null);
      final nextLast = (prev.last == null || tx.date.isAfter(prev.last!))
          ? tx.date
          : prev.last;
      stats[shop] = (count: prev.count + 1, last: nextLast);
    }
    final list = stats.entries
        .map(
          (e) => ShopVisitStat(
            shopName: e.key,
            visits: e.value.count,
            lastVisit: e.value.last,
          ),
        )
        .toList()
      ..sort((a, b) => b.visits.compareTo(a.visits));
    return list;
  }

  int entriesCountForGroup(String groupName) {
    return _transactions
        .where((t) => !t.isIncome && t.categoryGroup == groupName)
        .length;
  }

  int colorForCategoryName(String categoryName) {
    if (categoryName == 'Pemasukan') return 0xFF34C759;
    if (categoryName == 'Missing category') return 0xFFEAB308;
    for (final c in _categories) {
      if (c.name.toLowerCase() == categoryName.toLowerCase()) {
        return c.colorHex;
      }
    }
    return 0xFF5AA9FF;
  }

  String iconKeyForCategoryName(String categoryName) {
    if (categoryName == 'Pemasukan') return 'shopping_bag';
    for (final c in _categories) {
      if (c.name.toLowerCase() == categoryName.toLowerCase()) {
        return c.iconKey;
      }
    }
    return 'label';
  }

  int _colorForGroup(String groupName, bool isMissing) {
    if (isMissing) return 0xFFEAB308;
    for (final c in _categories) {
      if (c.groupName.toLowerCase() == groupName.toLowerCase()) {
        return c.colorHex;
      }
    }
    return 0xFF8C96A8;
  }

  // --- MUTATIONS ---
  Future<void> saveDraftExpenses({
    required int bookId,
    required List<ParsedDraftItem> items,
  }) async {
    await _repository.insertDraftItems(bookId: bookId, items: items);
    if (_activeBook?.id != bookId) {
      await selectBook(bookId);
    } else {
      await _loadActiveBookData();
      notifyListeners();
    }
  }

  Future<void> learnCategoryForItem({
    required int bookId,
    required String categoryName,
    required String itemTitle,
  }) async {
    await _repository.learnCategoryKeyword(
      bookId: bookId,
      categoryName: categoryName,
      itemKeyword: itemTitle,
    );
    if (_activeBook?.id == bookId) {
      _categories = await _repository.getCategories(bookId);
      notifyListeners();
    }
  }

  Future<void> updateTransactionCategory({
    required int transactionId,
    required CategoryItem category,
  }) async {
    await _repository.updateTransactionCategory(
      transactionId: transactionId,
      categoryName: category.name,
      categoryGroup: category.groupName,
    );
    await _loadActiveBookData();
    notifyListeners();
  }

  Future<void> deleteTransaction(int transactionId) async {
    await _repository.deleteTransaction(transactionId);
    await _loadActiveBookData();
    notifyListeners();
  }

  Future<void> createBook({
    required String name,
    required BookKind kind,
    required int cashBudget,
    required int digitalBudget,
    String moodCode = 'midnight_blue',
  }) async {
    final created = await _repository.createBook(
      name: name,
      kind: kind,
      cashBudget: cashBudget,
      digitalBudget: digitalBudget,
      moodCode: moodCode,
    );
    _books = await _repository.getBooks();
    await selectBook(created.id);
  }

  Future<void> updateActiveBookSettings({
    int? cashBudget,
    int? digitalBudget,
    int? budgetStartDay,
    String? moodCode,
    String? name,
    BookKind? kind,
  }) async {
    final book = _activeBook;
    if (book == null) return;
    await updateBook(
      bookId: book.id,
      cashBudget: cashBudget,
      digitalBudget: digitalBudget,
      budgetStartDay: budgetStartDay,
      moodCode: moodCode,
      name: name,
      kind: kind,
    );
  }

  Future<void> updateBook({
    required int bookId,
    int? cashBudget,
    int? digitalBudget,
    int? budgetStartDay,
    String? moodCode,
    String? name,
    BookKind? kind,
  }) async {
    await _repository.updateBookSettings(
      bookId: bookId,
      cashBudget: cashBudget,
      digitalBudget: digitalBudget,
      budgetStartDay: budgetStartDay,
      moodCode: moodCode,
      name: name,
      kind: kind,
    );
    _books = await _repository.getBooks();
    if (_activeBook != null) {
      _activeBook = _books.firstWhere(
        (b) => b.id == _activeBook!.id,
        orElse: () => _books.first,
      );
    }
    _bookCounts = await _repository.getBookCounts();
    notifyListeners();
  }

  Future<void> deleteBook(int bookId) async {
    if (_books.length <= 1) return;
    await _repository.deleteBook(bookId);
    _books = await _repository.getBooks();
    if (_activeBook?.id == bookId && _books.isNotEmpty) {
      await selectBook(_books.first.id);
    } else {
      _bookCounts = await _repository.getBookCounts();
      notifyListeners();
    }
  }

  // Cards & Subscriptions CRUD
  Future<void> addCard({
    required String name,
    required CardBrandPreset brandPreset,
    required WalletSource wallet,
    required int balance,
    required int colorHex,
    String? accountHint,
  }) async {
    final book = _activeBook;
    if (book == null) return;
    await _repository.addCard(
      bookId: book.id,
      name: name,
      brandPreset: brandPreset,
      wallet: wallet,
      balance: balance,
      colorHex: colorHex,
      accountHint: accountHint,
    );
    await _loadActiveBookData();
    notifyListeners();
  }

  Future<void> updateCardBalance({
    required int cardId,
    required int newBalance,
    String? name,
  }) async {
    await _repository.updateCardBalance(
      cardId: cardId,
      newBalance: newBalance,
      name: name,
    );
    await _loadActiveBookData();
    notifyListeners();
  }

  Future<void> transferBetweenCards({
    required WalletCard from,
    required WalletCard to,
    required int amount,
  }) async {
    if (amount <= 0 || from.id == to.id) return;
    await _repository.updateCardBalance(
      cardId: from.id,
      newBalance: from.balance - amount,
    );
    await _repository.updateCardBalance(
      cardId: to.id,
      newBalance: to.balance + amount,
    );
    await _loadActiveBookData();
    notifyListeners();
  }

  Future<void> deleteCard(int cardId) async {
    await _repository.deleteCard(cardId);
    await _loadActiveBookData();
    notifyListeners();
  }

  Future<void> addSubscription({
    required String name,
    required int amount,
    required int billingDay,
    required String billingMonthLabel,
    required int colorHex,
    required WalletSource wallet,
    String? cardName,
  }) async {
    final book = _activeBook;
    if (book == null) return;
    await _repository.addSubscription(
      bookId: book.id,
      name: name,
      amount: amount,
      billingDay: billingDay,
      billingMonthLabel: billingMonthLabel,
      colorHex: colorHex,
      wallet: wallet,
      cardName: cardName,
    );
    await _loadActiveBookData();
    notifyListeners();
  }

  Future<void> deleteSubscription(int subId) async {
    await _repository.deleteSubscription(subId);
    await _loadActiveBookData();
    notifyListeners();
  }

  Future<void> addCategory({
    required String name,
    required String groupName,
    required String iconKey,
    required int colorHex,
    required List<String> keywords,
  }) async {
    final book = _activeBook;
    if (book == null) return;
    await _repository.addCategory(
      bookId: book.id,
      name: name,
      groupName: groupName,
      iconKey: iconKey,
      colorHex: colorHex,
      keywords: keywords,
    );
    await _loadActiveBookData();
    notifyListeners();
  }

  Future<void> addShop({
    required String alias,
    required String displayName,
    required String defaultCategory,
  }) async {
    final book = _activeBook;
    if (book == null) return;
    await _repository.addShop(
      bookId: book.id,
      alias: alias,
      displayName: displayName,
      defaultCategory: defaultCategory,
    );
    await _loadActiveBookData();
    notifyListeners();
  }

  Future<void> deleteShop(int shopId) async {
    await _repository.deleteShop(shopId);
    await _loadActiveBookData();
    notifyListeners();
  }

  Future<void> addRoutine({
    required String title,
    required int amount,
    required WalletSource wallet,
    required String categoryName,
    required int dayOfMonth,
    required String noteTemplate,
  }) async {
    final book = _activeBook;
    if (book == null) return;
    await _repository.addRoutine(
      bookId: book.id,
      title: title,
      amount: amount,
      wallet: wallet,
      categoryName: categoryName,
      dayOfMonth: dayOfMonth,
      noteTemplate: noteTemplate,
    );
    await _loadActiveBookData();
    notifyListeners();
  }

  Future<void> deleteRoutine(int routineId) async {
    await _repository.deleteRoutine(routineId);
    await _loadActiveBookData();
    notifyListeners();
  }

  Future<void> refreshSecurityState() async {
    _pinEnabled = await _securityService.isPinEnabled();
    notifyListeners();
  }

  Future<void> disablePin() async {
    await _securityService.disablePin();
    _pinEnabled = false;
    notifyListeners();
  }

  Future<void> refreshFloatingBubbleState() async {
    _hasOverlayPermission = await _bubbleService.hasOverlayPermission();
    _floatingBubbleEnabled = await _bubbleService.isRunning();
    notifyListeners();
  }

  Future<bool> toggleFloatingBubble(bool enabled) async {
    final result = await _bubbleService.setEnabled(enabled);
    _hasOverlayPermission = await _bubbleService.hasOverlayPermission();
    _floatingBubbleEnabled = result;
    notifyListeners();
    return result;
  }

  Future<void> openOverlayPermissionSettings() async {
    await _bubbleService.requestOverlayPermission();
  }

  // --- AUTO-CAPTURE FROM BANK / E-WALLET NOTIFICATIONS ---
  Future<void> _syncAutoCaptureState({bool notify = true}) async {
    final saved = await _notifService.isSavedEnabled();
    _hasNotificationPermission = await _notifService.hasPermission();
    if (_notifService.isAndroidSupported) {
      _autoCaptureEnabled = saved && _hasNotificationPermission;
      await _notifService.setEnabled(saved);
    } else {
      _autoCaptureEnabled = saved;
    }

    if (_autoCaptureEnabled) {
      final pending = await _notifService.consumePending();
      for (final item in pending) {
        await processIncomingNotification(item, notify: false);
      }
    }
    if (notify) notifyListeners();
  }

  Future<void> refreshAutoCaptureState() async {
    await _syncAutoCaptureState(notify: true);
  }

  Future<bool> toggleAutoCapture(bool enabled) async {
    final result = await _notifService.setEnabled(enabled);
    _hasNotificationPermission = await _notifService.hasPermission();
    _autoCaptureEnabled = _notifService.isAndroidSupported ? result : enabled;
    if (_autoCaptureEnabled) {
      final pending = await _notifService.consumePending();
      for (final item in pending) {
        await processIncomingNotification(item, notify: false);
      }
    }
    notifyListeners();
    return _autoCaptureEnabled;
  }

  Future<void> openNotificationPermissionSettings() async {
    await _notifService.openPermissionSettings();
  }

  Future<AutoCaptureLogEntry?> processIncomingNotification(
    IncomingBankNotification notification, {
    bool isSimulation = false,
    bool notify = true,
  }) async {
    final book = _activeBook;
    if (book == null) return null;

    final parsed = NotificationTransactionParser.parse(
      notification: notification,
      categories: _categories,
      cards: _cards,
    );
    if (parsed == null) return null;

    await _repository.insertDraftItems(
      bookId: book.id,
      items: [parsed.toDraftItem()],
    );
    await _loadActiveBookData();

    final log = AutoCaptureLogEntry(
      id: '${notification.timestamp.microsecondsSinceEpoch}_${_autoCaptureLogs.length}',
      sourceApp: parsed.sourceApp,
      cardName: parsed.cardName,
      title: parsed.title,
      notificationTitle: notification.title,
      notificationBody: notification.body,
      amount: parsed.amount,
      isIncome: parsed.isIncome,
      categoryName: parsed.categoryName,
      timestamp: notification.timestamp,
      isSimulation: isSimulation,
    );
    _autoCaptureLogs.insert(0, log);
    if (_autoCaptureLogs.length > 40) {
      _autoCaptureLogs.removeLast();
    }
    if (notify) notifyListeners();
    return log;
  }

  // --- EXCEL (.XLSX) REPORT EXPORT ---
  Future<ExcelExportResult?> exportActiveBookToExcel() async {
    final book = _activeBook;
    if (book == null || _isExportingExcel) return null;
    _isExportingExcel = true;
    notifyListeners();
    try {
      return await _excelService.exportBookReport(
        book: book,
        transactions: _transactions,
        cards: _cards,
        subscriptions: _subscriptions,
      );
    } finally {
      _isExportingExcel = false;
      notifyListeners();
    }
  }

  Future<List<CategoryItem>> getCategoriesForBook(int bookId) {
    return _repository.getCategories(bookId);
  }

  Future<List<ShopAlias>> getShopsForBook(int bookId) {
    return _repository.getShops(bookId);
  }
}
