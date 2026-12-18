import 'dart:ui' show TextRange;

import 'book_record.dart';

/// Match literal words separated by spaces, automatic wraps or page breaks.
/// Keep original offsets so highlighting never changes the stored writing.
class BookSearch {
  BookSearch(String query)
    : pattern = RegExp(
        query.trim().split(RegExp(r'\s+')).map(RegExp.escape).join(r'\s+'),
        caseSensitive: false,
      );

  final RegExp pattern;

  bool matches(BookRecord book) =>
      pattern.hasMatch(book.title) ||
      pattern.hasMatch(book.author) ||
      pattern.hasMatch(book.pages.map((p) => p.text).join('\n'));

  String snippet(BookRecord book) {
    final body = book.pages.map((p) => p.text).join('\n');
    final match = pattern.firstMatch(body);
    final start = ((match?.start ?? 0) - 30).clamp(0, body.length);
    final end = (start + 100).clamp(start, body.length);
    return (start > 0 ? '...' : '') +
        body.substring(start, end).replaceAll(RegExp(r'\s+'), ' ').trim() +
        (end < body.length ? '...' : '');
  }

  Map<int, List<TextRange>> highlights(BookRecord book) {
    final result = <int, List<TextRange>>{};
    final body = book.pages.map((p) => p.text).join('\n');
    var page = 0;
    var base = 0;
    for (final hit in pattern.allMatches(body)) {
      while (page < book.pages.length && base < hit.end) {
        final length = book.pages[page].text.length;
        final start = (hit.start - base).clamp(0, length);
        final end = (hit.end - base).clamp(0, length);
        if (start < end) {
          (result[page] ??= []).add(TextRange(start: start, end: end));
        }
        if (hit.end <= base + length) break;
        base += length + 1;
        page++;
      }
    }
    return result;
  }
}
