import '../models/wallet_models.dart';

class IncomingBankNotification {
  const IncomingBankNotification({
    required this.packageName,
    required this.appName,
    required this.title,
    required this.body,
    required this.timestamp,
  });

  final String packageName;
  final String appName;
  final String title;
  final String body;
  final DateTime timestamp;

  factory IncomingBankNotification.fromMap(Map<Object?, Object?> raw) {
    final tsMs = (raw['timestamp'] as num?)?.toInt();
    return IncomingBankNotification(
      packageName: (raw['packageName'] as String? ?? '').trim(),
      appName: (raw['appName'] as String? ?? '').trim(),
      title: (raw['title'] as String? ?? '').trim(),
      body: (raw['body'] as String? ?? '').trim(),
      timestamp: tsMs != null && tsMs > 0
          ? DateTime.fromMillisecondsSinceEpoch(tsMs)
          : DateTime.now(),
    );
  }
}

class ParsedNotificationTransaction {
  const ParsedNotificationTransaction({
    required this.title,
    required this.amount,
    required this.isIncome,
    required this.wallet,
    required this.cardName,
    required this.categoryName,
    required this.categoryGroup,
    required this.sourceApp,
    required this.rawText,
    required this.timestamp,
  });

  final String title;
  final int amount;
  final bool isIncome;
  final WalletSource wallet;
  final String? cardName;
  final String categoryName;
  final String categoryGroup;
  final String sourceApp;
  final String rawText;
  final DateTime timestamp;

  ParsedDraftItem toDraftItem() {
    return ParsedDraftItem(
      id: 'notif_${timestamp.microsecondsSinceEpoch}',
      lineIndex: 0,
      title: title,
      amount: amount,
      wallet: wallet,
      date: timestamp,
      categoryName: isIncome ? 'Pemasukan' : categoryName,
      categoryGroup: isIncome ? 'Pemasukan' : categoryGroup,
      isAutoCategory: true,
      rawLine: '[Auto:$sourceApp] $rawText',
      type: isIncome ? TransactionType.income : TransactionType.expense,
      cardName: cardName,
    );
  }
}

class AutoCaptureLogEntry {
  const AutoCaptureLogEntry({
    required this.id,
    required this.sourceApp,
    required this.cardName,
    required this.title,
    required this.notificationTitle,
    required this.notificationBody,
    required this.amount,
    required this.isIncome,
    required this.categoryName,
    required this.timestamp,
    this.isSimulation = false,
  });

  final String id;
  final String sourceApp;
  final String? cardName;
  final String title;
  final String notificationTitle;
  final String notificationBody;
  final int amount;
  final bool isIncome;
  final String categoryName;
  final DateTime timestamp;
  final bool isSimulation;
}

class NotificationTransactionParser {
  static const Map<String, String> packageToBrand = {
    'com.bca': 'BCA',
    'com.bca.mybca.omni.android': 'BCA',
    'id.bmri.livin': 'Mandiri',
    'id.co.bri.brimo': 'BRI',
    'src.com.bni': 'BNI',
    'id.bni.wondr': 'BNI',
    'com.bsm.activity2': 'BSI',
    'id.co.bankbsi.superapp': 'BSI',
    'com.gojek.app': 'GoPay',
    'com.gojek.gopay': 'GoPay',
    'id.dana': 'DANA',
    'ovo.id': 'OVO',
    'com.shopee.id': 'ShopeePay',
    'com.shopeepay.id': 'ShopeePay',
    'id.co.bankbkemobile.digitalbank': 'SeaBank',
    'com.bcadigital.blu': 'blu',
    'com.jago.digitalBanking': 'Jago',
    'com.bibit.bibitid': 'Bibit',
    'id.co.cimbniaga.mobile.android': 'CIMB',
  };

  static const List<String> _ignoreKeywords = [
    'otp',
    'kode verifikasi',
    'verification code',
    'jangan bagikan',
    'kode rahasia',
    'promo spesial',
    'diskon hingga',
    'voucher gratis',
    'klaim sekarang',
    'ingat bayar',
  ];

  static const List<String> _incomeKeywords = [
    'uang masuk',
    'dana masuk',
    'transfer masuk',
    'saldo masuk',
    'pemasukan',
    'menerima',
    'diterima',
    'terima transfer',
    'terima dana',
    'terima saldo',
    'top up berhasil',
    'top-up berhasil',
    'topup berhasil',
    'cashback',
    'kredit',
    'credited',
    'incoming',
    'received',
    'gaji',
    'refund',
    '+rp',
    '+ rp',
  ];

