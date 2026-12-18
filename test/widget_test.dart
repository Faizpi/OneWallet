import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_wallet/data/services/excel_export_service.dart';
import 'package:one_wallet/domain/models/wallet_models.dart';
import 'package:one_wallet/domain/use_cases/expense_note_parser.dart';
import 'package:one_wallet/domain/use_cases/notification_transaction_parser.dart';

void main() {
  const parser = ExpenseNoteParser();

  final categories = [
    const CategoryItem(
      id: 1,
      bookId: 1,
      name: 'Meals',
      groupName: 'Food & Drinks',
      iconKey: 'restaurant',
      colorHex: 0xFFE8A45D,
      keywords: ['lontong', 'ketoprak', 'somay', 'nasi'],
    ),
    const CategoryItem(
      id: 2,
      bookId: 1,
      name: 'Fuel',
      groupName: 'Transportation',
      iconKey: 'fuel',
      colorHex: 0xFF60A5FA,
      keywords: ['pertamax', 'bensin'],
    ),
    const CategoryItem(
      id: 3,
      bookId: 1,
      name: 'Core Supplies',
      groupName: 'Groceries',
      iconKey: 'inventory',
      colorHex: 0xFF72C96B,
      keywords: ['gas', 'galon', 'beras', 'minyak', 'gula'],
    ),
    const CategoryItem(
      id: 4,
      bookId: 1,
      name: 'Medicine & Pharmacy',
      groupName: 'Health',
      iconKey: 'medication',
      colorHex: 0xFFE5738A,
      keywords: ['obat', 'maag'],
    ),
  ];

  final shops = [
    const ShopAlias(
      id: 1,
      bookId: 1,
      alias: 'indo',
      displayName: 'Indomaret',
      defaultCategoryName: 'Groceries',
    ),
  ];

  test('parses standalone items, decimal shorthand, dates, and shop receipt groups', () {
    const input = '''
12
lontong sayur 30 cash
pertamax 60 cash

11
@indo digital
|gas 120
|galon 40
''';
    final result = parser.parse(
      text: input,
      defaultWallet: WalletSource.digital,
      categories: categories,
      shops: shops,
      referenceNow: DateTime(2026, 12, 15),
    );

    expect(result.errorCount, 0);
    expect(result.warningCount, 0);
    expect(result.allItems.length, 4);
    expect(result.grandTotal, 250000);
    expect(result.sections.length, 2);

    final dec12 = result.sections.first;
    expect(dec12.date, DateTime(2026, 12, 12));
    expect(dec12.totalAmount, 90000);
    expect(dec12.standaloneItems[0].title, 'Lontong Sayur');
    expect(dec12.standaloneItems[0].categoryName, 'Meals');
    expect(dec12.standaloneItems[0].wallet, WalletSource.cash);

    final dec11 = result.sections.last;
    expect(dec11.date, DateTime(2026, 12, 11));
    expect(dec11.shopGroups.length, 1);
    expect(dec11.shopGroups.first.shopName, 'Indomaret');
    expect(dec11.shopGroups.first.totalAmount, 160000);
    expect(dec11.shopGroups.first.items.length, 2);
  });

  test('parses decimal thousands like obat maag 18.5 digital', () {
    final result = parser.parse(
      text: 'obat maag 18.5 digital',
      defaultWallet: WalletSource.cash,
      categories: categories,
      shops: shops,
      referenceNow: DateTime(2026, 12, 15),
    );

    expect(result.allItems.length, 1);
    expect(result.allItems.first.amount, 18500);
    expect(result.allItems.first.wallet, WalletSource.digital);
    expect(result.allItems.first.categoryName, 'Medicine & Pharmacy');
  });

  test('converts natural Indonesian voice transcript to shorthand DSL', () {
    final dsl = parser.voiceTranscriptToDsl(
      'kemarin ketoprak 15 ribu somay 10 ribu bakpau 8 ribu sabun cuci piring 15 ribu',
      referenceNow: DateTime(2026, 10, 16),
    );

    expect(dsl, contains('15\n'));
    expect(dsl, contains('ketoprak 15'));
    expect(dsl, contains('somay 10'));
    expect(dsl, contains('bakpau 8'));
    expect(dsl, contains('sabun cuci piring 15'));
  });

  test('converts raw receipt OCR text to @shop and |item DSL', () {
    const ocrText = '''
TOKO KELONTONG SARI
BERAS 5KG 72.000
MINYAK GORENG 2L 38.000
GULA PASIR 1KG 17.500
TOTAL 127.500
TUNAI 150.000
KEMBALI 22.500
''';
    final dsl = parser.receiptOcrToDsl(
      ocrText,
      referenceNow: DateTime(2026, 10, 13),
    );

    expect(dsl, contains('131026'));
    expect(dsl, contains('@toko kelontong sari c'));
    expect(dsl, contains('|beras 5kg 72'));
    expect(dsl, contains('|minyak goreng 2l 38'));
    expect(dsl, contains('|gula pasir 1kg 17.5'));
    expect(dsl.toLowerCase(), isNot(contains('total')));
    expect(dsl.toLowerCase(), isNot(contains('kembali')));
  });

  test('detects Check amount ambiguity, No price error, +income, and bank card link', () {
    const input = '''
udang 2200 digital
+gajian 5000 bca
|gas
''';
    final result = parser.parse(
      text: input,
      defaultWallet: WalletSource.cash,
      categories: categories,
      shops: shops,
      referenceNow: DateTime(2026, 12, 15),
    );

    expect(result.errorCount, 1);
    expect(result.hasBlockingErrors, true);
    expect(result.lineStatuses[0].state, ParsedLineState.warningCheckAmount);
    expect(result.lineStatuses[0].ambiguousOptions, [2200, 2200000]);
    expect(result.allItems[1].type, TransactionType.income);
    expect(result.allItems[1].cardName, 'BCA');
    expect(result.lineStatuses[2].state, ParsedLineState.errorNoPrice);
  });

  test('supports Income mode defaultType with explicit -expense override', () {
    const input = '''
gajian 5jt bca
-kopi 25 cash
''';
    final result = parser.parse(
      text: input,
      defaultWallet: WalletSource.digital,
      categories: categories,
      shops: shops,
      defaultType: TransactionType.income,
      referenceNow: DateTime(2026, 12, 15),
    );

    expect(result.errorCount, 0);
    expect(result.allItems.length, 2);
    expect(result.allItems[0].type, TransactionType.income);
    expect(result.allItems[0].amount, 5000000);
    expect(result.allItems[0].cardName, 'BCA');
    expect(result.allItems[1].type, TransactionType.expense);
    expect(result.allItems[1].amount, 25000);
    expect(result.allItems[1].wallet, WalletSource.cash);
  });

  test('NotificationTransactionParser detects Indonesian income & expense notifications and ignores OTP', () {
    final cards = [
      const WalletCard(
        id: 1,
        bookId: 1,
        name: 'BCA',
        brandPreset: CardBrandPreset.bca,
        wallet: WalletSource.digital,
        balance: 5000000,
        colorHex: 0xFF0A4DA2,
      ),
      const WalletCard(
        id: 2,
        bookId: 1,
        name: 'gopay',
        brandPreset: CardBrandPreset.gopay,
        wallet: WalletSource.digital,
        balance: 400000,
        colorHex: 0xFF009EC6,
      ),
    ];

    final incomeNotif = IncomingBankNotification(
      packageName: 'com.bca.mybca.omni.android',
      appName: 'myBCA',
      title: 'Transfer Masuk Berhasil',
      body: 'Uang masuk Rp 2.500.000 dari PT Kreasi Digital ke rekening BCA.',
      timestamp: DateTime(2026, 12, 18, 9, 30),
    );
    final parsedIncome = NotificationTransactionParser.parse(
      notification: incomeNotif,
      categories: categories,
      cards: cards,
    );
    expect(parsedIncome, isNotNull);
    expect(parsedIncome!.isIncome, true);
    expect(parsedIncome.amount, 2500000);
    expect(parsedIncome.cardName, 'BCA');
    expect(parsedIncome.title, 'Transfer dari PT Kreasi Digital');

    final expenseNotif = IncomingBankNotification(
      packageName: 'com.gojek.gopay',
      appName: 'GoPay',
      title: 'Pembayaran Berhasil',
      body: 'Kamu bayar Rp 28.500 ke Fore Coffee pakai GoPay.',
      timestamp: DateTime(2026, 12, 18, 10, 15),
    );
    final parsedExpense = NotificationTransactionParser.parse(
      notification: expenseNotif,
      categories: categories,
      cards: cards,
    );
    expect(parsedExpense, isNotNull);
    expect(parsedExpense!.isIncome, false);
    expect(parsedExpense.amount, 28500);
    expect(parsedExpense.cardName, 'gopay');
    expect(parsedExpense.title, 'Fore Coffee');

    final otpNotif = IncomingBankNotification(
      packageName: 'com.bca.mybca.omni.android',
      appName: 'myBCA',
      title: 'Kode OTP',
      body: 'Jangan bagikan kode OTP 829102 untuk transaksi Rp 500.000.',
      timestamp: DateTime(2026, 12, 18, 10, 20),
    );
    expect(
      NotificationTransactionParser.parse(
        notification: otpNotif,
        categories: categories,
        cards: cards,
      ),
      isNull,
    );
  });

  test('ExcelExportService builds valid 3-sheet .xlsx workbook', () {
    final book = WalletBook(
      id: 1,
      name: 'My Book',
      kind: BookKind.personal,
      cashBudget: 1500000,
      digitalBudget: 3500000,
      budgetStartDay: 1,
      moodCode: 'midnight_blue',
      createdAt: DateTime(2026, 12, 1),
    );
    final txs = [
      ExpenseTransaction(
        id: 1,
        bookId: 1,
        title: 'Gajian Bulanan',
        amount: 8500000,
        wallet: WalletSource.digital,
        date: DateTime(2026, 12, 1),
        categoryName: 'Pemasukan',
        categoryGroup: 'Pemasukan',
        type: TransactionType.income,
        cardName: 'BCA',
        createdAt: DateTime(2026, 12, 1),
      ),
      ExpenseTransaction(
        id: 2,
        bookId: 1,
        title: 'QRIS Kopi Kenangan',
        amount: 45000,
        wallet: WalletSource.digital,
        date: DateTime(2026, 12, 18),
        categoryName: 'Meals',
        categoryGroup: 'Food & Drinks',
        type: TransactionType.expense,
        cardName: 'BCA',
        createdAt: DateTime(2026, 12, 18),
      ),
    ];
    final bytes = ExcelExportService.instance.buildWorkbookBytes(
      book: book,
      transactions: txs,
      cards: const [],
      subscriptions: const [],
    );
    expect(bytes.length, greaterThan(500));
    final decoded = Excel.decodeBytes(bytes);
    expect(decoded.tables.keys, containsAll(['Ringkasan', 'Transaksi', 'Kartu & Bills']));
  });
}
