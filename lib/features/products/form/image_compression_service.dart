import 'dart:typed_data';
import '../../../core/utils/web_interop.dart';

class ProcessedImageResult {
  final Uint8List bytes;
  final String filename;
  final int originalSizeBytes;
  final int compressedSizeBytes;
  final int width;
  final int height;
  final String sha256;
  final String ratioLabel;
  final List<String> warnings;

  const ProcessedImageResult({
    required this.bytes,
    required this.filename,
    required this.originalSizeBytes,
    required this.compressedSizeBytes,
    required this.width,
    required this.height,
    required this.sha256,
    required this.ratioLabel,
    required this.warnings,
  });

  int get savedPercent => originalSizeBytes > compressedSizeBytes && originalSizeBytes > 0
      ? (((originalSizeBytes - compressedSizeBytes) / originalSizeBytes) * 100).round()
      : 0;
}

class ImageCompressionService {
  static const _rawExtensions = [
    '.cr2',
    '.cr3',
    '.nef',
    '.arw',
    '.dng',
    '.orf',
    '.rw2',
    '.pef',
    '.raf',
  ];

  static String formatBytes(int bytes) {
    if (bytes < 1024) return '${bytes}B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  static String classifyAspectRatio(int width, int height) {
    if (width <= 0 || height <= 0) return 'Custom';
    final ratio = width / height;
    if ((ratio - 0.75).abs() < 0.05) return '3:4 ✓';
    if ((ratio - 0.8).abs() < 0.05) return '4:5 ✓';
    if ((ratio - 1.0).abs() < 0.05) return '1:1';
    if (ratio > 1.15) return 'Landscape';
    return 'Portrait';
  }

  static Future<ProcessedImageResult> process(
    Uint8List rawBytes,
    String filename, {
    int maxEdge = 1600,
    double quality = 0.84,
  }) async {
    final lower = filename.trim().toLowerCase();
    if (_rawExtensions.any(lower.endsWith)) {
      throw const FormatException(
        'DSLR Camera RAW format (.CR2, .NEF, .ARW) supported nahi hai — JPEG ya WebP export karein.',
      );
    }
    if (rawBytes.length > 25 * 1024 * 1024) {
      throw const FormatException('Image size 25MB se zyada hai. 20MB se chhoti file select karein.');
    }

    final rawRes = await compressImageViaBrowser(
      rawBytes,
      filename,
      maxEdge: maxEdge,
      quality: quality,
    );

    final warnings = <String>[];
    final ratioLabel = classifyAspectRatio(rawRes.width, rawRes.height);
    if (rawRes.width > 0 && rawRes.height > 0) {
      if (rawRes.width < 750 || rawRes.height < 1000) {
        warnings.add('Low resolution (${rawRes.width}×${rawRes.height}px); recommended ≥ 750×1000px');
      }
      if (ratioLabel == 'Landscape') {
        warnings.add('Landscape image; 3:4 / 4:5 portrait fashion garments par best lagta hai');
      }
    }

    var finalName = filename;
    if (rawRes.ext.isNotEmpty) {
      final dot = filename.lastIndexOf('.');
      final stem = dot > 0 ? filename.substring(0, dot) : filename;
      finalName = '$stem.${rawRes.ext}';
    }

    return ProcessedImageResult(
      bytes: rawRes.bytes,
      filename: finalName,
      originalSizeBytes: rawBytes.length,
      compressedSizeBytes: rawRes.bytes.length,
      width: rawRes.width,
      height: rawRes.height,
      sha256: rawRes.sha256,
      ratioLabel: ratioLabel,
      warnings: warnings,
    );
  }
}
