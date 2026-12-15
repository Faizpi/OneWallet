import '../models/wallet_models.dart';

class ExpenseNoteParser {
  const ExpenseNoteParser();

  static final RegExp _dayOnlyRegex = RegExp(r'^(\d{1,2})$');
  static final RegExp _ddMmYyRegex = RegExp(r'^(\d{2})(\d{2})(\d{2})$');
  static final RegExp _ddSlashMmRegex = RegExp(
    r'^(\d{1,2})[/-](\d{1,2})(?:[/-](\d{2,4}))?$',
  );
  static final RegExp _daysAgoRegex = RegExp(
    r'^(\d+)\s*(?:days?\s*ago|hari\s*lalu)$',
    caseSensitive: false,
  );

  static const Set<String> _cashTokens = {'cash', 'c', 'tunai'};
  static const Map<String, String> _cardTokenMap = {
    'bca': 'BCA',
    'gopay': 'gopay',
    'tunai': 'Tunai',
    'bri': 'BRI',
    'mandiri': 'mandiri',
    'shopeepay': 'ShopeePay',
    'spay': 'ShopeePay',
    'bni': 'BNI',
    'bsi': 'BSI',
    'jago': 'Jago',
    'dana': 'DANA',
    'ovo': 'OVO',
    'linkaja': 'LinkAja',
    'seabank': 'SeaBank',
    'blu': 'blu BCA',
    'cimb': 'CIMB Niaga',
    'bibit': 'Bibit',
    'stockbit': 'Stockbit',
    'ajaib': 'Ajaib',
    'pluang': 'Pluang',
    'emas': 'Emas',
    'pegadaian': 'Emas',
  };
  static const Set<String> _digitalTokens = {
    'digital',
    'd',
    'qris',
    'tf',
    'transfer',
    'bank',
    'gopay',
    'ovo',
    'dana',
    'shopeepay',
    'spay',
    'linkaja',
    'bca',
    'mandiri',
    'bri',
    'bni',
    'bsi',
    'jago',
    'seabank',
    'blu',
    'cimb',
    'bibit',
    'stockbit',
    'ajaib',
    'pluang',
    'emas',
    'pegadaian',
  };

