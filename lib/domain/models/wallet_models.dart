enum WalletSource {
  cash('cash', 'Cash'),
  digital('digital', 'Digital');

  const WalletSource(this.code, this.label);
  final String code;
  final String label;

  static WalletSource fromCode(String? code) {
    if (code == 'cash' || code == 'c' || code == 'tunai') {
      return WalletSource.cash;
    }
    return WalletSource.digital;
  }
}

enum BookKind {
  personal('personal', 'PERSONAL'),
  savings('savings', 'TABUNGAN'),
  shared('shared', 'SHARED'),
  business('business', 'BISNIS');

  const BookKind(this.code, this.label);
  final String code;
  final String label;

  static BookKind fromCode(String? code) {
    for (final k in BookKind.values) {
      if (k.code == code) return k;
    }
    return BookKind.personal;
  }
}

enum TransactionType {
  expense('expense', 'Pengeluaran'),
  income('income', 'Pemasukan');

  const TransactionType(this.code, this.label);
  final String code;
  final String label;

  static TransactionType fromCode(String? code) {
    return code == 'income' ? TransactionType.income : TransactionType.expense;
  }
}

enum CardBrandPreset {
  bca('bca', 'BCA', 0xFF0A4DA2, 0xFF062C6B, WalletSource.digital),
  gopay('gopay', 'gopay', 0xFF009EC6, 0xFF006B8F, WalletSource.digital),
  dana('dana', 'DANA', 0xFF108EE9, 0xFF0A5CA8, WalletSource.digital),
  ovo('ovo', 'OVO', 0xFF4C3494, 0xFF2D1B63, WalletSource.digital),
  shopeepay('shopeepay', 'ShopeePay', 0xFFD84B1D, 0xFF9A2A0E, WalletSource.digital),
  linkaja('linkaja', 'LinkAja', 0xFFD92626, 0xFF991515, WalletSource.digital),
  tunai('tunai', 'Tunai', 0xFFC5B48E, 0xFF97845E, WalletSource.cash),
  bri('bri', 'BRI', 0xFF0D448F, 0xFF072557, WalletSource.digital),
  mandiri('mandiri', 'mandiri', 0xFFD99506, 0xFF9C5904, WalletSource.digital),
  bni('bni', 'BNI', 0xFFEFE4D4, 0xFFDCC3A5, WalletSource.digital),
  bsi('bsi', 'BSI', 0xFF0B938A, 0xFF06635E, WalletSource.digital),
  jago('jago', 'Jago', 0xFFE3A817, 0xFFA86F05, WalletSource.digital),
  seabank('seabank', 'SeaBank', 0xFFEC6B16, 0xFFB04308, WalletSource.digital),
  blu('blu', 'blu BCA', 0xFF09B5C2, 0xFF057885, WalletSource.digital),
  cimb('cimb', 'CIMB Niaga', 0xFF8B111A, 0xFF53080D, WalletSource.digital),
  bibit('bibit', 'Bibit', 0xFF00AB6B, 0xFF006E44, WalletSource.digital),
  stockbit('stockbit', 'Stockbit', 0xFF14181F, 0xFF090B0E, WalletSource.digital),
  ajaib('ajaib', 'Ajaib', 0xFF2B6DF5, 0xFF1542AB, WalletSource.digital),
  pluang('pluang', 'Pluang', 0xFF4C43E8, 0xFF2B249E, WalletSource.digital),
  emas('emas', 'Emas', 0xFFD4A236, 0xFF8E6714, WalletSource.digital),
  custom('custom', 'Warna Polos', 0xFF237282, 0xFF144854, WalletSource.digital);

  const CardBrandPreset(
    this.code,
    this.displayName,
    this.primaryColorHex,
    this.secondaryColorHex,
    this.defaultWallet,
  );

  final String code;
  final String displayName;
  final int primaryColorHex;
  final int secondaryColorHex;
  final WalletSource defaultWallet;

  bool get isLightSurface =>
      this == CardBrandPreset.tunai || this == CardBrandPreset.bni;

  bool get isInvestment =>
      this == CardBrandPreset.bibit ||
      this == CardBrandPreset.stockbit ||
      this == CardBrandPreset.ajaib ||
      this == CardBrandPreset.pluang ||
      this == CardBrandPreset.emas;

