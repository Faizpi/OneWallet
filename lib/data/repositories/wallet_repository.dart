import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/models/wallet_models.dart';
import '../services/database_service.dart';

class WalletRepository {
  WalletRepository({DatabaseService? dbService})
      : _dbService = dbService ?? DatabaseService.instance;

  final DatabaseService _dbService;
  static const _webStoreKey = 'one_wallet_web_store_v2';

  Map<String, dynamic>? _webCache;

  Future<Map<String, dynamic>> _loadWebStore() async {
    if (_webCache != null) return _webCache!;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_webStoreKey);
    if (raw != null && raw.isNotEmpty) {
      _webCache = jsonDecode(raw) as Map<String, dynamic>;
      final txs = (_webCache!['transactions'] as List<dynamic>?) ?? [];
      final books =
          ((_webCache!['books'] as List<dynamic>?) ?? []).cast<Map<String, dynamic>>();
      final cats =
          ((_webCache!['categories'] as List<dynamic>?) ?? []).cast<Map<String, dynamic>>();
      var migrated = false;
      for (final b in books) {
        final hasTx = txs.any((t) => (t as Map<String, dynamic>)['book_id'] == b['id']);
        final cb = (b['cash_budget'] as int?) ?? 0;
        final db = (b['digital_budget'] as int?) ?? 0;
        if (!hasTx &&
            ((cb == 1500000 && db == 1500000) ||
                (cb == 2000000 && db == 2000000))) {
          b['cash_budget'] = 0;
          b['digital_budget'] = 0;
          migrated = true;
        }
        if (!hasTx && b['name'] == 'Family') {
          b['name'] = 'Tabungan';
          b['kind'] = 'savings';
          b['mood_code'] = 'forest';
          migrated = true;
        }
        // Ensure expanded categories exist on web store too
        final bid = b['id'] as int;
        final existingNames = cats
            .where((c) => c['book_id'] == bid)
            .map((c) => (c['name'] as String).toLowerCase())
            .toSet();
        for (final extra in DatabaseService.expandedCategories) {
          final n = (extra['name'] as String).toLowerCase();
          if (!existingNames.contains(n)) {
            cats.add({
              'id': _nextWebId(_webCache!, 'categories'),
              'book_id': bid,
              ...extra,
            });
            migrated = true;
          }
        }
      }
      if (migrated) await _saveWebStore();
      return _webCache!;
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final store = <String, dynamic>{
      'nextIds': {
        'books': 3,
        'categories': 100,
        'shops': 100,
        'routines': 100,
        'cards': 100,
        'subscriptions': 100,
        'transactions': 1,
      },
      'books': [
        {
          'id': 1,
          'name': 'My Book',
          'kind': 'personal',
          'cash_budget': 0,
          'digital_budget': 0,
          'budget_start_day': 1,
          'mood_code': 'midnight_blue',
          'created_at': nowMs,
        },
        {
          'id': 2,
          'name': 'Tabungan',
          'kind': 'savings',
          'cash_budget': 0,
          'digital_budget': 0,
          'budget_start_day': 1,
          'mood_code': 'forest',
          'created_at': nowMs,
        },
      ],
      'categories': <Map<String, dynamic>>[],
      'shops': <Map<String, dynamic>>[],
      'routines': <Map<String, dynamic>>[],
      'cards': <Map<String, dynamic>>[],
      'subscriptions': <Map<String, dynamic>>[],
      'transactions': <Map<String, dynamic>>[],
    };

    _seedWebDefaults(store, 1);
    _seedWebDefaults(store, 2);
    _webCache = store;
    await _saveWebStore();
    return store;
  }

  Future<void> _saveWebStore() async {
    if (_webCache == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_webStoreKey, jsonEncode(_webCache));
  }

  int _nextWebId(Map<String, dynamic> store, String table) {
    final ids = store['nextIds'] as Map<String, dynamic>;
    final id = (ids[table] as int?) ?? 1;
    ids[table] = id + 1;
    return id;
  }

