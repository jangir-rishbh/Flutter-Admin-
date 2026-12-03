import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';
import 'web_interop_stub.dart';

@JS('__mbCompressImage')
external JSPromise<JSObject>? _mbCompressImage(
  JSUint8Array bytes,
  JSString fileName,
  JSNumber maxEdge,
  JSNumber quality,
);

@JS('__mbPrintHtml')
external JSBoolean? _mbPrintHtml(JSString html);

@JS('__mbDownloadText')
external void _mbDownloadText(JSString filename, JSString content, JSString mimeType);

@JS('__mbOpenUrl')
external void _mbOpenUrl(JSString url);

Future<WebCompressedRaw> compressImageViaBrowser(
  Uint8List bytes,
  String filename, {
  int maxEdge = 1600,
  double quality = 0.84,
}) async {
  try {
    final promise = _mbCompressImage(bytes.toJS, filename.toJS, maxEdge.toJS, quality.toJS);
    if (promise == null) {
      return WebCompressedRaw(bytes: bytes, width: 0, height: 0, sha256: '', ext: '');
    }
    final res = await promise.toDart;
    final outArr = (res.getProperty('bytes'.toJS) as JSUint8Array?)?.toDart ?? bytes;
    final width = (res.getProperty('width'.toJS) as JSNumber?)?.toDartInt ?? 0;
    final height = (res.getProperty('height'.toJS) as JSNumber?)?.toDartInt ?? 0;
    final sha = (res.getProperty('sha256'.toJS) as JSString?)?.toDart ?? '';
    final ext = (res.getProperty('ext'.toJS) as JSString?)?.toDart ?? '';
    return WebCompressedRaw(
      bytes: outArr,
      width: width,
      height: height,
      sha256: sha,
      ext: ext,
    );
  } catch (_) {
    return WebCompressedRaw(bytes: bytes, width: 0, height: 0, sha256: '', ext: '');
  }
}

bool printHtmlInBrowser(String html) {
  try {
    return _mbPrintHtml(html.toJS)?.toDart ?? false;
  } catch (_) {
    return false;
  }
}

void downloadTextInBrowser(String filename, String content, {String mimeType = 'text/csv;charset=utf-8;'}) {
  try {
    _mbDownloadText(filename.toJS, content.toJS, mimeType.toJS);
  } catch (_) {}
}

void openUrlInBrowser(String url) {
  try {
    _mbOpenUrl(url.toJS);
  } catch (_) {}
}
