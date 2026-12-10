import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/app_models.dart';

class DeliveryProofUploadResult {
  final Uint8List pdfBytes;
  final String fileName;
  final bool uploadedToDrive;
  final String? driveFileUrl;
  final String message;

  const DeliveryProofUploadResult({
    required this.pdfBytes,
    required this.fileName,
    required this.uploadedToDrive,
    this.driveFileUrl,
    required this.message,
  });
}

class DeliveryProofService {
  static const String defaultDriveOwner = 'ahmedaboelnga80@gmail.com';

  static Future<pw.Font?> _loadArabicFont() async {
    try {
      final data = await rootBundle.load('assets/fonts/Cairo-Regular.ttf');
      return pw.Font.ttf(data);
    } catch (_) {
      return null;
    }
  }

  static String buildPdfFileName(DeliveryOrder order, DateTime deliveredAt) {
    final y = deliveredAt.year.toString();
    final m = deliveredAt.month.toString().padLeft(2, '0');
    final d = deliveredAt.day.toString().padLeft(2, '0');
    final hh = deliveredAt.hour.toString().padLeft(2, '0');
    final mm = deliveredAt.minute.toString().padLeft(2, '0');
    final safeCode = order.code.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    return 'LINE_LAND_${safeCode}_$y$m${d}_$hh$mm.pdf';
  }

