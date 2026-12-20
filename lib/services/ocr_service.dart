import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import '../logic/receipt_parser.dart';

class OcrScanResult {
  final ReceiptParseResult? parsed;
  final String? rawText;
  final String? errorMessage;
  final bool cancelled;

  const OcrScanResult({
    this.parsed,
    this.rawText,
    this.errorMessage,
    this.cancelled = false,
  });
}

class OcrService {
  OcrService({ImagePicker? imagePicker})
      : _imagePicker = imagePicker ?? ImagePicker();

  final ImagePicker _imagePicker;

  Future<OcrScanResult> scanReceipt({required ImageSource source}) async {
    if (kIsWeb) {
      return const OcrScanResult(
        errorMessage:
            'OCR ML Kit hanya tersedia di Android/iOS. Gunakan contoh struk atau input manual.',
      );
    }

    try {
      final pickedFile = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (pickedFile == null) {
        return const OcrScanResult(cancelled: true);
      }

      final inputImage = InputImage.fromFilePath(pickedFile.path);
      final recognizer = TextRecognizer(script: TextRecognitionScript.latin);

      try {
        final recognizedText = await recognizer.processImage(inputImage);
        final rawText = recognizedText.text.trim();
        if (rawText.isEmpty) {
          return const OcrScanResult(
            errorMessage: 'Teks pada struk tidak terbaca. Coba foto di tempat lebih terang.',
          );
        }

        final parsed = ReceiptParser.parseText(rawText);
        return OcrScanResult(parsed: parsed, rawText: rawText);
      } finally {
        await recognizer.close();
      }
    } catch (_) {
      return const OcrScanResult(
        errorMessage:
            'Kamera atau layanan OCR tidak tersedia di perangkat ini. Anda dapat memakai contoh teks struk.',
      );
    }
  }

  OcrScanResult parseSampleReceiptText(String sampleText) {
    final parsed = ReceiptParser.parseText(sampleText);
    return OcrScanResult(parsed: parsed, rawText: sampleText);
  }
}
