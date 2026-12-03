import 'dart:typed_data';

/// Non-web stub for browser navigation, sessionStorage, and downloads.
void assignWindowLocation(String path) {}

String? readSessionStorage(String key) => null;

void writeSessionStorage(String key, String? value) {}

void triggerBytesDownload(String filename, Uint8List bytes, String mimeType) {}