  ParsedNoteResult parse({
    required String text,
    required WalletSource defaultWallet,
    required List<CategoryItem> categories,
    required List<ShopAlias> shops,
    TransactionType defaultType = TransactionType.expense,
    Map<int, String> lineCategoryOverrides = const {},
    Map<int, int> lineAmountOverrides = const {},
    DateTime? referenceNow,
  }) {
    final now = referenceNow ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lines = text.split('\n');

    DateTime activeDate = today;
    String? activeShopName;
    String? activeShopCategory;
    WalletSource? activeShopWallet;
    String? activeShopCard;
    String? activeReceiptGroupId;

    final List<ParsedLineStatus> lineStatuses = [];
    final List<ParsedDraftItem> allItems = [];
    final Map<String, _MutableDateSection> dateSections = {};

    int warningCount = 0;
    int errorCount = 0;

    for (var index = 0; index < lines.length; index++) {
      final raw = lines[index];
      final trimmed = raw.trim();

      if (trimmed.isEmpty) {
        activeShopName = null;
        activeShopCategory = null;
        activeShopWallet = null;
        activeShopCard = null;
        activeReceiptGroupId = null;
        lineStatuses.add(
          ParsedLineStatus(
            lineIndex: index,
            rawText: raw,
            state: ParsedLineState.empty,
          ),
        );
        continue;
      }

      // 1. Check Date Header
      final parsedDate = _tryParseDateHeader(trimmed, today);
      if (parsedDate != null) {
        activeDate = parsedDate;
        activeShopName = null;
        activeShopCategory = null;
        activeShopWallet = null;
        activeShopCard = null;
        activeReceiptGroupId = null;
        lineStatuses.add(
          ParsedLineStatus(
            lineIndex: index,
            rawText: raw,
            state: ParsedLineState.dateHeader,
            resolvedDate: activeDate,
          ),
        );
        continue;
      }

      // 2. Check Shop / Receipt Group Header (@shop [wallet|card])
      if (trimmed.startsWith('@')) {
        final shopSpec = _parseShopHeader(
          trimmed.substring(1).trim(),
          shops,
          defaultWallet,
        );
        if (shopSpec == null) {
          errorCount++;
          lineStatuses.add(
            ParsedLineStatus(
              lineIndex: index,
              rawText: raw,
              state: ParsedLineState.errorNoPrice,
              message: 'Nama toko kosong',
            ),
          );
          continue;
        }
        activeShopName = shopSpec.displayName;
        activeShopCategory = shopSpec.categoryName;
        activeShopWallet = shopSpec.wallet;
        activeShopCard = shopSpec.cardName;
        activeReceiptGroupId =
            'grp_${activeDate.millisecondsSinceEpoch}_$index';
        lineStatuses.add(
          ParsedLineStatus(
            lineIndex: index,
            rawText: raw,
            state: ParsedLineState.shopHeader,
            categoryHint: activeShopCategory,
          ),
        );
        continue;
      }

      // 3. Check Sub-item (|item price) or Standalone item (optionally +income)
      final isSubItem = trimmed.startsWith('|');
      var content = isSubItem ? trimmed.substring(1).trim() : trimmed;
      if (!isSubItem) {
        activeShopName = null;
        activeShopCategory = null;
        activeShopWallet = null;
        activeShopCard = null;
        activeReceiptGroupId = null;
      }

      var txType = defaultType;
      if (content.startsWith('+')) {
        txType = TransactionType.income;
        content = content.substring(1).trim();
      } else if (content.startsWith('-')) {
        txType = TransactionType.expense;
        content = content.substring(1).trim();
      }

      final parsedLine = _parseExpenseLine(
        content: content,
        fallbackWallet: isSubItem && activeShopWallet != null
            ? activeShopWallet
            : defaultWallet,
        fallbackCard: isSubItem ? activeShopCard : null,
        amountOverride: lineAmountOverrides[index],
      );

      if (parsedLine == null) {
        errorCount++;
        lineStatuses.add(
          ParsedLineStatus(
            lineIndex: index,
            rawText: raw,
            state: ParsedLineState.errorNoPrice,
            message: 'No price',
          ),
        );
        continue;
      }

      // Resolve category
      final overrideCat = lineCategoryOverrides[index];
      final resolvedCat = txType == TransactionType.income
          ? const _CategoryMatch(name: 'Pemasukan', groupName: 'Pemasukan')
          : _resolveCategory(
              title: parsedLine.title,
              overrideName: overrideCat ?? parsedLine.inlineCategory,
              categories: categories,
            );

      final isUncategorized =
          txType == TransactionType.expense &&
          resolvedCat.name == 'Missing category';
      final isAmbiguousAmount =
          parsedLine.ambiguousOptions.isNotEmpty &&
          !lineAmountOverrides.containsKey(index);

      ParsedLineState state = ParsedLineState.validItem;
      String? msg;
      if (isAmbiguousAmount) {
        state = ParsedLineState.warningCheckAmount;
        msg = 'Check amount';
        warningCount++;
      } else if (isUncategorized) {
        state = ParsedLineState.warningNoCategory;
        msg = 'No category';
        warningCount++;
      }

      final itemId = 'draft_${index}_${activeDate.millisecondsSinceEpoch}';
      final prettyTitle = _titleCase(parsedLine.title);
      final item = ParsedDraftItem(
        id: itemId,
        lineIndex: index,
        title: prettyTitle,
        amount: parsedLine.amount,
        wallet: parsedLine.wallet,
        categoryName: resolvedCat.name,
        categoryGroup: resolvedCat.groupName,
        date: activeDate,
        type: txType,
        cardName: parsedLine.cardName,
        shopName: isSubItem ? activeShopName : null,
        receiptGroupId: isSubItem ? activeReceiptGroupId : null,
        rawLine: trimmed,
        isAutoCategory: overrideCat == null && parsedLine.inlineCategory == null,
      );

      allItems.add(item);

      final dateKey = _dateKey(activeDate);
      final section = dateSections.putIfAbsent(
        dateKey,
        () => _MutableDateSection(date: activeDate),
      );

      if (isSubItem && activeReceiptGroupId != null && activeShopName != null) {
        final grp = section.shopGroups.putIfAbsent(
          activeReceiptGroupId,
          () => _MutableShopGroup(
            groupId: activeReceiptGroupId!,
            shopName: activeShopName!,
            categoryName: activeShopCategory ?? 'Groceries',
            wallet: activeShopWallet ?? parsedLine.wallet,
            date: activeDate,
            cardName: activeShopCard,
          ),
        );
        grp.items.add(item);
      } else {
        section.standaloneItems.add(item);
      }

      lineStatuses.add(
        ParsedLineStatus(
          lineIndex: index,
          rawText: raw,
          state: state,
          categoryHint: resolvedCat.name,
          itemId: itemId,
          itemTitle: prettyTitle,
          message: msg,
          ambiguousOptions: parsedLine.ambiguousOptions,
        ),
      );
    }

    final sortedSections = dateSections.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    return ParsedNoteResult(
      sections: sortedSections
          .map(
            (s) => ParsedDateSection(
              date: s.date,
              standaloneItems: List.unmodifiable(s.standaloneItems),
              shopGroups: List.unmodifiable(
                s.shopGroups.values.map(
                  (g) => ParsedShopGroup(
                    groupId: g.groupId,
                    shopName: g.shopName,
                    categoryName: g.categoryName,
                    wallet: g.wallet,
                    date: g.date,
                    items: List.unmodifiable(g.items),
                    cardName: g.cardName,
                  ),
                ),
              ),
            ),
          )
          .toList(growable: false),
      allItems: List.unmodifiable(allItems),
      lineStatuses: List.unmodifiable(lineStatuses),
      warningCount: warningCount,
      errorCount: errorCount,
    );
  }