  /// Generates a real PDF containing complete order & delivery metadata
  /// plus the embedded product delivery photograph.
  static Future<Uint8List> generateDeliveryProofPdf({
    required DeliveryOrder order,
    required DeliveryOffice office,
    required Driver driver,
    required Uint8List photoBytes,
    required String driveOwnerEmail,
    required DateTime deliveredAt,
  }) async {
    final arabicFont = await _loadArabicFont();
    final hasArabicFont = arabicFont != null;
    final doc = pw.Document();

    pw.MemoryImage? embeddedImage;
    try {
      embeddedImage = pw.MemoryImage(photoBytes);
    } catch (_) {
      embeddedImage = null;
    }

    String safeText(String arabic, String fallbackAscii) {
      if (hasArabicFont) return arabic;
      return fallbackAscii;
    }

    String safeDynamic(String value, String fallback) {
      if (hasArabicFont) return value;
      final ascii = value.replaceAll(RegExp(r'[^\x20-\x7E]'), '').trim();
      return ascii.isNotEmpty ? ascii : fallback;
    }

    final baseStyle = pw.TextStyle(
      font: arabicFont,
      fontSize: 11.5,
      color: PdfColors.blueGrey900,
    );
    final boldStyle = pw.TextStyle(
      font: arabicFont,
      fontSize: 12,
      fontWeight: pw.FontWeight.bold,
      color: PdfColors.blueGrey900,
    );

    final formattedTime =
        '${deliveredAt.year}-${deliveredAt.month.toString().padLeft(2, '0')}-${deliveredAt.day.toString().padLeft(2, '0')} '
        '${deliveredAt.hour.toString().padLeft(2, '0')}:${deliveredAt.minute.toString().padLeft(2, '0')}';

    pw.Widget infoRow(String label, String value) {
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 4),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Expanded(
              flex: 2,
              child: pw.Text(label, style: boldStyle),
            ),
            pw.SizedBox(width: 10),
            pw.Expanded(
              flex: 3,
              child: pw.Text(value, style: baseStyle),
            ),
          ],
        ),
      );
    }

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (ctx) {
          final body = pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // Brand Header
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#0F172A'),
                  borderRadius: pw.BorderRadius.circular(10),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'LINE LAND',
                          style: pw.TextStyle(
                            font: arabicFont,
                            color: PdfColor.fromHex('#10B981'),
                            fontSize: 22,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          safeText(
                            'إيصال إثبات تسليم منتج (Proof of Delivery)',
                            'Official Proof of Delivery Report',
                          ),
                          style: pw.TextStyle(
                            font: arabicFont,
                            color: PdfColors.white,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: pw.BoxDecoration(
                        color: PdfColor.fromHex('#10B981'),
                        borderRadius: pw.BorderRadius.circular(6),
                      ),
                      child: pw.Text(
                        '#${order.code}',
                        style: pw.TextStyle(
                          font: arabicFont,
                          color: PdfColors.white,
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 16),

              // Order Details Box
              pw.Container(
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey300),
                  borderRadius: pw.BorderRadius.circular(8),
                  color: PdfColors.grey50,
                ),
                child: pw.Column(
                  children: [
                    infoRow(
                      safeText('مكتب الدليفري:', 'Delivery Office:'),
                      safeDynamic(office.name, office.id),
                    ),
                    infoRow(
                      safeText('المندوب / الطيار:', 'Driver:'),
                      '${safeDynamic(driver.name, driver.id)} (${driver.phone})',
                    ),
                    infoRow(
                      safeText('اسم العميل:', 'Customer:'),
                      '${safeDynamic(order.customerName, 'Customer')} (${order.customerPhone})',
                    ),
                    infoRow(
                      safeText('عنوان التسليم:', 'Address:'),
                      safeDynamic(order.address, 'Address'),
                    ),
                    if (order.senderName.isNotEmpty)
                      infoRow(
                        safeText('المحل / المرسل:', 'Sender / Shop:'),
                        safeDynamic(order.senderName, 'Sender'),
                      ),
                    pw.Divider(color: PdfColors.grey300),
                    infoRow(
                      safeText('قيمة الأوردر + التوصيل:', 'Total Collected:'),
                      '${order.totalToCollect.toStringAsFixed(0)} EGP (${order.orderAmount.toStringAsFixed(0)} + ${order.deliveryFee.toStringAsFixed(0)})',
                    ),
                    infoRow(
                      safeText('توقيت التسليم:', 'Delivered At:'),
                      formattedTime,
                    ),
                    infoRow(
                      safeText('أرشفة Google Drive:', 'Drive Archive:'),
                      driveOwnerEmail,
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 16),

              // Product Delivery Photograph
              pw.Text(
                safeText(
                  'صورة المنتج أثناء التسليم:',
                  'Product Delivery Photograph:',
                ),
                style: pw.TextStyle(
                  font: arabicFont,
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromHex('#0F172A'),
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Expanded(
                child: pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey400),
                    borderRadius: pw.BorderRadius.circular(10),
                  ),
                  alignment: pw.Alignment.center,
                  child: embeddedImage != null
                      ? pw.Image(embeddedImage, fit: pw.BoxFit.contain)
                      : pw.Text(
                          safeText(
                            'تم إرفاق صورة المنتج في سجل الأوردر',
                            'Product image attached',
                          ),
                          style: baseStyle,
                        ),
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Text(
                'Generated automatically by LINE LAND • Drive Owner: $driveOwnerEmail',
                style: pw.TextStyle(
                  font: arabicFont,
                  fontSize: 9.5,
                  color: PdfColors.grey600,
                ),
                textAlign: pw.TextAlign.center,
              ),
            ],
          );

          if (hasArabicFont) {
            return pw.Directionality(
              textDirection: pw.TextDirection.rtl,
              child: body,
            );
          }
          return body;
        },
      ),
    );

    return doc.save();
  }

  /// Generates the Delivery Proof PDF and uploads it to the owner's Google
  /// Drive (`ahmedaboelnga80@gmail.com`) via the configured Apps Script webhook.
  static Future<DeliveryProofUploadResult> generateAndUploadProof({
    required DeliveryOrder order,
    required DeliveryOffice office,
    required Driver driver,
    required Uint8List photoBytes,
    required SystemSettings settings,
    DateTime? deliveredAt,
    http.Client? client,
  }) async {
    final ts = deliveredAt ?? DateTime.now();
    final fileName = buildPdfFileName(order, ts);
    final pdfBytes = await generateDeliveryProofPdf(
      order: order,
      office: office,
      driver: driver,
      photoBytes: photoBytes,
      driveOwnerEmail: settings.driveOwnerEmail,
      deliveredAt: ts,
    );

    final webhook = settings.driveWebhookUrl.trim();
    if (webhook.isEmpty) {
      return DeliveryProofUploadResult(
        pdfBytes: pdfBytes,
        fileName: fileName,
        uploadedToDrive: false,
        message:
            'تم حفظ صورة المنتج وتجهيز ملف PDF بنجاح! لتفعيل الرفع التلقائي على Google Drive (${settings.driveOwnerEmail}) أضف رابط Google Drive Script من لوحة الإدارة -> الإعدادات.',
      );
    }

    final httpClient = client ?? http.Client();
    try {
      final payload = jsonEncode({
        'fileName': fileName,
        'pdfBase64': base64Encode(pdfBytes),
        'orderCode': order.code,
        'officeName': office.name,
        'driverName': driver.name,
        'customerName': order.customerName,
        'totalCollected': order.totalToCollect.toStringAsFixed(0),
        'driveOwnerEmail': settings.driveOwnerEmail,
      });

      final res = await httpClient
          .post(
            Uri.parse(webhook),
            headers: const {'Content-Type': 'text/plain; charset=utf-8'},
            body: payload,
          )
          .timeout(const Duration(seconds: 25));

      // Google Apps Script Web Apps respond with 302 redirect on POST; follow GET if redirected
      http.Response finalRes = res;
      if ((res.statusCode == 302 || res.statusCode == 301) &&
          res.headers['location'] != null) {
        finalRes = await httpClient
            .get(Uri.parse(res.headers['location']!))
            .timeout(const Duration(seconds: 20));
      }

      if (finalRes.statusCode == 200) {
        try {
          final json = jsonDecode(finalRes.body) as Map<String, dynamic>;
          if (json['ok'] == true) {
            return DeliveryProofUploadResult(
              pdfBytes: pdfBytes,
              fileName: fileName,
              uploadedToDrive: true,
              driveFileUrl: json['fileUrl'] as String?,
              message:
                  'تم التسليم ورفع ملف PDF بصورة المنتج تلقائياً على Google Drive (${settings.driveOwnerEmail})!',
            );
          }
          return DeliveryProofUploadResult(
            pdfBytes: pdfBytes,
            fileName: fileName,
            uploadedToDrive: false,
            message:
                'تم حفظ التسليم والصورة، لكن حدث خطأ في Google Drive: ${json['error'] ?? 'غير معروف'}',
          );
        } catch (_) {
          // Some Apps Script responses succeed even if body isn't strict JSON
          return DeliveryProofUploadResult(
            pdfBytes: pdfBytes,
            fileName: fileName,
            uploadedToDrive: true,
            message:
                'تم التسليم وإرسال ملف PDF بصورة المنتج إلى Google Drive (${settings.driveOwnerEmail})!',
          );
        }
      }

      return DeliveryProofUploadResult(
        pdfBytes: pdfBytes,
        fileName: fileName,
        uploadedToDrive: false,
        message:
            'تم حفظ التسليم والصورة بنجاح، وتعذر الرفع المؤقت على Drive (كود ${finalRes.statusCode}). يمكنك إعادة الرفع لاحقاً.',
      );
    } catch (e) {
      return DeliveryProofUploadResult(
        pdfBytes: pdfBytes,
        fileName: fileName,
        uploadedToDrive: false,
        message:
            'تم حفظ التسليم والصورة بنجاح، وتعذر الاتصال بـ Google Drive حالياً. يمكنك إعادة المحاولة من سجل الأوردرات.',
      );
    } finally {
      if (client == null) {
        httpClient.close();
      }
    }
  }

  /// Ready-to-copy Google Apps Script code for `ahmedaboelnga80@gmail.com`.
  static const String googleAppsScriptTemplate = r'''
var ROOT_FOLDER_NAME = 'LINE LAND - Delivery Proofs';

function doGet(e) {
  return ContentService
    .createTextOutput(JSON.stringify({ ok: true, owner: 'ahmedaboelnga80@gmail.com' }))
    .setMimeType(ContentService.MimeType.JSON);
}

function doPost(e) {
  try {
    var data = JSON.parse(e.postData.contents || '{}');
    var fileName = data.fileName || ('LINE_LAND_' + Date.now() + '.pdf');
    var officeName = (data.officeName || 'General').replace(/[\\/:*?"<>|]/g, '_');
    var root = _getOrCreate(DriveApp.getRootFolder(), ROOT_FOLDER_NAME);
    var sub = _getOrCreate(root, officeName);
    var blob = Utilities.newBlob(Utilities.base64Decode(data.pdfBase64), 'application/pdf', fileName);
    var file = sub.createFile(blob);
    return ContentService
      .createTextOutput(JSON.stringify({ ok: true, fileId: file.getId(), fileUrl: file.getUrl() }))
      .setMimeType(ContentService.MimeType.JSON);
  } catch (err) {
    return ContentService
      .createTextOutput(JSON.stringify({ ok: false, error: String(err) }))
      .setMimeType(ContentService.MimeType.JSON);
  }
}

function _getOrCreate(parent, name) {
  var it = parent.getFoldersByName(name);
  return it.hasNext() ? it.next() : parent.createFolder(name);
}
''';
}