  void _seedWebDefaults(Map<String, dynamic> store, int bookId) {
    final cats = store['categories'] as List<dynamic>;
    final shops = store['shops'] as List<dynamic>;
    final routines = store['routines'] as List<dynamic>;
    final cards = store['cards'] as List<dynamic>;

    final defaultCategories = <Map<String, Object>>[
      {
        'name': 'Meals',
        'group_name': 'Food & Drinks',
        'icon_key': 'restaurant',
        'color_hex': 0xFFE8984C,
        'keywords':
            'nasi,lontong,ketoprak,somay,siomay,mie,bakso,soto,ayam,bebek,sate,warteg,padang,pecel,bubur,sarapan,makan,uduk,gorengan,geprek,katsu,ramen,burger,pizza',
      },
      {
        'name': 'Snacks',
        'group_name': 'Food & Drinks',
        'icon_key': 'cookie',
        'color_hex': 0xFFD98B5F,
        'keywords':
            'bakpau,martabak,roti,kue,cemilan,snack,chiki,keripik,pisang,donat,es krim,eskrim,coklat,biskuit',
      },
      {
        'name': 'Coffee & Drinks',
        'group_name': 'Food & Drinks',
        'icon_key': 'coffee',
        'color_hex': 0xFFC58B58,
        'keywords':
            'kopi,coffee,latte,americano,teh,es teh,boba,matcha,jus,air mineral,aqua,le minerale,minum,susu',
      },
      {
        'name': 'Core Supplies',
        'group_name': 'Groceries',
        'icon_key': 'inventory',
        'color_hex': 0xFF5DC46D,
        'keywords':
            'gas,galon,beras,minyak,gula,garam,tepung,kecap,saos,bumbu,mie instan,indomie',
      },
      {
        'name': 'Protein',
        'group_name': 'Groceries',
        'icon_key': 'egg',
        'color_hex': 0xFF79CE76,
        'keywords': 'telur,daging,ikan,tahu,tempe,udang,sosis,nugget,dada ayam',
      },
      {
        'name': 'Groceries',
        'group_name': 'Groceries',
        'icon_key': 'shopping_basket',
        'color_hex': 0xFF4EB869,
        'keywords': 'sayur,kol,bayam,buah,belanja,pasar,sembako,indomaret,alfamart',
      },
      {
        'name': 'Fuel',
        'group_name': 'Transportation',
        'icon_key': 'fuel',
        'color_hex': 0xFF5593F5,
        'keywords': 'bensin,pertamax,pertalite,shell,bp,vivo,solar,isi bensin,spbu',
      },
      {
        'name': 'Transit & Parking',
        'group_name': 'Transportation',
        'icon_key': 'commute',
        'color_hex': 0xFF4B84E8,
        'keywords': 'parkir,tol,gojek,grab,goride,gocar,ojol,krl,mrt,tj,kereta,bus,oli',
      },
      {
        'name': 'Bills & Utilities',
        'group_name': 'Bills',
        'icon_key': 'receipt_long',
        'color_hex': 0xFF8C96A8,
        'keywords': 'listrik,pln,token,wifi,internet,indihome,biznet,pulsa,kuota,pdam,kos,bpjs,netflix,spotify,youtube,icloud,chatgpt',
      },
      {
        'name': 'Toiletry',
        'group_name': 'Household',
        'icon_key': 'soap',
        'color_hex': 0xFF42B8A6,
        'keywords': 'sabun,sabun cair,shampo,shampoo,odol,pasta gigi,tisu,tissue,deodoran,skincare',
      },
      {
        'name': 'Cleaning Supplies',
        'group_name': 'Household',
        'icon_key': 'cleaning',
        'color_hex': 0xFF39A696,
        'keywords': 'sabun cuci,sunlight,deterjen,rinso,pewangi,molto,pel,wipol,laundry',
      },
      {
        'name': 'Medicine & Pharmacy',
        'group_name': 'Healthcare',
        'icon_key': 'medication',
        'color_hex': 0xFFD9697C,
        'keywords': 'obat,maag,promag,paracetamol,panadol,tolak angin,vitamin,apotek,dokter,klinik',
      },
      {
        'name': 'Shopping',
        'group_name': 'Lifestyle',
        'icon_key': 'shopping_bag',
        'color_hex': 0xFF8F7FF0,
        'keywords': 'baju,kaos,celana,sepatu,tas,shopee,tokopedia,kabel,charger,buku',
      },
      ...DatabaseService.expandedCategories,
    ];

    for (final cat in defaultCategories) {
      cats.add({
        'id': _nextWebId(store, 'categories'),
        'book_id': bookId,
        ...cat,
      });
    }

    for (final s in [
      {'alias': 'indo', 'display_name': 'Indomaret', 'default_category': 'Groceries'},
      {'alias': 'alfa', 'display_name': 'Alfamart', 'default_category': 'Groceries'},
      {'alias': 'sari', 'display_name': 'Toko Kelontong Sari', 'default_category': 'Groceries'},
      {'alias': 'spbu', 'display_name': 'Pertamina SPBU', 'default_category': 'Fuel'},
    ]) {
      shops.add({'id': _nextWebId(store, 'shops'), 'book_id': bookId, ...s});
    }

    for (final r in [
      {
        'title': 'Listrik',
        'amount': 400000,
        'wallet': 'digital',
        'category_name': 'Bills & Utilities',
        'day_of_month': 1,
        'note_template': 'listrik 400 digital',
      },
      {
        'title': 'Internet',
        'amount': 350000,
        'wallet': 'digital',
        'category_name': 'Bills & Utilities',
        'day_of_month': 5,
        'note_template': 'internet 350 digital',
      },
      {
        'title': 'PDAM',
        'amount': 120000,
        'wallet': 'digital',
        'category_name': 'Bills & Utilities',
        'day_of_month': 10,
        'note_template': 'pdam 120 digital',
      },
      {
        'title': 'BPJS',
        'amount': 250000,
        'wallet': 'digital',
        'category_name': 'Bills & Utilities',
        'day_of_month': 10,
        'note_template': 'bpjs 250 digital',
      },
    ]) {
      routines.add({'id': _nextWebId(store, 'routines'), 'book_id': bookId, ...r});
    }

    for (final card in [
      {
        'name': 'BCA',
        'brand_preset': 'bca',
        'wallet': 'digital',
        'balance': 0,
        'color_hex': 0xFF0A4DA2,
      },
      {
        'name': 'gopay',
        'brand_preset': 'gopay',
        'wallet': 'digital',
        'balance': 0,
        'color_hex': 0xFF009EC6,
      },
      {
        'name': 'Tunai',
        'brand_preset': 'tunai',
        'wallet': 'cash',
        'balance': 0,
        'color_hex': 0xFFC5B48E,
      },
    ]) {
      cards.add({'id': _nextWebId(store, 'cards'), 'book_id': bookId, ...card});
    }
  }

