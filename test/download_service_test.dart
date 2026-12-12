import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:raqmify/core/services/download_service.dart';
import 'package:raqmify/core/utils/pdf_generator.dart';
import 'package:raqmify/models/expense_model.dart';

class _FakeDownloadService implements DownloadService {
  final SavedFile? resultToReturn;
  int saveCallCount = 0;
  String? lastFileName;

  _FakeDownloadService({this.resultToReturn});

  @override
  Future<SavedFile?> savePdf(Uint8List bytes, String fileName) async {
    saveCallCount++;
    lastFileName = fileName;
    return resultToReturn;
  }

  @override
  Future<bool> openPdf(String path) async => true;
}

void main() {
  group('Chunk C5: DownloadService & PDF statement export', () {
    test('buildStatementFileName replaces spaces with underscores and sanitizes', () {
      expect(
        DownloadService.buildStatementFileName('December 2026'),
        'Raqmify_Statement_December_2026.pdf',
      );
      expect(
        DownloadService.buildStatementFileName('  Jan   2027  '),
        'Raqmify_Statement_Jan_2027.pdf',
      );
      expect(
        DownloadService.buildStatementFileName('Q4/2026: Final'),
        'Raqmify_Statement_Q42026_Final.pdf',
      );
      expect(
        DownloadService.buildStatementFileName('   '),
        'Raqmify_Statement_Statement.pdf',
      );
    });

    test('successful save triggers exactly one notification call', () async {
      final fakeSaver = _FakeDownloadService(
        resultToReturn: const SavedFile(
          openPath: '/storage/emulated/0/Download/Raqmify_Statement_December_2026.pdf',
          displayName: 'Raqmify_Statement_December_2026.pdf',
        ),
      );
      var notifyCount = 0;
      String? notifiedName;
      String? notifiedPath;

      final exported = await PdfStatementGenerator.saveStatementToDownloads(
        userName: 'Abdullah',
        userEmail: 'abdullah@hostel.edu.pk',
        expenses: [
          ExpenseModel(
            id: 'e1',
            title: 'Biryani',
            amount: 350,
            category: 'Food',
            date: DateTime(2026, 12, 12),
            paymentMethod: 'Cash',
          ),
        ],
        periodName: 'December 2026',
        statementPeriod: DateTime(2026, 12, 12),
        customBaseFont: pw.Font.helvetica(),
        customBoldFont: pw.Font.helveticaBold(),
        customFontFallback: const [],
        downloadService: fakeSaver,
        notifyDownload: ({required String displayName, required String filePath}) async {
          notifyCount++;
          notifiedName = displayName;
          notifiedPath = filePath;
          return true;
        },
      );

      expect(exported, isNotNull);
      expect(fakeSaver.saveCallCount, 1);
      expect(fakeSaver.lastFileName, 'Raqmify_Statement_December_2026.pdf');
      expect(notifyCount, 1);
      expect(notifiedName, 'Raqmify_Statement_December_2026.pdf');
      expect(
        notifiedPath,
        '/storage/emulated/0/Download/Raqmify_Statement_December_2026.pdf',
      );
    });

    test('failed save triggers zero notifications', () async {
      final failingSaver = _FakeDownloadService(resultToReturn: null);
      var notifyCount = 0;

      final exported = await PdfStatementGenerator.saveStatementToDownloads(
        userName: 'Abdullah',
        userEmail: 'abdullah@hostel.edu.pk',
        expenses: const [],
        periodName: 'December 2026',
        statementPeriod: DateTime(2026, 12, 12),
        customBaseFont: pw.Font.helvetica(),
        customBoldFont: pw.Font.helveticaBold(),
        customFontFallback: const [],
        downloadService: failingSaver,
        notifyDownload: ({required String displayName, required String filePath}) async {
          notifyCount++;
          return true;
        },
      );

      expect(exported, isNull);
      expect(notifyCount, 0);
    });
  });
}
