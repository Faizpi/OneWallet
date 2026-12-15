import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, 'one_wallet_v2.db');
    _db = await openDatabase(
      fullPath,
      version: 3,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return _db!;
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        UPDATE books
        SET cash_budget = 0, digital_budget = 0
        WHERE id NOT IN (SELECT DISTINCT book_id FROM transactions)
          AND (
            (cash_budget = 1500000 AND digital_budget = 1500000)
            OR (cash_budget = 2000000 AND digital_budget = 2000000)
          )
      ''');
    }
    if (oldVersion < 3) {
      // Rename untouched default "Family" book -> "Tabungan" (savings)
      await db.execute('''
        UPDATE books
        SET name = 'Tabungan', kind = 'savings'
        WHERE name = 'Family'
          AND id NOT IN (SELECT DISTINCT book_id FROM transactions)
      ''');
      // Add expanded categories (Hutang, Cicilan, Investasi, etc.) to existing books
      final books = await db.query('books', columns: ['id']);
      for (final b in books) {
        final bid = b['id'] as int;
        await _insertMissingExpandedCategories(db, bid);
      }
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE books (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        kind TEXT NOT NULL,
        cash_budget INTEGER NOT NULL,
        digital_budget INTEGER NOT NULL,
        budget_start_day INTEGER NOT NULL DEFAULT 1,
        mood_code TEXT NOT NULL DEFAULT 'midnight_blue',
        created_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        book_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        group_name TEXT NOT NULL,
        icon_key TEXT NOT NULL,
        color_hex INTEGER NOT NULL,
        keywords TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE shops (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        book_id INTEGER NOT NULL,
        alias TEXT NOT NULL,
        display_name TEXT NOT NULL,
        default_category TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE routines (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        book_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        amount INTEGER NOT NULL,
        wallet TEXT NOT NULL,
        category_name TEXT NOT NULL,
        day_of_month INTEGER NOT NULL,
        note_template TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE cards (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        book_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        brand_preset TEXT NOT NULL,
        wallet TEXT NOT NULL,
        balance INTEGER NOT NULL DEFAULT 0,
        color_hex INTEGER NOT NULL,
        account_hint TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE subscriptions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        book_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        amount INTEGER NOT NULL,
        billing_day INTEGER NOT NULL,
        billing_month_label TEXT NOT NULL,
        color_hex INTEGER NOT NULL,
        wallet TEXT NOT NULL,
        card_name TEXT,
        category_name TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        book_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        amount INTEGER NOT NULL,
        wallet TEXT NOT NULL,
        tx_type TEXT NOT NULL DEFAULT 'expense',
        card_name TEXT,
        category_name TEXT NOT NULL,
        category_group TEXT NOT NULL,
        date_ms INTEGER NOT NULL,
        shop_name TEXT,
        receipt_group_id TEXT,
        raw_line TEXT,
        created_at INTEGER NOT NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_tx_book_date ON transactions (book_id, date_ms DESC)',
    );

    final nowMs = DateTime.now().millisecondsSinceEpoch;

    final personalId = await db.insert('books', {
      'name': 'My Book',
      'kind': 'personal',
      'cash_budget': 0,
      'digital_budget': 0,
      'budget_start_day': 1,
      'mood_code': 'midnight_blue',
      'created_at': nowMs,
    });

    final savingsId = await db.insert('books', {
      'name': 'Tabungan',
      'kind': 'savings',
      'cash_budget': 0,
      'digital_budget': 0,
      'budget_start_day': 1,
      'mood_code': 'forest',
      'created_at': nowMs,
    });

    await _seedBookDefaults(db, personalId);
    await _seedBookDefaults(db, savingsId);
  }

  Future<void> seedDefaultsForNewBook(Database db, int bookId) async {
    await _seedBookDefaults(db, bookId);
  }

  Future<void> _seedBookDefaults(Database db, int bookId) async {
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
      ...expandedCategories,
    ];

    for (final cat in defaultCategories) {
      await db.insert('categories', {'book_id': bookId, ...cat});
    }

    for (final shop in [
      {'alias': 'indo', 'display_name': 'Indomaret', 'default_category': 'Groceries'},
      {'alias': 'alfa', 'display_name': 'Alfamart', 'default_category': 'Groceries'},
      {'alias': 'sari', 'display_name': 'Toko Kelontong Sari', 'default_category': 'Groceries'},
      {'alias': 'spbu', 'display_name': 'Pertamina SPBU', 'default_category': 'Fuel'},
    ]) {
      await db.insert('shops', {'book_id': bookId, ...shop});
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
      await db.insert('routines', {'book_id': bookId, ...r});
    }

    // Starter Bank & E-Wallet cards (balance starts honestly at 0 until set/topped up)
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
      await db.insert('cards', {'book_id': bookId, ...card});
    }
  }

  static const List<Map<String, Object>> expandedCategories = [
    {
      'name': 'Hutang & Pinjaman',
      'group_name': 'Hutang & Cicilan',
      'icon_key': 'debt',
      'color_hex': 0xFFE65A65,
      'keywords':
          'hutang,utang,pinjam,pinjaman,kasbon,bayar utang,bayar hutang,talangin',
    },
    {
      'name': 'Cicilan & Paylater',
      'group_name': 'Hutang & Cicilan',
      'icon_key': 'installment',
      'color_hex': 0xFFF07B4A,
      'keywords':
          'cicilan,kpr,kredit,paylater,spaylater,kredivo,akulaku,kartu kredit,cc,angsuran,leasing',
    },
    {
      'name': 'Tabungan & Investasi',
      'group_name': 'Investasi',
      'icon_key': 'investment',
      'color_hex': 0xFF22C58B,
      'keywords':
          'nabung,tabungan,investasi,reksadana,saham,bibit,stockbit,emas,antam,pegadaian,deposito,sbn,obligasi,ajaib,pluang,crypto',
    },
    {
      'name': 'Hiburan & Hobi',
      'group_name': 'Lifestyle',
      'icon_key': 'entertainment',
      'color_hex': 0xFFA77BFF,
      'keywords':
          'bioskop,nonton,xxi,cgv,game,topup,steam,konser,karaoke,biliar,gym,olahraga,futsal,badminton,google ai,claude,canva,disney',
    },
    {
      'name': 'Pendidikan',
      'group_name': 'Pendidikan',
      'icon_key': 'education',
      'color_hex': 0xFF4BA3F5,
      'keywords':
          'kursus,les,kuliah,ukt,spp,sekolah,seminar,udemy,coursera,sertifikasi,alat tulis',
    },
    {
      'name': 'Keluarga & Donasi',
      'group_name': 'Sosial',
      'icon_key': 'family',
      'color_hex': 0xFFEC729C,
      'keywords':
          'ortu,orang tua,ibu,ayah,mama,papa,zakat,infaq,sedekah,donasi,kado,hadiah,kondangan,sumbangan,kiriman',
    },
    {
      'name': 'Pajak & Admin',
      'group_name': 'Keuangan',
      'icon_key': 'tax',
      'color_hex': 0xFF7B8CA3,
      'keywords':
          'pajak,pbb,stnk,sim,biaya admin,admin bank,transfer fee,materai,asuransi',
    },
    {
      'name': 'Perjalanan & Liburan',
      'group_name': 'Travel',
      'icon_key': 'travel',
      'color_hex': 0xFF38BDF8,
      'keywords':
          'hotel,tiket,pesawat,kereta api,kai,travel,liburan,staycation,penginapan,wisata',
    },
    {
      'name': 'Elektronik & Servis',
      'group_name': 'Lifestyle',
      'icon_key': 'electronics',
      'color_hex': 0xFF6C8EF5,
      'keywords':
          'servis,service,hp,laptop,aksesoris,casing,tempered glass,mouse,keyboard,elektronik,gadget',
    },
  ];

  Future<void> _insertMissingExpandedCategories(Database db, int bookId) async {
    final existing = await db.query(
      'categories',
      columns: ['name'],
      where: 'book_id = ?',
      whereArgs: [bookId],
    );
    final names =
        existing.map((r) => (r['name'] as String).toLowerCase()).toSet();
    for (final cat in expandedCategories) {
      final n = (cat['name'] as String).toLowerCase();
      if (!names.contains(n)) {
        await db.insert('categories', {'book_id': bookId, ...cat});
      }
    }
  }
}
