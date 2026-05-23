import 'package:syncfusion_flutter_pdf/pdf.dart';

class PdfLocalDataSource {
  Future<String> extractText(List<int> bytes) async {
    final document = PdfDocument(inputBytes: bytes);
    final text = PdfTextExtractor(document).extractText();
    document.dispose();
    return text;
  }
}