  // --- BOOKS ---
  Future<List<WalletBook>> getBooks() async {
    if (kIsWeb) {
      final store = await _loadWebStore();
      return (store['books'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(_mapBook)
          .toList();
    }
    final db = await _dbService.database;
    final rows = await db.query('books', orderBy: 'id ASC');
    return rows.map(_mapBook).toList();
  }

  Future<WalletBook> createBook({
    required String name,
    required BookKind kind,
    required int cashBudget,
    required int digitalBudget,
    String moodCode = 'midnight_blue',
  }) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (kIsWeb) {
      final store = await _loadWebStore();
      final id = _nextWebId(store, 'books');
      final row = {
        'id': id,
        'name': name.trim(),
        'kind': kind.code,
        'cash_budget': cashBudget,
        'digital_budget': digitalBudget,
        'budget_start_day': 1,
        'mood_code': moodCode,
        'created_at': nowMs,
      };
      (store['books'] as List<dynamic>).add(row);
      _seedWebDefaults(store, id);
      await _saveWebStore();
      return _mapBook(row);
    }

    final db = await _dbService.database;
    final id = await db.insert('books', {
      'name': name.trim(),
      'kind': kind.code,
      'cash_budget': cashBudget,
      'digital_budget': digitalBudget,
      'budget_start_day': 1,
      'mood_code': moodCode,
      'created_at': nowMs,
    });
    await _dbService.seedDefaultsForNewBook(db, id);
    return WalletBook(
      id: id,
      name: name.trim(),
      kind: kind,
      cashBudget: cashBudget,
      digitalBudget: digitalBudget,
      budgetStartDay: 1,
      moodCode: moodCode,
      createdAt: DateTime.fromMillisecondsSinceEpoch(nowMs),
    );
  }

  Future<void> updateBookSettings({
    required int bookId,
    int? cashBudget,
    int? digitalBudget,
    int? budgetStartDay,
    String? moodCode,
    String? name,
    BookKind? kind,
  }) async {
    if (kIsWeb) {
      final store = await _loadWebStore();
      final books =
          (store['books'] as List<dynamic>).cast<Map<String, dynamic>>();
      for (final b in books) {
        if (b['id'] == bookId) {
          if (cashBudget != null) b['cash_budget'] = cashBudget;
          if (digitalBudget != null) b['digital_budget'] = digitalBudget;
          if (budgetStartDay != null) b['budget_start_day'] = budgetStartDay;
          if (moodCode != null) b['mood_code'] = moodCode;
          if (name != null && name.trim().isNotEmpty) b['name'] = name.trim();
          if (kind != null) b['kind'] = kind.code;
          break;
        }
      }
      await _saveWebStore();
      return;
    }

    final db = await _dbService.database;
    final values = <String, Object>{};
    if (cashBudget != null) values['cash_budget'] = cashBudget;
    if (digitalBudget != null) values['digital_budget'] = digitalBudget;
    if (budgetStartDay != null) values['budget_start_day'] = budgetStartDay;
    if (moodCode != null) values['mood_code'] = moodCode;
    if (name != null && name.trim().isNotEmpty) values['name'] = name.trim();
    if (kind != null) values['kind'] = kind.code;
    if (values.isNotEmpty) {
      await db.update('books', values, where: 'id = ?', whereArgs: [bookId]);
    }
  }

  Future<void> deleteBook(int bookId) async {
    if (kIsWeb) {
      final store = await _loadWebStore();
      for (final key in [
        'books',
        'categories',
        'shops',
        'routines',
        'cards',
        'subscriptions',
        'transactions',
      ]) {
        final col = key == 'books' ? 'id' : 'book_id';
        (store[key] as List<dynamic>).removeWhere((e) => e[col] == bookId);
      }
      await _saveWebStore();
      return;
    }

    final db = await _dbService.database;
    await db.delete('books', where: 'id = ?', whereArgs: [bookId]);
    for (final t in [
      'categories',
      'shops',
      'routines',
      'cards',
      'subscriptions',
      'transactions',
    ]) {
      await db.delete(t, where: 'book_id = ?', whereArgs: [bookId]);
    }
  }

  // --- CARDS (Bank & E-Wallet) ---
  Future<List<WalletCard>> getCards(int bookId) async {
    if (kIsWeb) {
      final store = await _loadWebStore();
      return (store['cards'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .where((r) => r['book_id'] == bookId)
          .map(_mapCard)
          .toList();
    }
    final db = await _dbService.database;
    final rows = await db.query(
      'cards',
      where: 'book_id = ?',
      whereArgs: [bookId],
      orderBy: 'id ASC',
    );
    return rows.map(_mapCard).toList();
  }

  Future<void> addCard({
    required int bookId,
    required String name,
    required CardBrandPreset brandPreset,
    required WalletSource wallet,
    required int balance,
    required int colorHex,
    String? accountHint,
  }) async {
    if (kIsWeb) {
      final store = await _loadWebStore();
      (store['cards'] as List<dynamic>).add({
        'id': _nextWebId(store, 'cards'),
        'book_id': bookId,
        'name': name.trim(),
        'brand_preset': brandPreset.code,
        'wallet': wallet.code,
        'balance': balance,
        'color_hex': colorHex,
        'account_hint': accountHint,
      });
      await _saveWebStore();
      return;
    }
    final db = await _dbService.database;
    await db.insert('cards', {
      'book_id': bookId,
      'name': name.trim(),
      'brand_preset': brandPreset.code,
      'wallet': wallet.code,
      'balance': balance,
      'color_hex': colorHex,
      'account_hint': accountHint,
    });
  }

  Future<void> updateCardBalance({
    required int cardId,
    required int newBalance,
    String? name,
  }) async {
    if (kIsWeb) {
      final store = await _loadWebStore();
      final list =
          (store['cards'] as List<dynamic>).cast<Map<String, dynamic>>();
      for (final c in list) {
        if (c['id'] == cardId) {
          c['balance'] = newBalance;
          if (name != null && name.trim().isNotEmpty) c['name'] = name.trim();
          break;
        }
      }
      await _saveWebStore();
      return;
    }
    final db = await _dbService.database;
    final values = <String, Object>{'balance': newBalance};
    if (name != null && name.trim().isNotEmpty) values['name'] = name.trim();
    await db.update('cards', values, where: 'id = ?', whereArgs: [cardId]);
  }

  Future<void> deleteCard(int cardId) async {
    if (kIsWeb) {
      final store = await _loadWebStore();
      (store['cards'] as List<dynamic>).removeWhere((e) => e['id'] == cardId);
      await _saveWebStore();
      return;
    }
    final db = await _dbService.database;
    await db.delete('cards', where: 'id = ?', whereArgs: [cardId]);
  }

  Future<void> adjustCardBalanceByName({
    required int bookId,
    required String cardName,
    required int delta,
  }) async {
    final cards = await getCards(bookId);
    final lower = cardName.toLowerCase();
    final match = cards
        .where(
          (c) =>
              c.name.toLowerCase() == lower ||
              c.brandPreset.code == lower,
        )
        .firstOrNull;
    if (match != null) {
      await updateCardBalance(
        cardId: match.id,
        newBalance: match.balance + delta,
      );
    }
  }

  // --- SUBSCRIPTIONS ---
  Future<List<SubscriptionItem>> getSubscriptions(int bookId) async {
    if (kIsWeb) {
      final store = await _loadWebStore();
      return (store['subscriptions'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .where((r) => r['book_id'] == bookId)
          .map(_mapSubscription)
          .toList();
    }
    final db = await _dbService.database;
    final rows = await db.query(
      'subscriptions',
      where: 'book_id = ?',
      whereArgs: [bookId],
      orderBy: 'billing_day ASC, id ASC',
    );
    return rows.map(_mapSubscription).toList();
  }

  Future<void> addSubscription({
    required int bookId,
    required String name,
    required int amount,
    required int billingDay,
    required String billingMonthLabel,
    required int colorHex,
    required WalletSource wallet,
    String? cardName,
  }) async {
    if (kIsWeb) {
      final store = await _loadWebStore();
      (store['subscriptions'] as List<dynamic>).add({
        'id': _nextWebId(store, 'subscriptions'),
        'book_id': bookId,
        'name': name.trim(),
        'amount': amount,
        'billing_day': billingDay,
        'billing_month_label': billingMonthLabel,
        'color_hex': colorHex,
        'wallet': wallet.code,
        'card_name': cardName,
        'category_name': 'Bills & Utilities',
      });
      await _saveWebStore();
      return;
    }
    final db = await _dbService.database;
    await db.insert('subscriptions', {
      'book_id': bookId,
      'name': name.trim(),
      'amount': amount,
      'billing_day': billingDay,
      'billing_month_label': billingMonthLabel,
      'color_hex': colorHex,
      'wallet': wallet.code,
      'card_name': cardName,
      'category_name': 'Bills & Utilities',
    });
  }

  Future<void> deleteSubscription(int subId) async {
    if (kIsWeb) {
      final store = await _loadWebStore();
      (store['subscriptions'] as List<dynamic>)
          .removeWhere((e) => e['id'] == subId);
      await _saveWebStore();
      return;
    }
    final db = await _dbService.database;
    await db.delete('subscriptions', where: 'id = ?', whereArgs: [subId]);
  }

  // --- CATEGORIES (with adaptive "Set it once" keyword learning!) ---
  Future<List<CategoryItem>> getCategories(int bookId) async {
    if (kIsWeb) {
      final store = await _loadWebStore();
      return (store['categories'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .where((r) => r['book_id'] == bookId)
          .map(_mapCategory)
          .toList();
    }
    final db = await _dbService.database;
    final rows = await db.query(
      'categories',
      where: 'book_id = ?',
      whereArgs: [bookId],
      orderBy: 'group_name ASC, name ASC',
    );
    return rows.map(_mapCategory).toList();
  }

  Future<void> addCategory({
    required int bookId,
    required String name,
    required String groupName,
    required String iconKey,
    required int colorHex,
    required List<String> keywords,
  }) async {
    if (kIsWeb) {
      final store = await _loadWebStore();
      (store['categories'] as List<dynamic>).add({
        'id': _nextWebId(store, 'categories'),
        'book_id': bookId,
        'name': name.trim(),
        'group_name': groupName.trim(),
        'icon_key': iconKey,
        'color_hex': colorHex,
        'keywords': keywords.join(','),
      });
      await _saveWebStore();
      return;
    }
    final db = await _dbService.database;
    await db.insert('categories', {
      'book_id': bookId,
      'name': name.trim(),
      'group_name': groupName.trim(),
      'icon_key': iconKey,
      'color_hex': colorHex,
      'keywords': keywords.join(','),
    });
  }

  Future<void> learnCategoryKeyword({
    required int bookId,
    required String categoryName,
    required String itemKeyword,
  }) async {
    final kw = itemKeyword.trim().toLowerCase();
    if (kw.length < 2) return;
    if (kIsWeb) {
      final store = await _loadWebStore();
      final list =
          (store['categories'] as List<dynamic>).cast<Map<String, dynamic>>();
      for (final c in list) {
        if (c['book_id'] == bookId &&
            (c['name'] as String).toLowerCase() == categoryName.toLowerCase()) {
          final existing = (c['keywords'] as String)
              .split(',')
              .map((e) => e.trim().toLowerCase())
              .where((e) => e.isNotEmpty)
              .toSet();
          if (!existing.contains(kw)) {
            existing.add(kw);
            c['keywords'] = existing.join(',');
            await _saveWebStore();
          }
          break;
        }
      }
      return;
    }

    final db = await _dbService.database;
    final rows = await db.query(
      'categories',
      where: 'book_id = ? AND LOWER(name) = ?',
      whereArgs: [bookId, categoryName.toLowerCase()],
    );
    if (rows.isEmpty) return;
    final row = rows.first;
    final existing = (row['keywords'] as String)
        .split(',')
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toSet();
    if (!existing.contains(kw)) {
      existing.add(kw);
      await db.update(
        'categories',
        {'keywords': existing.join(',')},
        where: 'id = ?',
        whereArgs: [row['id']],
      );
    }
  }

  // --- SHOPS & ROUTINES ---
  Future<List<ShopAlias>> getShops(int bookId) async {
    if (kIsWeb) {
      final store = await _loadWebStore();
      return (store['shops'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .where((r) => r['book_id'] == bookId)
          .map(_mapShop)
          .toList();
    }
    final db = await _dbService.database;
    final rows = await db.query(
      'shops',
      where: 'book_id = ?',
      whereArgs: [bookId],
      orderBy: 'display_name ASC',
    );
    return rows.map(_mapShop).toList();
  }

  Future<void> addShop({
    required int bookId,
    required String alias,
    required String displayName,
    required String defaultCategory,
  }) async {
    if (kIsWeb) {
      final store = await _loadWebStore();
      (store['shops'] as List<dynamic>).add({
        'id': _nextWebId(store, 'shops'),
        'book_id': bookId,
        'alias': alias.trim().toLowerCase().replaceFirst('@', ''),
        'display_name': displayName.trim(),
        'default_category': defaultCategory.trim(),
      });
      await _saveWebStore();
      return;
    }
    final db = await _dbService.database;
    await db.insert('shops', {
      'book_id': bookId,
      'alias': alias.trim().toLowerCase().replaceFirst('@', ''),
      'display_name': displayName.trim(),
      'default_category': defaultCategory.trim(),
    });
  }

  Future<void> deleteShop(int shopId) async {
    if (kIsWeb) {
      final store = await _loadWebStore();
      (store['shops'] as List<dynamic>).removeWhere((e) => e['id'] == shopId);
      await _saveWebStore();
      return;
    }
    final db = await _dbService.database;
    await db.delete('shops', where: 'id = ?', whereArgs: [shopId]);
  }

  Future<List<RoutineItem>> getRoutines(int bookId) async {
    if (kIsWeb) {
      final store = await _loadWebStore();
      return (store['routines'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .where((r) => r['book_id'] == bookId)
          .map(_mapRoutine)
          .toList();
    }
    final db = await _dbService.database;
    final rows = await db.query(
      'routines',
      where: 'book_id = ?',
      whereArgs: [bookId],
      orderBy: 'day_of_month ASC',
    );
    return rows.map(_mapRoutine).toList();
  }

  Future<void> addRoutine({
    required int bookId,
    required String title,
    required int amount,
    required WalletSource wallet,
    required String categoryName,
    required int dayOfMonth,
    required String noteTemplate,
  }) async {
    if (kIsWeb) {
      final store = await _loadWebStore();
      (store['routines'] as List<dynamic>).add({
        'id': _nextWebId(store, 'routines'),
        'book_id': bookId,
        'title': title.trim(),
        'amount': amount,
        'wallet': wallet.code,
        'category_name': categoryName,
        'day_of_month': dayOfMonth,
        'note_template': noteTemplate.trim(),
      });
      await _saveWebStore();
      return;
    }
    final db = await _dbService.database;
    await db.insert('routines', {
      'book_id': bookId,
      'title': title.trim(),
      'amount': amount,
      'wallet': wallet.code,
      'category_name': categoryName,
      'day_of_month': dayOfMonth,
      'note_template': noteTemplate.trim(),
    });
  }

  Future<void> deleteRoutine(int routineId) async {
    if (kIsWeb) {
      final store = await _loadWebStore();
      (store['routines'] as List<dynamic>)
          .removeWhere((e) => e['id'] == routineId);
      await _saveWebStore();
      return;
    }
    final db = await _dbService.database;
    await db.delete('routines', where: 'id = ?', whereArgs: [routineId]);
  }

  // --- TRANSACTIONS ---
  Future<List<ExpenseTransaction>> getTransactionsForBook(int bookId) async {
    if (kIsWeb) {
      final store = await _loadWebStore();
      final rows = (store['transactions'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .where((r) => r['book_id'] == bookId)
          .toList()
        ..sort((a, b) {
          final cmp = (b['date_ms'] as int).compareTo(a['date_ms'] as int);
          if (cmp != 0) return cmp;
          return (b['id'] as int).compareTo(a['id'] as int);
        });
      return rows.map(_mapTransaction).toList();
    }
    final db = await _dbService.database;
    final rows = await db.query(
      'transactions',
      where: 'book_id = ?',
      whereArgs: [bookId],
      orderBy: 'date_ms DESC, id DESC',
    );
    return rows.map(_mapTransaction).toList();
  }

  Future<void> insertDraftItems({
    required int bookId,
    required List<ParsedDraftItem> items,
  }) async {
    if (items.isEmpty) return;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (kIsWeb) {
      final store = await _loadWebStore();
      final list = store['transactions'] as List<dynamic>;
      for (final item in items) {
        list.add({
          'id': _nextWebId(store, 'transactions'),
          'book_id': bookId,
          'title': item.title,
          'amount': item.amount,
          'wallet': item.wallet.code,
          'tx_type': item.type.code,
          'card_name': item.cardName,
          'category_name': item.categoryName,
          'category_group': item.categoryGroup,
          'date_ms': item.date.millisecondsSinceEpoch,
          'shop_name': item.shopName,
          'receipt_group_id': item.receiptGroupId,
          'raw_line': item.rawLine,
          'created_at': nowMs,
        });
        if (item.cardName != null) {
          final delta = item.type == TransactionType.income
              ? item.amount
              : -item.amount;
          await adjustCardBalanceByName(
            bookId: bookId,
            cardName: item.cardName!,
            delta: delta,
          );
        }
      }
      await _saveWebStore();
      return;
    }

    final db = await _dbService.database;
    final batch = db.batch();
    for (final item in items) {
      batch.insert('transactions', {
        'book_id': bookId,
        'title': item.title,
        'amount': item.amount,
        'wallet': item.wallet.code,
        'tx_type': item.type.code,
        'card_name': item.cardName,
        'category_name': item.categoryName,
        'category_group': item.categoryGroup,
        'date_ms': item.date.millisecondsSinceEpoch,
        'shop_name': item.shopName,
        'receipt_group_id': item.receiptGroupId,
        'raw_line': item.rawLine,
        'created_at': nowMs,
      });
    }
    await batch.commit(noResult: true);

    for (final item in items) {
      if (item.cardName != null) {
        final delta =
            item.type == TransactionType.income ? item.amount : -item.amount;
        await adjustCardBalanceByName(
          bookId: bookId,
          cardName: item.cardName!,
          delta: delta,
        );
      }
    }
  }

  Future<void> updateTransactionCategory({
    required int transactionId,
    required String categoryName,
    required String categoryGroup,
  }) async {
    if (kIsWeb) {
      final store = await _loadWebStore();
      final list =
          (store['transactions'] as List<dynamic>).cast<Map<String, dynamic>>();
      for (final tx in list) {
        if (tx['id'] == transactionId) {
          tx['category_name'] = categoryName;
          tx['category_group'] = categoryGroup;
          break;
        }
      }
      await _saveWebStore();
      return;
    }

    final db = await _dbService.database;
    await db.update(
      'transactions',
      {
        'category_name': categoryName,
        'category_group': categoryGroup,
      },
      where: 'id = ?',
      whereArgs: [transactionId],
    );
  }

  Future<void> deleteTransaction(int transactionId) async {
    if (kIsWeb) {
      final store = await _loadWebStore();
      (store['transactions'] as List<dynamic>)
          .removeWhere((e) => e['id'] == transactionId);
      await _saveWebStore();
      return;
    }

    final db = await _dbService.database;
    await db.delete('transactions', where: 'id = ?', whereArgs: [transactionId]);
  }

  Future<Map<int, BookSummaryCounts>> getBookCounts() async {
    final books = await getBooks();
    final map = <int, BookSummaryCounts>{};

    if (kIsWeb) {
      final store = await _loadWebStore();
      final routines =
          (store['routines'] as List<dynamic>).cast<Map<String, dynamic>>();
      final categories =
          (store['categories'] as List<dynamic>).cast<Map<String, dynamic>>();
      final shops =
          (store['shops'] as List<dynamic>).cast<Map<String, dynamic>>();
      final txs =
          (store['transactions'] as List<dynamic>).cast<Map<String, dynamic>>();

      for (final b in books) {
        final bookTx = txs.where(
          (t) => t['book_id'] == b.id && (t['tx_type'] ?? 'expense') == 'expense',
        );
        final cashSpent = bookTx
            .where((t) => t['wallet'] == 'cash')
            .fold<int>(0, (s, t) => s + (t['amount'] as int));
        final digitalSpent = bookTx
            .where((t) => t['wallet'] == 'digital')
            .fold<int>(0, (s, t) => s + (t['amount'] as int));

        map[b.id] = BookSummaryCounts(
          routines: routines.where((r) => r['book_id'] == b.id).length,
          categories: categories.where((c) => c['book_id'] == b.id).length,
          shops: shops.where((s) => s['book_id'] == b.id).length,
          cashSpent: cashSpent,
          digitalSpent: digitalSpent,
        );
      }
      return map;
    }

    final db = await _dbService.database;
    for (final b in books) {
      final routinesCount = (await db.rawQuery(
            'SELECT COUNT(*) as c FROM routines WHERE book_id = ?',
            [b.id],
          )).first['c'] as int? ??
          0;
      final categoriesCount = (await db.rawQuery(
            'SELECT COUNT(*) as c FROM categories WHERE book_id = ?',
            [b.id],
          )).first['c'] as int? ??
          0;
      final shopsCount = (await db.rawQuery(
            'SELECT COUNT(*) as c FROM shops WHERE book_id = ?',
            [b.id],
          )).first['c'] as int? ??
          0;
      final cashSpent = (await db.rawQuery(
            "SELECT COALESCE(SUM(amount), 0) as s FROM transactions WHERE book_id = ? AND wallet = 'cash' AND tx_type = 'expense'",
            [b.id],
          )).first['s'] as int? ??
          0;
      final digitalSpent = (await db.rawQuery(
            "SELECT COALESCE(SUM(amount), 0) as s FROM transactions WHERE book_id = ? AND wallet = 'digital' AND tx_type = 'expense'",
            [b.id],
          )).first['s'] as int? ??
          0;

      map[b.id] = BookSummaryCounts(
        routines: routinesCount,
        categories: categoriesCount,
        shops: shopsCount,
        cashSpent: cashSpent,
        digitalSpent: digitalSpent,
      );
    }
    return map;
  }

  WalletBook _mapBook(Map<String, Object?> r) {
    return WalletBook(
      id: r['id'] as int,
      name: r['name'] as String,
      kind: BookKind.fromCode(r['kind'] as String?),
      cashBudget: r['cash_budget'] as int,
      digitalBudget: r['digital_budget'] as int,
      budgetStartDay: (r['budget_start_day'] as int?) ?? 1,
      moodCode: (r['mood_code'] as String?) ?? 'midnight_blue',
      createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int),
    );
  }

  WalletCard _mapCard(Map<String, Object?> r) {
    return WalletCard(
      id: r['id'] as int,
      bookId: r['book_id'] as int,
      name: r['name'] as String,
      brandPreset: CardBrandPreset.fromCode(r['brand_preset'] as String?),
      wallet: WalletSource.fromCode(r['wallet'] as String?),
      balance: r['balance'] as int,
      colorHex: r['color_hex'] as int,
      accountHint: r['account_hint'] as String?,
    );
  }

  SubscriptionItem _mapSubscription(Map<String, Object?> r) {
    return SubscriptionItem(
      id: r['id'] as int,
      bookId: r['book_id'] as int,
      name: r['name'] as String,
      amount: r['amount'] as int,
      billingDay: r['billing_day'] as int,
      billingMonthLabel: r['billing_month_label'] as String,
      colorHex: r['color_hex'] as int,
      wallet: WalletSource.fromCode(r['wallet'] as String?),
      cardName: r['card_name'] as String?,
      categoryName: (r['category_name'] as String?) ?? 'Bills & Utilities',
    );
  }

  CategoryItem _mapCategory(Map<String, Object?> r) {
    return CategoryItem(
      id: r['id'] as int,
      bookId: r['book_id'] as int,
      name: r['name'] as String,
      groupName: r['group_name'] as String,
      iconKey: r['icon_key'] as String,
      colorHex: r['color_hex'] as int,
      keywords: (r['keywords'] as String)
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList(),
    );
  }

  ShopAlias _mapShop(Map<String, Object?> r) {
    return ShopAlias(
      id: r['id'] as int,
      bookId: r['book_id'] as int,
      alias: r['alias'] as String,
      displayName: r['display_name'] as String,
      defaultCategoryName: r['default_category'] as String,
    );
  }

  RoutineItem _mapRoutine(Map<String, Object?> r) {
    return RoutineItem(
      id: r['id'] as int,
      bookId: r['book_id'] as int,
      title: r['title'] as String,
      amount: r['amount'] as int,
      wallet: WalletSource.fromCode(r['wallet'] as String?),
      categoryName: r['category_name'] as String,
      dayOfMonth: r['day_of_month'] as int,
      noteTemplate: r['note_template'] as String,
    );
  }

  ExpenseTransaction _mapTransaction(Map<String, Object?> r) {
    return ExpenseTransaction(
      id: r['id'] as int,
      bookId: r['book_id'] as int,
      title: r['title'] as String,
      amount: r['amount'] as int,
      wallet: WalletSource.fromCode(r['wallet'] as String?),
      type: TransactionType.fromCode(r['tx_type'] as String?),
      cardName: r['card_name'] as String?,
      categoryName: r['category_name'] as String,
      categoryGroup: r['category_group'] as String,
      date: DateTime.fromMillisecondsSinceEpoch(r['date_ms'] as int),
      shopName: r['shop_name'] as String?,
      receiptGroupId: r['receipt_group_id'] as String?,
      rawLine: r['raw_line'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int),
    );
  }
}

class BookSummaryCounts {
  const BookSummaryCounts({
    required this.routines,
    required this.categories,
    required this.shops,
    required this.cashSpent,
    required this.digitalSpent,
  });

  final int routines;
  final int categories;
  final int shops;
  final int cashSpent;
  final int digitalSpent;
}