  static const List<String> _expenseKeywords = [
    'pembayaran',
    'transaksi berhasil',
    'transaksi qris',
    'bayar',
    'qris',
    'transfer keluar',
    'transfer berhasil ke',
    'transfer ke',
    'kirim uang ke',
    'debit',
    'debited',
    'pembelian',
    'tagihan',
    'terpotong',
    'belanja',
    'paid',
    'payment',
    '-rp',
    '- rp',
    'keluar',
  ];

  static ParsedNotificationTransaction? parse({
    required IncomingBankNotification notification,
    required List<CategoryItem> categories,
    required List<WalletCard> cards,
  }) {
    final combined = '${notification.title} ${notification.body}'.trim();
    if (combined.isEmpty) return null;
    final lower = combined.toLowerCase();

    for (final ignored in _ignoreKeywords) {
      if (lower.contains(ignored)) return null;
    }

    final amount = _extractRupiahAmount(combined);
    if (amount == null || amount <= 0) return null;

    final isIncome = _detectIsIncome(lower);
    if (isIncome == null) return null;

    final brand = _detectBrand(
      packageName: notification.packageName,
      appName: notification.appName,
      combinedLower: lower,
      cards: cards,
    );

    final matchedCard = _matchUserCard(brand, cards);
    final effectiveCardName = matchedCard?.name ?? brand;
    final title = _extractCleanTitle(
      notification: notification,
      isIncome: isIncome,
      brand: effectiveCardName,
    );

    String categoryName = isIncome ? 'Pemasukan' : 'Missing category';
    String categoryGroup = isIncome ? 'Pemasukan' : 'Missing category';

    if (!isIncome) {
      final matched = _matchCategory('$title $combined', categories);
      if (matched != null) {
        categoryName = matched.name;
        categoryGroup = matched.groupName;
      }
    }

    return ParsedNotificationTransaction(
      title: title,
      amount: amount,
      isIncome: isIncome,
      wallet: matchedCard?.wallet ?? WalletSource.digital,
      cardName: effectiveCardName,
      categoryName: categoryName,
      categoryGroup: categoryGroup,
      sourceApp: notification.appName.isNotEmpty
          ? notification.appName
          : (effectiveCardName ?? 'Notifikasi'),
      rawText: combined,
      timestamp: notification.timestamp,
    );
  }

  static bool? _detectIsIncome(String lower) {
    var incomeScore = 0;
    var expenseScore = 0;

    for (final kw in _incomeKeywords) {
      if (lower.contains(kw)) incomeScore += 2;
    }
    for (final kw in _expenseKeywords) {
      if (lower.contains(kw)) expenseScore += 2;
    }

    if (lower.contains('dari ') && !lower.contains('bayar')) {
      incomeScore += 1;
    }
    if (lower.contains(' di ') || lower.contains(' ke ')) {
      expenseScore += 1;
    }

    if (incomeScore == 0 && expenseScore == 0) return null;
    if (incomeScore > expenseScore) return true;
    return false;
  }

  static int? _extractRupiahAmount(String text) {
    final currencyRegex = RegExp(
      r'(?:rp\.?|idr)\s*([0-9]{1,3}(?:[.,][0-9]{3})+|[0-9]+)(?:[.,]([0-9]{2}))?(?!\d)',
      caseSensitive: false,
    );
    final match = currencyRegex.firstMatch(text);
    if (match == null) return null;

    final rawWhole = match.group(1) ?? '';
    final digitsOnly = rawWhole.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return null;
    return int.tryParse(digitsOnly);
  }

  static String? _detectBrand({
    required String packageName,
    required String appName,
    required String combinedLower,
    required List<WalletCard> cards,
  }) {
    final pkgLower = packageName.toLowerCase();
    for (final entry in packageToBrand.entries) {
      if (pkgLower == entry.key.toLowerCase()) {
        return entry.value;
      }
    }

    final probe = '${appName.toLowerCase()} $combinedLower';
    const brandAliases = <String, List<String>>{
      'BCA': ['mybca', 'bca mobile', 'bca'],
      'Mandiri': ['livin', 'mandiri'],
      'BRI': ['brimo', 'bri'],
      'BNI': ['wondr', 'bni'],
      'BSI': ['byond', 'bsi'],
      'GoPay': ['gopay', 'gojek'],
      'DANA': ['dana'],
      'OVO': ['ovo'],
      'ShopeePay': ['shopeepay', 'shopee'],
      'SeaBank': ['seabank'],
      'blu': ['blu by bca', 'blu'],
      'Jago': ['jago'],
      'Bibit': ['bibit'],
      'CIMB': ['octo', 'cimb'],
    };

    for (final entry in brandAliases.entries) {
      for (final alias in entry.value) {
        if (RegExp('\\b${RegExp.escape(alias)}\\b').hasMatch(probe)) {
          return entry.key;
        }
      }
    }

    for (final card in cards) {
      if (probe.contains(card.name.toLowerCase())) {
        return card.name;
      }
    }

    return appName.isNotEmpty ? appName : null;
  }

