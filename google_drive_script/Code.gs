/**
 * LINE LAND — Google Drive Auto-Upload Script (PDF Delivery Proofs)
 * Account: ahmedaboelnga80@gmail.com
 *
 * طريقة التفعيل (دقيقة واحدة فقط — مجاناً 100%):
 * 1. افتح https://script.google.com بحسابك: ahmedaboelnga80@gmail.com
 * 2. اضغط "مشروع جديد" (New Project) وامسح الكود الافتراضي والصق هذا الكود بالكامل.
 * 3. اضغط "نشر" (Deploy) -> "نشر جديد" (New deployment) -> اختر "تطبيق ويب" (Web app).
 * 4. في Execute as اختر: Me (ahmedaboelnga80@gmail.com).
 * 5. في Who has access اختر: Anyone (أي شخص).
 * 6. اضغط Deploy ووافق على الصلاحية، ثم انسخ رابط Web app URL (ينتهي بـ /exec).
 * 7. الصق الرابط داخل داشبورد الإدارة -> الإعدادات -> "رابط رفع ملفات PDF على Google Drive" واضغط حفظ!
 */

var ROOT_FOLDER_NAME = 'LINE LAND - Delivery Proofs';

function doGet(e) {
  return ContentService
    .createTextOutput(JSON.stringify({
      ok: true,
      service: 'LINE LAND Google Drive PDF Uploader',
      owner: 'ahmedaboelnga80@gmail.com',
      folder: ROOT_FOLDER_NAME
    }))
    .setMimeType(ContentService.MimeType.JSON);
}

function doPost(e) {
  try {
    var raw = e.postData && e.postData.contents ? e.postData.contents : '{}';
    var data = JSON.parse(raw);

    if (!data.pdfBase64) {
      return _jsonResponse({ ok: false, error: 'Missing pdfBase64 payload' });
    }

    var fileName = data.fileName || ('LINE_LAND_Proof_' + new Date().getTime() + '.pdf');
    var officeName = (data.officeName || 'General').replace(/[\\/:*?"<>|]/g, '_');

    var rootFolder = _getOrCreateFolder(DriveApp.getRootFolder(), ROOT_FOLDER_NAME);
    var officeFolder = _getOrCreateFolder(rootFolder, officeName);

    var pdfBytes = Utilities.base64Decode(data.pdfBase64);
    var blob = Utilities.newBlob(pdfBytes, 'application/pdf', fileName);
    var file = officeFolder.createFile(blob);

    // Optional description with delivery metadata
    file.setDescription(
      'LINE LAND Delivery Proof\n' +
      'Order: ' + (data.orderCode || '') + '\n' +
      'Office: ' + (data.officeName || '') + '\n' +
      'Driver: ' + (data.driverName || '') + '\n' +
      'Customer: ' + (data.customerName || '') + '\n' +
      'Total: ' + (data.totalCollected || '') + ' EGP'
    );

    return _jsonResponse({
      ok: true,
      fileId: file.getId(),
      fileName: file.getName(),
      fileUrl: file.getUrl(),
      folderName: ROOT_FOLDER_NAME + '/' + officeName,
      owner: 'ahmedaboelnga80@gmail.com'
    });
  } catch (err) {
    return _jsonResponse({
      ok: false,
      error: String(err)
    });
  }
}

function _getOrCreateFolder(parent, name) {
  var it = parent.getFoldersByName(name);
  if (it.hasNext()) {
    return it.next();
  }
  return parent.createFolder(name);
}

function _jsonResponse(obj) {
  return ContentService
    .createTextOutput(JSON.stringify(obj))
    .setMimeType(ContentService.MimeType.JSON);
}