  static CardBrandPreset fromCode(String? code) {
    for (final b in CardBrandPreset.values) {
      if (b.code == code) return b;
    }
    return CardBrandPreset.custom;
  }
}

class WalletCard {
  const WalletCard({
    required this.id,
    required this.bookId,
    required this.name,
    required this.brandPreset,
    required this.wallet,
    required this.balance,
    required this.colorHex,
    this.accountHint,
  });

  final int id;
  final int bookId;
  final String name;
  final CardBrandPreset brandPreset;
  final WalletSource wallet;
  final int balance;
  final int colorHex;
  final String? accountHint;

  WalletCard copyWith({
    int? id,
    int? bookId,
    String? name,
    CardBrandPreset? brandPreset,
    WalletSource? wallet,
    int? balance,
    int? colorHex,
    String? accountHint,
  }) {
    return WalletCard(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      name: name ?? this.name,
      brandPreset: brandPreset ?? this.brandPreset,
      wallet: wallet ?? this.wallet,
      balance: balance ?? this.balance,
      colorHex: colorHex ?? this.colorHex,
      accountHint: accountHint ?? this.accountHint,
    );
  }
}

class SubscriptionItem {
  const SubscriptionItem({
    required this.id,
    required this.bookId,
    required this.name,
    required this.amount,
    required this.billingDay,
    required this.billingMonthLabel,
    required this.colorHex,
    required this.wallet,
    this.cardName,
    this.categoryName = 'Bills & Utilities',
  });

  final int id;
  final int bookId;
  final String name;
  final int amount;
  final int billingDay;
  final String billingMonthLabel;
  final int colorHex;
  final WalletSource wallet;
  final String? cardName;
  final String categoryName;
}

class WalletBook {
  const WalletBook({
    required this.id,
    required this.name,
    required this.kind,
    required this.cashBudget,
    required this.digitalBudget,
    this.budgetStartDay = 1,
    this.moodCode = 'midnight_blue',
    required this.createdAt,
  });

  final int id;
  final String name;
  final BookKind kind;
  final int cashBudget;
  final int digitalBudget;
  final int budgetStartDay;
  final String moodCode;
  final DateTime createdAt;

  int get totalBudget => cashBudget + digitalBudget;