  static WalletCard? _matchUserCard(String? brand, List<WalletCard> cards) {
    if (brand == null || brand.isEmpty) return null;
    final bLower = brand.toLowerCase();
    for (final c in cards) {
      final nLower = c.name.toLowerCase();
      if (nLower == bLower ||
          nLower.contains(bLower) ||
          bLower.contains(nLower)) {
        return c;
      }
    }
    return null;
  }

  static String _extractCleanTitle({
    required IncomingBankNotification notification,
    required bool isIncome,
    required String? brand,
  }) {
    final body = notification.body;

    // Pattern 1: "dari <Sender>" for income
    if (isIncome) {
      final fromMatch = RegExp(
        r'\bdari\s+([A-Za-z0-9][A-Za-z0-9 &.\-]{1,36}?)(?=\s+(?:ke|sebesar|senilai|via|pakai|berhasil|pada|rp|idr)\b|[.,!]|$)',
        caseSensitive: false,
      ).firstMatch(body);
      if (fromMatch != null) {
        final sender = fromMatch.group(1)!.trim();
        if (sender.isNotEmpty) {
          return 'Transfer dari $sender';
        }
      }
      if (body.toLowerCase().contains('cashback')) {
        return 'Cashback ${brand ?? ''}'.trim();
      }
      if (body.toLowerCase().contains('top up') ||
          body.toLowerCase().contains('top-up')) {
        return 'Top Up ${brand ?? 'Saldo'}'.trim();
      }
      return notification.title.isNotEmpty
          ? notification.title
          : 'Pemasukan ${brand ?? ''}'.trim();
    }

    // Pattern 2: "di <Merchant>" or "ke <Merchant>" for expenses
    final merchantMatch = RegExp(
      r'\b(?:di|ke|at|to)\s+([A-Za-z0-9][A-Za-z0-9 &.\-]{1,36}?)(?=\s+(?:berhasil|pakai|via|dengan|sebesar|senilai|pada|menggunakan|rp|idr)\b|[.,!]|$)',
      caseSensitive: false,
    ).firstMatch(body);

    if (merchantMatch != null) {
      final merchant = merchantMatch.group(1)!.trim();
      if (merchant.isNotEmpty &&
          !merchant.toLowerCase().startsWith('rekening ')) {
        final prefix = body.toLowerCase().contains('qris') ? 'QRIS ' : '';
        return '$prefix$merchant';
      }
    }

    if (notification.title.isNotEmpty) {
      return notification.title;
    }
    return 'Transaksi ${brand ?? ''}'.trim();
  }

  static CategoryItem? _matchCategory(
    String text,
    List<CategoryItem> categories,
  ) {
    final lower = text.toLowerCase();
    for (final cat in categories) {
      for (final kw in cat.keywords) {
        final k = kw.trim().toLowerCase();
        if (k.isNotEmpty && lower.contains(k)) {
          return cat;
        }
      }
    }

    // Friendly Indonesian merchant fallback rules
    const fallbackRules = <String, List<String>>{
      'Coffee & Drinks': [
        'kopi',
        'coffee',
        'fore',
        'kenangan',
        'starbucks',
        'tomoro',
        'janji jiwa',
        'mixue',
        'chatime',
        'tuku',
      ],
      'Groceries': [
        'indomaret',
        'alfamart',
        'alfamidi',
        'superindo',
        'hypermart',
        'familymart',
        'lawson',
      ],
      'Food & Dining': [
        'gofood',
        'grabfood',
        'shopeefood',
        'resto',
        'warung',
        'mcd',
        'kfc',
        'hokben',
        'bakmi',
        'sate',
      ],
      'Transport': [
        'goride',
        'gocar',
        'grab',
        'pertamina',
        'shell',
        'bp ',
        'kai',
        'mrt',
        'transjakarta',
        'parkir',
        'tol',
      ],
      'Shopping': [
        'tokopedia',
        'shopee',
        'lazada',
        'blibli',
        'uniqlo',
        'zara',
      ],
      'Utilities & Bills': [
        'pln',
        'listrik',
        'pdam',
        'indihome',
        'biznet',
        'telkomsel',
        'xl ',
        'indosat',
        'pulsa',
      ],
    };

    for (final entry in fallbackRules.entries) {
      for (final kw in entry.value) {
        if (lower.contains(kw)) {
          for (final cat in categories) {
            if (cat.name.toLowerCase() == entry.key.toLowerCase() ||
                cat.groupName.toLowerCase() == entry.key.toLowerCase()) {
              return cat;
            }
          }
        }
      }
    }

    return null;
  }
}
