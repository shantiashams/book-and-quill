import 'dart:convert';

import 'package:file_selector/file_selector.dart';

import '../models/book_record.dart';
import '../models/app_settings.dart';
import 'book_export.dart';
import 'android_platform.dart';

class BookFileService {
  static const XTypeGroup _bookFiles = XTypeGroup(
    label: 'Book and Quill books',
    extensions: <String>['qbook', 'json'],
  );

  Future<bool> exportBook(
    BookRecord book, {
    BookFormat format = BookFormat.qbook,
    PageDateFormat dates = PageDateFormat.dateOnly,
  }) async {
    final name = '${_safeFileName(book.title)}.${format.extension}';
    if (AndroidPlatform.isAndroid) {
      final bytes = await encodeBook(book, format, dates: dates);
      if (format == BookFormat.qbook) {
        return AndroidPlatform.exportDocument(name, utf8.decode(bytes));
      }
      return AndroidPlatform.exportBytes(name, bytes, format.mime);
    }
    final location = await getSaveLocation(
      suggestedName: name,
      acceptedTypeGroups: [
        XTypeGroup(label: format.label, extensions: [format.extension]),
      ],
      confirmButtonText: 'Export',
    );
    if (location == null) return false;
    final bytes = await encodeBook(book, format, dates: dates);
    await XFile.fromData(
      bytes,
      mimeType: format.mime,
      name: name,
    ).saveTo(location.path);
    return true;
  }

  Future<BookRecord?> importBook({required int slot}) async {
    final String? contents;
    if (AndroidPlatform.isAndroid) {
      contents = await AndroidPlatform.importDocument();
    } else {
      final file = await openFile(
        acceptedTypeGroups: const <XTypeGroup>[_bookFiles],
      );
      contents = await file?.readAsString();
    }
    if (contents == null) {
      return null;
    }

    final decoded = jsonDecode(contents);
    if (decoded is! Map) {
      throw const FormatException('This is not a Book and Quill book file.');
    }
    final root = Map<String, dynamic>.from(decoded);
    final rawBook = root['book'] ?? root;
    if (rawBook is! Map) {
      throw const FormatException('The selected file does not contain a book.');
    }
    return BookRecord.fromJson(
      Map<String, dynamic>.from(rawBook),
    ).copyWith(slot: slot, updatedAt: DateTime.now());
  }

  String _safeFileName(String title) {
    final trimmed = title.trim().isEmpty ? 'Untitled Book' : title.trim();
    final cleaned = trimmed
        .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_')
        .trim();
    return cleaned.isEmpty ? 'Untitled Book' : cleaned;
  }
}