  WalletBook copyWith({
    int? id,
    String? name,
    BookKind? kind,
    int? cashBudget,
    int? digitalBudget,
    int? budgetStartDay,
    String? moodCode,
    DateTime? createdAt,
  }) {
    return WalletBook(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      cashBudget: cashBudget ?? this.cashBudget,
      digitalBudget: digitalBudget ?? this.digitalBudget,
      budgetStartDay: budgetStartDay ?? this.budgetStartDay,
      moodCode: moodCode ?? this.moodCode,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class CategoryItem {
  const CategoryItem({
    required this.id,
    required this.bookId,
    required this.name,
    required this.groupName,
    required this.iconKey,
    required this.colorHex,
    required this.keywords,
  });

  final int id;
  final int bookId;
  final String name;
  final String groupName;
  final String iconKey;
  final int colorHex;
  final List<String> keywords;
}

class ShopAlias {
  const ShopAlias({
    required this.id,
    required this.bookId,
    required this.alias,
    required this.displayName,
    required this.defaultCategoryName,
  });

  final int id;
  final int bookId;
  final String alias;
  final String displayName;
  final String defaultCategoryName;
}

class RoutineItem {
  const RoutineItem({
    required this.id,
    required this.bookId,
    required this.title,
    required this.amount,
    required this.wallet,
    required this.categoryName,
    required this.dayOfMonth,
    required this.noteTemplate,
  });

  final int id;
  final int bookId;
  final String title;
  final int amount;
  final WalletSource wallet;
  final String categoryName;
  final int dayOfMonth;
  final String noteTemplate;
}

class ExpenseTransaction {
  const ExpenseTransaction({
    required this.id,
    required this.bookId,
    required this.title,
    required this.amount,
    required this.wallet,
    required this.categoryName,
    required this.categoryGroup,
    required this.date,
    this.type = TransactionType.expense,
    this.cardName,
    this.shopName,
    this.receiptGroupId,
    this.rawLine,
    required this.createdAt,
  });

  final int id;
  final int bookId;
  final String title;
  final int amount;
  final WalletSource wallet;
  final String categoryName;
  final String categoryGroup;
  final DateTime date;
  final TransactionType type;
  final String? cardName;
  final String? shopName;
  final String? receiptGroupId;
  final String? rawLine;
  final DateTime createdAt;

  bool get isIncome => type == TransactionType.income;

  bool get isUncategorized =>
      !isIncome &&
      (categoryName.trim().isEmpty ||
          categoryName.toLowerCase() == 'missing category');

  ExpenseTransaction copyWith({
    int? id,
    int? bookId,
    String? title,
    int? amount,
    WalletSource? wallet,
    String? categoryName,
    String? categoryGroup,
    DateTime? date,
    TransactionType? type,
    String? cardName,
    String? shopName,
    String? receiptGroupId,
    String? rawLine,
    DateTime? createdAt,
  }) {
    return ExpenseTransaction(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      wallet: wallet ?? this.wallet,
      categoryName: categoryName ?? this.categoryName,
      categoryGroup: categoryGroup ?? this.categoryGroup,
      date: date ?? this.date,
      type: type ?? this.type,
      cardName: cardName ?? this.cardName,
      shopName: shopName ?? this.shopName,
      receiptGroupId: receiptGroupId ?? this.receiptGroupId,
      rawLine: rawLine ?? this.rawLine,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

enum ParsedLineState {
  empty,
  dateHeader,
  shopHeader,
  validItem,
  warningNoCategory,
  warningCheckAmount,
  errorNoPrice,
}

class ParsedLineStatus {
  const ParsedLineStatus({
    required this.lineIndex,
    required this.rawText,
    required this.state,
    this.message,
    this.categoryHint,
    this.resolvedDate,
    this.itemId,
    this.itemTitle,
    this.ambiguousOptions = const [],
  });

  final int lineIndex;
  final String rawText;
  final ParsedLineState state;
  final String? message;
  final String? categoryHint;
  final DateTime? resolvedDate;
  final String? itemId;
  final String? itemTitle;
  final List<int> ambiguousOptions;
}

class ParsedDraftItem {
  const ParsedDraftItem({
    required this.id,
    required this.lineIndex,
    required this.title,
    required this.amount,
    required this.wallet,
    required this.categoryName,
    required this.categoryGroup,
    required this.date,
    this.type = TransactionType.expense,
    this.cardName,
    this.shopName,
    this.receiptGroupId,
    required this.rawLine,
    required this.isAutoCategory,
  });

  final String id;
  final int lineIndex;
  final String title;
  final int amount;
  final WalletSource wallet;
  final String categoryName;
  final String categoryGroup;
  final DateTime date;
  final TransactionType type;
  final String? cardName;
  final String? shopName;
  final String? receiptGroupId;
  final String rawLine;
  final bool isAutoCategory;
}

class ParsedShopGroup {
  const ParsedShopGroup({
    required this.groupId,
    required this.shopName,
    required this.categoryName,
    required this.wallet,
    required this.date,
    required this.items,
    this.cardName,
  });

  final String groupId;
  final String shopName;
  final String categoryName;
  final WalletSource wallet;
  final DateTime date;
  final List<ParsedDraftItem> items;
  final String? cardName;

  int get totalAmount => items.fold(0, (sum, item) => sum + item.amount);
}

class ParsedDateSection {
  const ParsedDateSection({
    required this.date,
    required this.standaloneItems,
    required this.shopGroups,
  });

  final DateTime date;
  final List<ParsedDraftItem> standaloneItems;
  final List<ParsedShopGroup> shopGroups;

  int get itemCount =>
      standaloneItems.length +
      shopGroups.fold(0, (sum, g) => sum + g.items.length);

  int get totalAmount =>
      standaloneItems.fold(0, (sum, i) => sum + i.amount) +
      shopGroups.fold(0, (sum, g) => sum + g.totalAmount);
}

class ParsedNoteResult {
  const ParsedNoteResult({
    required this.sections,
    required this.allItems,
    required this.lineStatuses,
    required this.warningCount,
    required this.errorCount,
  });

  final List<ParsedDateSection> sections;
  final List<ParsedDraftItem> allItems;
  final List<ParsedLineStatus> lineStatuses;
  final int warningCount;
  final int errorCount;

  bool get hasBlockingErrors => errorCount > 0;
  int get grandTotal => allItems.fold(0, (sum, item) => sum + item.amount);
}
