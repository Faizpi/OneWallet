import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import '../../domain/models/wallet_models.dart';
import 'excel_file_saver.dart';

class ExcelExportResult {
  const ExcelExportResult({
    required this.fileName,
    required this.savedPath,
    required this.transactionCount,
  });

  final String fileName;
  final String savedPath;
  final int transactionCount;
}

class ExcelExportService {
  static final ExcelExportService instance = ExcelExportService._();
  ExcelExportService._();

  Uint8List buildWorkbookBytes({
    required WalletBook book,
    required List<ExpenseTransaction> transactions,
    required List<WalletCard> cards,
    required List<SubscriptionItem> subscriptions,
  }) {
    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
    excel.rename(defaultSheet, 'Ringkasan');

    final headerStyle = CellStyle(
      bold: true,
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      backgroundColorHex: ExcelColor.fromHexString('#1B365D'),
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
    );
    final titleStyle = CellStyle(
      bold: true,
      fontSize: 14,
      fontColorHex: ExcelColor.fromHexString('#111827'),
    );
    final sectionStyle = CellStyle(
      bold: true,
      fontSize: 11,
      fontColorHex: ExcelColor.fromHexString('#1B365D'),
      backgroundColorHex: ExcelColor.fromHexString('#E8EFF8'),
    );
    final totalStyle = CellStyle(
      bold: true,
      fontColorHex: ExcelColor.fromHexString('#111827'),
      backgroundColorHex: ExcelColor.fromHexString('#EDF2F7'),
    );
    final incomeStyle = CellStyle(
      bold: true,
      fontColorHex: ExcelColor.fromHexString('#15803D'),
    );
    final expenseStyle = CellStyle(
      fontColorHex: ExcelColor.fromHexString('#B91C1C'),
    );

    final now = DateTime.now();
    final dateFmt = DateFormat('dd MMM yyyy');

    final totalIncome = transactions
        .where((t) => t.isIncome)
        .fold<int>(0, (s, t) => s + t.amount);
    final totalExpense = transactions
        .where((t) => !t.isIncome)
        .fold<int>(0, (s, t) => s + t.amount);
    final netCashflow = totalIncome - totalExpense;
    final totalCardBal = cards.fold<int>(0, (s, c) => s + c.balance);
    final totalBills = subscriptions.fold<int>(0, (s, b) => s + b.amount);

    // =========================================================================
    // SHEET 1: RINGKASAN
    // =========================================================================
    final summary = excel['Ringkasan'];
    summary.setColumnWidth(0, 28);
    summary.setColumnWidth(1, 22);
    summary.setColumnWidth(2, 18);
    summary.setColumnWidth(3, 16);

    _setCell(summary, 0, 0, TextCellValue('LAPORAN KEUANGAN ONEWALLET'), titleStyle);
    _setCell(summary, 0, 1, TextCellValue('Buku: ${book.name} (${book.kind.label})'));
    _setCell(summary, 0, 2, TextCellValue('Diekspor: ${dateFmt.format(now)}'));

    _setCell(summary, 0, 4, TextCellValue('RINGKASAN ARUS KAS'), sectionStyle);
    _setCell(summary, 1, 4, TextCellValue('NOMINAL (RP)'), sectionStyle);

    final kpiRows = [
      ('Total Pemasukan', totalIncome, incomeStyle),
      ('Total Pengeluaran', totalExpense, expenseStyle),
      ('Selisih Bersih (Net)', netCashflow, totalStyle),
      ('Budget Tunai', book.cashBudget, null),
      ('Budget Digital', book.digitalBudget, null),
      ('Total Saldo Kartu', totalCardBal, null),
      ('Tagihan Bulanan (Bills)', totalBills, null),
    ];

    for (var i = 0; i < kpiRows.length; i++) {
      final rowIdx = 5 + i;
      _setCell(summary, 0, rowIdx, TextCellValue(kpiRows[i].$1));
      _setCell(
        summary,
        1,
        rowIdx,
        IntCellValue(kpiRows[i].$2),
        kpiRows[i].$3,
      );
    }

    // Category Breakdown Table
    const catStartRow = 14;
    _setCell(summary, 0, catStartRow, TextCellValue('KATEGORI PENGELUARAN'), headerStyle);
    _setCell(summary, 1, catStartRow, TextCellValue('GRUP'), headerStyle);
    _setCell(summary, 2, catStartRow, TextCellValue('TRANSAKSI'), headerStyle);
    _setCell(summary, 3, catStartRow, TextCellValue('TOTAL (RP)'), headerStyle);

    final Map<String, ({String group, int count, int sum})> catMap = {};
    for (final tx in transactions.where((t) => !t.isIncome)) {
      final prev = catMap[tx.categoryName];
      catMap[tx.categoryName] = (
        group: tx.categoryGroup,
        count: (prev?.count ?? 0) + 1,
        sum: (prev?.sum ?? 0) + tx.amount,
      );
    }
    final sortedCats = catMap.entries.toList()
      ..sort((a, b) => b.value.sum.compareTo(a.value.sum));

    for (var i = 0; i < sortedCats.length; i++) {
      final r = catStartRow + 1 + i;
      final e = sortedCats[i];
      _setCell(summary, 0, r, TextCellValue(e.key));
      _setCell(summary, 1, r, TextCellValue(e.value.group));
      _setCell(summary, 2, r, IntCellValue(e.value.count));
      _setCell(summary, 3, r, IntCellValue(e.value.sum));
    }

    // =========================================================================
    // SHEET 2: TRANSAKSI
    // =========================================================================
    final txSheet = excel['Transaksi'];
    final txHeaders = [
      'No',
      'Tanggal',
      'Tipe',
      'Keterangan',
      'Kategori',
      'Grup',
      'Dompet',
      'Kartu',
      'Toko',
      'Nominal (Rp)',
    ];
    final txWidths = [6.0, 14.0, 13.0, 26.0, 20.0, 16.0, 11.0, 14.0, 16.0, 18.0];
    for (var c = 0; c < txHeaders.length; c++) {
      txSheet.setColumnWidth(c, txWidths[c]);
      _setCell(txSheet, c, 0, TextCellValue(txHeaders[c]), headerStyle);
    }

    final sortedTx = [...transactions]
      ..sort((a, b) => b.date.compareTo(a.date));

    for (var i = 0; i < sortedTx.length; i++) {
      final tx = sortedTx[i];
      final r = i + 1;
      _setCell(txSheet, 0, r, IntCellValue(i + 1));
      _setCell(txSheet, 1, r, TextCellValue(dateFmt.format(tx.date)));
      _setCell(
        txSheet,
        2,
        r,
        TextCellValue(tx.isIncome ? 'Pemasukan' : 'Pengeluaran'),
        tx.isIncome ? incomeStyle : expenseStyle,
      );
      _setCell(txSheet, 3, r, TextCellValue(tx.title));
      _setCell(txSheet, 4, r, TextCellValue(tx.categoryName));
      _setCell(txSheet, 5, r, TextCellValue(tx.categoryGroup));
      _setCell(txSheet, 6, r, TextCellValue(tx.wallet.label));
      _setCell(txSheet, 7, r, TextCellValue(tx.cardName ?? '-'));
      _setCell(txSheet, 8, r, TextCellValue(tx.shopName ?? '-'));
      _setCell(
        txSheet,
        9,
        r,
        IntCellValue(tx.isIncome ? tx.amount : -tx.amount),
        tx.isIncome ? incomeStyle : expenseStyle,
      );
    }

    final totalRow = sortedTx.length + 1;
    _setCell(txSheet, 3, totalRow, TextCellValue('TOTAL BERSIH'), totalStyle);
    _setCell(txSheet, 9, totalRow, IntCellValue(netCashflow), totalStyle);

    // =========================================================================
    // SHEET 3: KARTU & BILLS
    // =========================================================================
    final assetsSheet = excel['Kartu & Bills'];
    assetsSheet.setColumnWidth(0, 24);
    assetsSheet.setColumnWidth(1, 16);
    assetsSheet.setColumnWidth(2, 18);
    assetsSheet.setColumnWidth(3, 16);

    _setCell(assetsSheet, 0, 0, TextCellValue('DAFTAR KARTU & ASET'), headerStyle);
    _setCell(assetsSheet, 1, 0, TextCellValue('DOMPET'), headerStyle);
    _setCell(assetsSheet, 2, 0, TextCellValue('SALDO (RP)'), headerStyle);

    for (var i = 0; i < cards.length; i++) {
      final c = cards[i];
      _setCell(assetsSheet, 0, i + 1, TextCellValue(c.name));
      _setCell(assetsSheet, 1, i + 1, TextCellValue(c.wallet.label));
      _setCell(assetsSheet, 2, i + 1, IntCellValue(c.balance));
    }
    final cardTotalRow = cards.length + 1;
    _setCell(assetsSheet, 0, cardTotalRow, TextCellValue('TOTAL SALDO KARTU'), totalStyle);
    _setCell(assetsSheet, 2, cardTotalRow, IntCellValue(totalCardBal), totalStyle);

    final billsHeaderRow = cardTotalRow + 3;
    _setCell(assetsSheet, 0, billsHeaderRow, TextCellValue('TAGIHAN & BILLS'), headerStyle);
    _setCell(assetsSheet, 1, billsHeaderRow, TextCellValue('JATUH TEMPO'), headerStyle);
    _setCell(assetsSheet, 2, billsHeaderRow, TextCellValue('BIAYA / BULAN (RP)'), headerStyle);
    _setCell(assetsSheet, 3, billsHeaderRow, TextCellValue('SUMBER KARTU'), headerStyle);

    for (var i = 0; i < subscriptions.length; i++) {
      final b = subscriptions[i];
      final r = billsHeaderRow + 1 + i;
      _setCell(assetsSheet, 0, r, TextCellValue(b.name));
      _setCell(assetsSheet, 1, r, TextCellValue('Tanggal ${b.billingDay}'));
      _setCell(assetsSheet, 2, r, IntCellValue(b.amount));
      _setCell(assetsSheet, 3, r, TextCellValue(b.cardName ?? b.wallet.label));
    }
    final billTotalRow = billsHeaderRow + 1 + subscriptions.length;
    _setCell(assetsSheet, 0, billTotalRow, TextCellValue('TOTAL BILLS / BULAN'), totalStyle);
    _setCell(assetsSheet, 2, billTotalRow, IntCellValue(totalBills), totalStyle);

    final encoded = excel.encode();
    if (encoded == null) {
      throw StateError('Gagal membuat berkas Excel (.xlsx)');
    }
    return Uint8List.fromList(encoded);
  }

  Future<ExcelExportResult> exportBookReport({
    required WalletBook book,
    required List<ExpenseTransaction> transactions,
    required List<WalletCard> cards,
    required List<SubscriptionItem> subscriptions,
  }) async {
    final now = DateTime.now();
    final stampFmt = DateFormat('yyyyMMdd_HHmm');
    final bytes = buildWorkbookBytes(
      book: book,
      transactions: transactions,
      cards: cards,
      subscriptions: subscriptions,
    );

    final safeBook = book.name
        .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final fileName =
        'OneWallet_${safeBook.isEmpty ? 'Laporan' : safeBook}_${stampFmt.format(now)}.xlsx';

    final savedPath = await saveAndShareExcelFile(
      bytes: bytes,
      fileName: fileName,
      shareText: 'Laporan Keuangan OneWallet - ${book.name}',
    );

    return ExcelExportResult(
      fileName: fileName,
      savedPath: savedPath,
      transactionCount: transactions.length,
    );
  }

  void _setCell(
    Sheet sheet,
    int col,
    int row,
    CellValue value, [
    CellStyle? style,
  ]) {
    final cell = sheet.cell(
      CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row),
    );
    cell.value = value;
    if (style != null) {
      cell.cellStyle = style;
    }
  }
}
