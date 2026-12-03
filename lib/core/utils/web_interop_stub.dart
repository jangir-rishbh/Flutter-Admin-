import 'dart:typed_data';

class WebCompressedRaw {
  final Uint8List bytes;
  final int width;
  final int height;
  final String sha256;
  final String ext;

  const WebCompressedRaw({
    required this.bytes,
    required this.width,
    required this.height,
    required this.sha256,
    required this.ext,
  });
}

Future<WebCompressedRaw> compressImageViaBrowser(
  Uint8List bytes,
  String filename, {
  int maxEdge = 1600,
  double quality = 0.84,
}) async {
  // Deterministic lightweight hash fallback on non-web VM/tests
  var hash = 0x811c9dc5;
  for (final b in bytes) {
    hash ^= b;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return WebCompressedRaw(
    bytes: bytes,
    width: 0,
    height: 0,
    sha256: 'vm-${bytes.length}-${hash.toRadixString(16)}',
    ext: '',
  );
}

bool printHtmlInBrowser(String html) => false;

void downloadTextInBrowser(String filename, String content, {String mimeType = 'text/csv;charset=utf-8;'}) {}

void openUrlInBrowser(String url) {}
