import 'dart:io';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../widgets/draggable_item.dart';

class PdfService {
  static Future<void> saveEditedPdf({
    required String originalPath,
    required List<DraggableItemData> items,
    required int pageNumber,
    required Size viewportSize,
    required Offset scrollOffset,
    required double zoomLevel,
  }) async {
    // Read the existing PDF document
    final File file = File(originalPath);
    final List<int> bytes = await file.readAsBytes();
    final PdfDocument document = PdfDocument(inputBytes: bytes);

    // Fallback if pageNumber is out of bounds (1-indexed from SfPdfViewer)
    // pdf.dart pages are 0-indexed
    final double pageMargin = 4.0;
    final Size firstPageSize = document.pages[0].size;
    final double renderedWidth =
        (viewportSize.width - (pageMargin * 2)) * zoomLevel;
    final double scaleRatio = firstPageSize.width / renderedWidth;

    // Predict SfPdfViewer automatic centering
    double totalRenderedHeight = 0;
    for (int i = 0; i < document.pages.count; i++) {
      totalRenderedHeight +=
          (document.pages[i].size.height / scaleRatio) +
          (pageMargin * 2); // accounting for margins
    }

    double offsetStartY = 0;
    if (totalRenderedHeight < viewportSize.height) {
      offsetStartY = (viewportSize.height - totalRenderedHeight) / 2.0;
    }

    for (final item in items) {
      final double exactDx = item.position.dx;
      final double exactDy = item.position.dy;

      final double globalPixelX = exactDx + scrollOffset.dx;
      // Account for potential vertical centering logic from SfPdfViewer rendering
      final double globalPixelY = exactDy + scrollOffset.dy - offsetStartY;

      // Calculate actual pixel inside the pdf by removing the margins
      final double pdfPixelX = globalPixelX - pageMargin;
      double localPixelY = globalPixelY - pageMargin;

      // 2. Discover dynamically which PDF page this Y coordinate lands on
      int exactPageIndex = 0;
      for (int i = 0; i < document.pages.count; i++) {
        final double pagePixelHeight =
            document.pages[i].size.height / scaleRatio;
        if (localPixelY <= pagePixelHeight) {
          exactPageIndex = i;
          break;
        }
        localPixelY -= pagePixelHeight;
        if (i == document.pages.count - 1) {
          exactPageIndex = i; // Cap to last page
        }
      }

      final double localPdfY = localPixelY * scaleRatio;
      final double pdfX = pdfPixelX * scaleRatio;

      final PdfPage exactPage = document.pages[exactPageIndex];

      if (item.type == DraggableType.text && item.text != null) {
        final double mappedFontSize = item.fontSize * item.scale * scaleRatio;
        final PdfFont font = PdfStandardFont(
          PdfFontFamily.helvetica,
          mappedFontSize,
        );
        final PdfColor color = _colorToPdfColor(item.color);

        exactPage.graphics.drawString(
          item.text!,
          font,
          brush: PdfSolidBrush(color),
          bounds: Rect.fromLTWH(pdfX, localPdfY, 0, 0),
        );
      } else if (item.type == DraggableType.image && item.imagePath != null) {
        final File imgFile = File(item.imagePath!);
        final List<int> imgBytes = await imgFile.readAsBytes();
        final PdfBitmap image = PdfBitmap(imgBytes);

        // Approximate image width scaling
        final double imgW = 150 * item.scale * scaleRatio;
        final double imgH = imgW * (image.height / image.width);

        exactPage.graphics.drawImage(
          image,
          Rect.fromLTWH(pdfX, localPdfY, imgW, imgH),
        );
      }
    }

    // Save the document
    final List<int> savedBytes = await document.save();
    document.dispose();

    // Save locally
    final Directory directory = await getApplicationDocumentsDirectory();
    final String timeStamp = DateTime.now().millisecondsSinceEpoch.toString();
    final String newPath = '${directory.path}/edited_pdf_$timeStamp.pdf';

    final File newFile = File(newPath);
    await newFile.writeAsBytes(savedBytes);

    // ignore: deprecated_member_use
    await Share.shareXFiles([XFile(newPath)], text: 'My edited PDF');
  }

  static PdfColor _colorToPdfColor(Color color) {
    return PdfColor(
      (color.r * 255.0).round(),
      (color.g * 255.0).round(),
      (color.b * 255.0).round(),
      (color.a * 255.0).round(),
    );
  }
}