  /// Converts Indonesian natural voice transcript into OneWallet shorthand DSL.
  String voiceTranscriptToDsl(String transcript, {DateTime? referenceNow}) {
    final now = referenceNow ?? DateTime.now();
    var working = transcript.trim().toLowerCase();
    if (working.isEmpty) return '';

    working = working
        .replaceAll(RegExp(r'\bsetengah\b'), '.5')
        .replaceAll(RegExp(r'\brupiah\b'), '')
        .replaceAll(RegExp(r'\brp\.?\b'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    final lines = <String>[];

    if (working.startsWith('kemarin lusa')) {
      final d = now.subtract(const Duration(days: 2));
      lines.add('${d.day}');
      working = working.replaceFirst(RegExp(r'^kemarin lusa\s*'), '');
    } else if (working.startsWith('kemarin')) {
      final d = now.subtract(const Duration(days: 1));
      lines.add('${d.day}');
      working = working.replaceFirst(RegExp(r'^kemarin\s*'), '');
    } else if (working.startsWith('hari ini')) {
      working = working.replaceFirst(RegExp(r'^hari ini\s*'), '');
    }

    final itemPattern = RegExp(
      r'([a-zA-Z0-9\s/-]+?)\s+(\d+(?:[.,]\d+)?)\s*(ribu|rb|k|juta|jt)?(?:\s+(cash|tunai|digital|qris|transfer|tf|bca|gopay|mandiri|bri|shopeepay))?(?=\s+[a-zA-Z]|$)',
      caseSensitive: false,
    );

    final matches = itemPattern.allMatches(working).toList();
    if (matches.isEmpty) return working;

    for (final m in matches) {
      var name = (m.group(1) ?? '').trim();
      name = name
          .replaceFirst(
            RegExp(r'^(?:dan|terus|sama|lalu|beli|bayar|,)\s+'),
            '',
          )
          .trim();
      final rawNum = (m.group(2) ?? '').replaceAll(',', '.');
      final unit = (m.group(3) ?? '').toLowerCase();
      final walletWord = (m.group(4) ?? '').toLowerCase();

      final parsedVal = double.tryParse(rawNum);
      if (name.isEmpty || parsedVal == null || parsedVal <= 0) continue;

      String shorthandAmount;
      if (unit == 'juta' || unit == 'jt') {
        shorthandAmount = _formatShorthandNumber(parsedVal * 1000);
      } else if (unit == 'ribu' || unit == 'rb' || unit == 'k') {
        shorthandAmount = _formatShorthandNumber(parsedVal);
      } else if (parsedVal >= 1000) {
        shorthandAmount = _formatShorthandNumber(parsedVal / 1000.0);
      } else {
        shorthandAmount = _formatShorthandNumber(parsedVal);
      }

      String walletSuffix = '';
      if (walletWord == 'cash' || walletWord == 'tunai') {
        walletSuffix = ' cash';
      } else if (walletWord.isNotEmpty) {
        walletSuffix = ' $walletWord';
      }

      lines.add('$name $shorthandAmount$walletSuffix');
    }

    return lines.join('\n');
  }

  /// Converts raw ML Kit receipt OCR text into OneWallet `@shop` + `|item price` DSL.
  String receiptOcrToDsl(String rawOcrText, {DateTime? referenceNow}) {
    final rawLines = rawOcrText
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    if (rawLines.isEmpty) return '';

    final ignorePattern = RegExp(
      r'\b(total|subtotal|sub total|tunai|cash|kembali|change|kembalian|ppn|tax|pajak|diskon|discount|hemat|potongan|kasir|cashier|npwp|telp|jl\.|jalan|terima kasih|thank you|member|poin|struk|receipt|qty|harga|item|qris|debit|kredit|visa|mastercard)\b',
      caseSensitive: false,
    );

    String shopName = 'toko';
    for (final line in rawLines.take(4)) {
      final cleaned = line.replaceAll(RegExp(r'[^a-zA-Z0-9\s&.-]'), '').trim();
      if (cleaned.length >= 3 &&
          !RegExp(r'^\d+$').hasMatch(cleaned) &&
          !ignorePattern.hasMatch(cleaned)) {
        shopName = cleaned.toLowerCase();
        break;
      }
    }

    String walletTag = '';
    final fullLower = rawOcrText.toLowerCase();
    if (fullLower.contains('bca')) {
      walletTag = ' bca';
    } else if (fullLower.contains('gopay')) {
      walletTag = ' gopay';
    } else if (fullLower.contains('qris') ||
        fullLower.contains('debit') ||
        fullLower.contains('ovo') ||
        fullLower.contains('dana')) {
      walletTag = ' digital';
    } else if (fullLower.contains('tunai') || fullLower.contains('cash')) {
      walletTag = ' c';
    }

    final priceAtEnd = RegExp(
      r'^(.*?)\s+(?:rp\.?\s*)?(\d{1,3}(?:[.,]\d{3})+|\d{4,7})$',
      caseSensitive: false,
    );

    final extractedItems = <String>[];
    String? pendingName;

    for (final line in rawLines) {
      if (ignorePattern.hasMatch(line)) {
        pendingName = null;
        continue;
      }

      final match = priceAtEnd.firstMatch(line);
      if (match != null) {
        var itemTitle = (match.group(1) ?? '').trim();
        final rawPrice = (match.group(2) ?? '').replaceAll(RegExp(r'[.,]'), '');
        final amount = int.tryParse(rawPrice);

        itemTitle = itemTitle
            .replaceAll(RegExp(r'\b\d+\s*[xX@]\s*[\d.,]*$'), '')
            .replaceAll(RegExp(r'^\d+\s+'), '')
            .trim();

        if (itemTitle.isEmpty && pendingName != null) {
          itemTitle = pendingName;
        }
        pendingName = null;

        if (itemTitle.length >= 2 &&
            amount != null &&
            amount >= 500 &&
            amount <= 50000000) {
          final shorthand = _formatShorthandNumber(amount / 1000.0);
          extractedItems.add('|${itemTitle.toLowerCase()} $shorthand');
        }
      } else if (!RegExp(r'^[\d\s.,:/-]+$').hasMatch(line) &&
          line.toLowerCase() != shopName &&
          line.length >= 3 &&
          line.length <= 42) {
        pendingName = line;
      }
    }

    final now = referenceNow ?? DateTime.now();
    final dd = now.day.toString().padLeft(2, '0');
    final mm = now.month.toString().padLeft(2, '0');
    final yy = (now.year % 100).toString().padLeft(2, '0');

    final output = <String>['$dd$mm$yy', '@$shopName$walletTag'];
    if (extractedItems.isEmpty) {
      output.add('|item');
    } else {
      output.addAll(extractedItems);
    }
    return output.join('\n');
  }

  DateTime? _tryParseDateHeader(String trimmed, DateTime today) {
    final lower = trimmed.toLowerCase();
    if (lower == 'today' || lower == 'hari ini') return today;
    if (lower == 'yesterday' || lower == 'kemarin') {
      return today.subtract(const Duration(days: 1));
    }

    final daysAgoMatch = _daysAgoRegex.firstMatch(lower);
    if (daysAgoMatch != null) {
      final days = int.tryParse(daysAgoMatch.group(1)!);
      if (days != null && days >= 0 && days <= 365) {
        return today.subtract(Duration(days: days));
      }
    }

    final dayOnlyMatch = _dayOnlyRegex.firstMatch(trimmed);
    if (dayOnlyMatch != null) {
      final day = int.tryParse(dayOnlyMatch.group(1)!);
      if (day != null && day >= 1 && day <= 31) {
        var year = today.year;
        var month = today.month;
        if (day > today.day) {
          month -= 1;
          if (month == 0) {
            month = 12;
            year -= 1;
          }
        }
        final lastDayOfMonth = DateTime(year, month + 1, 0).day;
        return DateTime(year, month, day.clamp(1, lastDayOfMonth));
      }
    }

    final ddMmYy = _ddMmYyRegex.firstMatch(trimmed);
    if (ddMmYy != null) {
      final d = int.parse(ddMmYy.group(1)!);
      final m = int.parse(ddMmYy.group(2)!);
      final y = 2000 + int.parse(ddMmYy.group(3)!);
      if (m >= 1 && m <= 12 && d >= 1 && d <= 31) {
        final maxD = DateTime(y, m + 1, 0).day;
        return DateTime(y, m, d.clamp(1, maxD));
      }
    }

    final slashMatch = _ddSlashMmRegex.firstMatch(trimmed);
    if (slashMatch != null) {
      final d = int.parse(slashMatch.group(1)!);
      final m = int.parse(slashMatch.group(2)!);
      final rawY = slashMatch.group(3);
      var y = today.year;
      if (rawY != null) {
        final parsedY = int.parse(rawY);
        y = parsedY < 100 ? 2000 + parsedY : parsedY;
      }
      if (m >= 1 && m <= 12 && d >= 1 && d <= 31) {
        final maxD = DateTime(y, m + 1, 0).day;
        return DateTime(y, m, d.clamp(1, maxD));
      }
    }

    return null;
  }

  _ShopSpec? _parseShopHeader(
    String raw,
    List<ShopAlias> shops,
    WalletSource defaultWallet,
  ) {
    if (raw.isEmpty) return null;
    final parts = raw.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return null;

    var wallet = defaultWallet;
    String? cardName;
    if (parts.length > 1) {
      final last = parts.last.toLowerCase();
      if (_cashTokens.contains(last)) {
        wallet = WalletSource.cash;
        cardName = 'Tunai';
        parts.removeLast();
      } else if (_digitalTokens.contains(last)) {
        wallet = WalletSource.digital;
        cardName = _cardTokenMap[last];
        parts.removeLast();
      }
    }

    final shopQuery = parts.join(' ').trim();
    if (shopQuery.isEmpty) return null;

    final lowerQuery = shopQuery.toLowerCase();
    for (final s in shops) {
      if (s.alias.toLowerCase() == lowerQuery ||
          s.displayName.toLowerCase() == lowerQuery) {
        return _ShopSpec(
          displayName: s.displayName,
          categoryName: s.defaultCategoryName,
          wallet: wallet,
          cardName: cardName,
        );
      }
    }

    return _ShopSpec(
      displayName: _titleCase(shopQuery),
      categoryName: 'Groceries',
      wallet: wallet,
      cardName: cardName,
    );
  }

  _ParsedLineValues? _parseExpenseLine({
    required String content,
    required WalletSource fallbackWallet,
    String? fallbackCard,
    int? amountOverride,
  }) {
    if (content.isEmpty) return null;

    String? inlineCategory;
    var clean = content;
    final hashTag = RegExp(r'#([a-zA-Z0-9_\s&-]+)$').firstMatch(clean);
    if (hashTag != null) {
      inlineCategory = hashTag.group(1)!.trim();
      clean = clean.substring(0, hashTag.start).trim();
    }

    final tokens =
        clean.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    if (tokens.length < 2) return null;

    var wallet = fallbackWallet;
    String? cardName = fallbackCard;
    final lastLower = tokens.last.toLowerCase();
    if (_cashTokens.contains(lastLower)) {
      wallet = WalletSource.cash;
      cardName = 'Tunai';
      tokens.removeLast();
    } else if (_digitalTokens.contains(lastLower)) {
      wallet = WalletSource.digital;
      cardName = _cardTokenMap[lastLower] ?? cardName;
      tokens.removeLast();
    }

    if (tokens.length < 2) return null;

    int? amountIndex;
    _ParsedAmount? parsedAmt;
    for (var i = tokens.length - 1; i >= 1; i--) {
      final amt = _parseRupiahAmount(tokens[i]);
      if (amt != null && amt.amount > 0) {
        amountIndex = i;
        parsedAmt = amt;
        break;
      }
    }

    if (amountIndex == null || parsedAmt == null) return null;

    final titleTokens = tokens.sublist(0, amountIndex);
    final title = titleTokens.join(' ').trim();
    if (title.isEmpty) return null;

    return _ParsedLineValues(
      title: title,
      amount: amountOverride ?? parsedAmt.amount,
      wallet: wallet,
      cardName: cardName,
      inlineCategory: inlineCategory,
      ambiguousOptions: parsedAmt.ambiguousOptions,
    );
  }

  _ParsedAmount? _parseRupiahAmount(String rawToken) {
    var t = rawToken.toLowerCase().trim();
    t = t.replaceFirst(RegExp(r'^rp\.?'), '');
    if (t.isEmpty) return null;

    if (RegExp(r'^\d{1,3}(?:\.\d{3})+$').hasMatch(t)) {
      final v = int.tryParse(t.replaceAll('.', ''));
      return v == null ? null : _ParsedAmount(amount: v);
    }

    if (t.endsWith('jt')) {
      final v = double.tryParse(t.substring(0, t.length - 2).replaceAll(',', '.'));
      return v == null ? null : _ParsedAmount(amount: (v * 1000000).round());
    }
    if (t.endsWith('rb')) {
      final v = double.tryParse(t.substring(0, t.length - 2).replaceAll(',', '.'));
      return v == null ? null : _ParsedAmount(amount: (v * 1000).round());
    }
    if (t.endsWith('k')) {
      final v = double.tryParse(t.substring(0, t.length - 1).replaceAll(',', '.'));
      return v == null ? null : _ParsedAmount(amount: (v * 1000).round());
    }

    final normalized = t.replaceAll(',', '.');
    final val = double.tryParse(normalized);
    if (val == null || val <= 0) return null;

    // Orwal-style ambiguity detection for 4-digit plain integers like "2200" or "1200"
    if (RegExp(r'^\d{4}$').hasMatch(t) && val >= 1000 && val <= 9999) {
      final exact = val.round();
      return _ParsedAmount(
        amount: exact,
        ambiguousOptions: [exact, exact * 1000],
      );
    }

    if (val < 1000) {
      return _ParsedAmount(amount: (val * 1000).round());
    }
    return _ParsedAmount(amount: val.round());
  }

  _CategoryMatch _resolveCategory({
    required String title,
    required String? overrideName,
    required List<CategoryItem> categories,
  }) {
    if (overrideName != null && overrideName.trim().isNotEmpty) {
      final lowerOverride = overrideName.trim().toLowerCase();
      for (final c in categories) {
        if (c.name.toLowerCase() == lowerOverride) {
          return _CategoryMatch(name: c.name, groupName: c.groupName);
        }
      }
      return _CategoryMatch(
        name: _titleCase(overrideName.trim()),
        groupName: _titleCase(overrideName.trim()),
      );
    }

    final lowerTitle = title.toLowerCase();
    for (final c in categories) {
      for (final kw in c.keywords) {
        final k = kw.trim().toLowerCase();
        if (k.isNotEmpty && lowerTitle.contains(k)) {
          return _CategoryMatch(name: c.name, groupName: c.groupName);
        }
      }
    }

    return const _CategoryMatch(
      name: 'Missing category',
      groupName: 'Missing category',
    );
  }

  String _formatShorthandNumber(double thousands) {
    if ((thousands - thousands.round()).abs() < 0.001) {
      return thousands.round().toString();
    }
    return thousands.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');
  }

  String _dateKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  String _titleCase(String input) {
    return input
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .map((w) {
          if (w.length <= 2 && RegExp(r'^\d+[a-zA-Z]+$').hasMatch(w)) {
            return w.toLowerCase();
          }
          return '${w[0].toUpperCase()}${w.substring(1)}';
        })
        .join(' ');
  }
}

class _ParsedAmount {
  const _ParsedAmount({
    required this.amount,
    this.ambiguousOptions = const [],
  });
  final int amount;
  final List<int> ambiguousOptions;
}

class _ShopSpec {
  const _ShopSpec({
    required this.displayName,
    required this.categoryName,
    required this.wallet,
    this.cardName,
  });
  final String displayName;
  final String categoryName;
  final WalletSource wallet;
  final String? cardName;
}

class _ParsedLineValues {
  const _ParsedLineValues({
    required this.title,
    required this.amount,
    required this.wallet,
    this.cardName,
    this.inlineCategory,
    this.ambiguousOptions = const [],
  });
  final String title;
  final int amount;
  final WalletSource wallet;
  final String? cardName;
  final String? inlineCategory;
  final List<int> ambiguousOptions;
}

class _CategoryMatch {
  const _CategoryMatch({required this.name, required this.groupName});
  final String name;
  final String groupName;
}

class _MutableDateSection {
  _MutableDateSection({required this.date});
  final DateTime date;
  final List<ParsedDraftItem> standaloneItems = [];
  final Map<String, _MutableShopGroup> shopGroups = {};
}

class _MutableShopGroup {
  _MutableShopGroup({
    required this.groupId,
    required this.shopName,
    required this.categoryName,
    required this.wallet,
    required this.date,
    this.cardName,
  });
  final String groupId;
  final String shopName;
  final String categoryName;
  final WalletSource wallet;
  final DateTime date;
  final String? cardName;
  final List<ParsedDraftItem> items = [];
}
