import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../../models/expense_model.dart';
import '../logic/money.dart';
import '../services/download_service.dart';
import '../services/push_notification_service.dart';
import '../theme/app_palette.dart';
import '../widgets/raqmify_action.dart';
import 'currency_formatter.dart';

class ExportedStatementResult {
  final SavedFile savedFile;
  final Uint8List pdfBytes;

  const ExportedStatementResult({
    required this.savedFile,
    required this.pdfBytes,
  });
}

class PdfStatementGenerator {
  /// Generates a monthly statement PDF with accurate daily average,
  /// integer paisa precision, and Urdu/Arabic non-Latin font fallbacks (F4).
  static Future<Uint8List> generateMonthlyStatement({
    required String userName,
    required String userEmail,
    required List<ExpenseModel> expenses,
    required String periodName,
    DateTime? statementPeriod,
    pw.Font? customBaseFont,
    pw.Font? customBoldFont,
    List<pw.Font>? customFontFallback,
  }) async {
    // 1. Calculate Period and Daily Average (F4)
    final period = statementPeriod ?? DateTime.now();
    final now = DateTime.now();
    final bool isCurrentMonth =
        period.year == now.year && period.month == now.month;

    final int daysInPeriod;
    if (isCurrentMonth) {
      daysInPeriod = now.day > 0 ? now.day : 1;
    } else {
      // Total days in that specific calendar month
      daysInPeriod = DateTime(period.year, period.month + 1, 0).day;
    }

    // Money calculation (S7)
    final totalSpendMoney = expenses.fold(
      Money.zero(),
      (sum, e) => sum + Money.parse(e.amount),
    );
    final dailyAvgPaisa = (totalSpendMoney.paisa / (daysInPeriod > 0 ? daysInPeriod : 1)).round();
    final dailyAvgMoney = Money.fromPaisa(dailyAvgPaisa);

    // 2. Load Fonts & Fallbacks (F4)
    pw.Font baseFont;
    pw.Font boldFont;
    List<pw.Font> fontFallbacks = [];

    if (customBaseFont != null) {
      baseFont = customBaseFont;
      boldFont = customBoldFont ?? customBaseFont;
      fontFallbacks = customFontFallback ?? [];
    } else {
      try {
        final outfitBytes = await rootBundle.load('assets/fonts/Outfit-Variable.ttf');
        baseFont = pw.Font.ttf(outfitBytes);
        boldFont = baseFont;
      } catch (_) {
        baseFont = pw.Font.helvetica();
        boldFont = pw.Font.helveticaBold();
      }

      try {
        final urduBytes = await rootBundle.load('assets/fonts/NotoSansArabic.ttf');
        fontFallbacks.add(pw.Font.ttf(urduBytes));
      } catch (_) {
        try {
          final urduBytes2 = await rootBundle.load('assets/fonts/NotoNastaliqUrdu.ttf');
          fontFallbacks.add(pw.Font.ttf(urduBytes2));
        } catch (_) {}
      }
    }

    final pdfTheme = pw.ThemeData.withFont(
      base: baseFont,
      bold: boldFont,
      fontFallback: fontFallbacks,
    );

    final pdf = pw.Document(theme: pdfTheme);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (pw.Context context) {
          if (context.pageNumber == 1) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Raqmify',
                          style: pw.TextStyle(
                            fontSize: 26,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColor.fromHex('#0B3D34'),
                          ),
                        ),
                        pw.Text(
                          'Your money, your control.',
                          style: pw.TextStyle(
                            fontSize: 11,
                            color: PdfColor.fromHex('#6B7280'),
                          ),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          'MONTHLY STATEMENT',
                          style: pw.TextStyle(
                            fontSize: 13,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColor.fromHex('#0B3D34'),
                          ),
                        ),
                        pw.Text(
                          periodName,
                          style: pw.TextStyle(
                            fontSize: 11,
                            color: PdfColor.fromHex('#101817'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                pw.SizedBox(height: 12),
                pw.Divider(color: PdfColor.fromHex('#0B3D34'), thickness: 1.5),
                pw.SizedBox(height: 12),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Account Holder: $userName',
                            style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
                        pw.SizedBox(height: 3),
                        pw.Text('Email: $userEmail',
                            style: const pw.TextStyle(color: PdfColors.grey700, fontSize: 10)),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          'Generated On: ${DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now())}',
                          style: const pw.TextStyle(color: PdfColors.grey700, fontSize: 10),
                        ),
                      ],
                    ),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: pw.BoxDecoration(
                        color: PdfColor.fromHex('#E8F5F2'),
                        borderRadius: pw.BorderRadius.circular(8),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Text(
                            'Total Spend: ${CurrencyFormatter.format(totalSpendMoney)}',
                            style: pw.TextStyle(
                              fontSize: 12,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColor.fromHex('#0B3D34'),
                            ),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            'Daily Average: ${CurrencyFormatter.format(dailyAvgMoney)}',
                            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey800),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            'Transactions: ${expenses.length}',
                            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey800),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 16),
              ],
            );
          } else {
            return pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 12),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Raqmify - $periodName',
                      style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
                  pw.Text('Account: $userName',
                      style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
                ],
              ),
            );
          }
        },
        footer: (pw.Context context) {
          return pw.Container(
            margin: const pw.EdgeInsets.only(top: 12),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Notice: Raqmify retention stores active records for 60 days before archiving.',
                  style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
                ),
                pw.Text(
                  'Page ${context.pageNumber} of ${context.pagesCount}',
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                ),
              ],
            ),
          );
        },
        build: (pw.Context context) => [
          pw.Text(
            'Itemized Transaction Log (${expenses.length} Records)',
            style: pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromHex('#0B3D34'),
            ),
          ),
          pw.SizedBox(height: 8),
          if (expenses.isEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 24),
              child: pw.Center(
                child: pw.Text(
                  'No transactions found for this period.',
                  style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 11),
                ),
              ),
            )
          else
            pw.TableHelper.fromTextArray(
              border: pw.TableBorder.all(color: PdfColor.fromHex('#E5E7EB'), width: 0.6),
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromHex('#0B3D34'),
                fontSize: 10,
              ),
              headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#F7F8F6')),
              cellHeight: 22,
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.center,
                3: pw.Alignment.center,
                4: pw.Alignment.centerRight,
              },
              headers: ['Date', 'Title', 'Category', 'Method', 'Amount'],
              data: expenses.map((e) {
                return [
                  DateFormat('dd/MM/yyyy').format(e.date),
                  e.title,
                  e.category,
                  e.paymentMethod,
                  CurrencyFormatter.format(e.amount),
                ];
              }).toList(),
            ),
        ],
      ),
    );

    return pdf.save();
  }

  /// Generates the monthly statement PDF, saves it to Downloads via [DownloadService],
  /// and triggers a single local download notification on success.
  static Future<ExportedStatementResult?> saveStatementToDownloads({
    required String userName,
    required String userEmail,
    required List<ExpenseModel> expenses,
    required String periodName,
    DateTime? statementPeriod,
    pw.Font? customBaseFont,
    pw.Font? customBoldFont,
    List<pw.Font>? customFontFallback,
    DownloadService? downloadService,
    Future<bool> Function({
      required String displayName,
      required String filePath,
    })? notifyDownload,
  }) async {
    final pdfBytes = await generateMonthlyStatement(
      userName: userName,
      userEmail: userEmail,
      expenses: expenses,
      periodName: periodName,
      statementPeriod: statementPeriod,
      customBaseFont: customBaseFont,
      customBoldFont: customBoldFont,
      customFontFallback: customFontFallback,
    );

    final fileName = DownloadService.buildStatementFileName(periodName);
    final saver = downloadService ?? DownloadService();
    final savedFile = await saver.savePdf(pdfBytes, fileName);
    if (savedFile == null) {
      return null;
    }

    try {
      final notify = notifyDownload ?? PushNotificationService().showDownloadNotification;
      await notify(
        displayName: savedFile.displayName,
        filePath: savedFile.openPath,
      );
    } catch (_) {
      // Permission denial or notification failure must not fail the saved file.
    }

    return ExportedStatementResult(
      savedFile: savedFile,
      pdfBytes: pdfBytes,
    );
  }

  /// Full UI export flow: runs [runWithRise] while generating and saving to Downloads,
  /// fires the local notification on success, and shows a snackbar with Open and Share actions.
  static Future<void> printOrShareStatement(
    BuildContext context, {
    required String userName,
    required String userEmail,
    required List<ExpenseModel> expenses,
    required String periodName,
    DateTime? statementPeriod,
    DownloadService? downloadService,
  }) async {
    ExportedStatementResult? exported;
    final ok = await runWithRise(
      context,
      () async {
        try {
          exported = await saveStatementToDownloads(
            userName: userName,
            userEmail: userEmail,
            expenses: expenses,
            periodName: periodName,
            statementPeriod: statementPeriod,
            downloadService: downloadService,
          );
          return exported != null;
        } catch (_) {
          return false;
        }
      },
      message: 'Preparing statement',
      showSuccess: false,
    );

    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final palette = AppPalette.of(context);
    messenger.clearSnackBars();

    if (ok && exported != null) {
      final saved = exported!.savedFile;
      final bytes = exported!.pdfBytes;
      final saver = downloadService ?? DownloadService();

      messenger.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 6),
          behavior: SnackBarBehavior.floating,
          backgroundColor: palette.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: palette.border),
          ),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          content: Row(
            children: [
              Expanded(
                child: Text(
                  'Statement saved to Downloads',
                  style: TextStyle(
                    color: palette.text,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: palette.primary,
                  minimumSize: const Size(48, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: () {
                  messenger.hideCurrentSnackBar();
                  saver.openPdf(saved.openPath);
                },
                child: const Text('Open'),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: palette.primary,
                  minimumSize: const Size(48, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: () {
                  messenger.hideCurrentSnackBar();
                  Printing.sharePdf(
                    bytes: bytes,
                    filename: saved.displayName,
                  );
                },
                child: const Text('Share'),
              ),
            ],
          ),
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Could not save statement. Please try again.',
            style: TextStyle(color: palette.onPrimary),
          ),
          backgroundColor: palette.error,
        ),
      );
    }
  }
}
