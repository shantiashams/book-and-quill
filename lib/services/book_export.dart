import 'dart:convert';
import 'dart:typed_data';

import '../models/app_settings.dart';
import '../models/book_record.dart';
import '../models/rich_page.dart';
import 'book_pdf.dart';

enum BookFormat {
  qbook(
    'Book and Quill',
    'qbook',
    'application/octet-stream',
    'Editable copy with all formatting',
  ),
  pdf('PDF', 'pdf', 'application/pdf', 'Print or share a formatted book'),
  markdown('Markdown', 'md', 'text/markdown', 'Headings, dates and emphasis'),
  text('Plain text', 'txt', 'text/plain', 'UTF-8 text with page breaks');

  const BookFormat(this.label, this.extension, this.mime, this.description);
  final String label, extension, mime, description;
}

Future<Uint8List> encodeBook(
  BookRecord book,
  BookFormat format, {
  PageDateFormat dates = PageDateFormat.dateOnly,
}) async {
  if (format == BookFormat.pdf) return bookPdf(book, dates);
  if (format == BookFormat.qbook) {
    return utf8.encode(
      const JsonEncoder.withIndent('  ').convert({
        'format': 'book-and-quill-book',
        'formatVersion': 4,
        'exportedAt': DateTime.now().toIso8601String(),
        'book': book.toJson(),
      }),
    );
  }

  final md = format == BookFormat.markdown;
  String literal(String text) => md ? _escape(text) : text;
  final output = StringBuffer()
    ..writeln('${md ? '# ' : ''}${literal(book.title)}');
  if (book.author.isNotEmpty) output.writeln('\nBy ${literal(book.author)}');
  for (final (index, page) in book.pages.indexed) {
    if (index != 0 && !md) output.writeln('\n\f');
    output.writeln('\n${md ? '## ' : ''}Page ${index + 1}\n');
    final date =
        page.dateText ??
        (page.dateStamp == null ? '' : formatPageDate(page.dateStamp!, dates));
    if (date.isNotEmpty) output.writeln('${literal(date)}\n');
    output.writeln(md ? _markdown(page) : page.text);
  }
  return utf8.encode(output.toString());
}

String _escape(String text) => text.replaceAllMapped(
  RegExp(r'[\\\x60*_{}\[\]()<>#+!|~\-]'),
  (m) => '\\${m[0]}',
);

String _markdown(RichPage page) {
  final styles = page.expandStyles();
  final result = StringBuffer();
  var start = 0;
  while (start < page.text.length) {
    if (page.text[start] == '\n') {
      result.write('  \n');
      start++;
      continue;
    }
    final style = styles[start];
    var end = start + 1;
    while (end < styles.length &&
        page.text[end] != '\n' &&
        styles[end] == style) {
      end++;
    }
    final raw = page.text.substring(start, end);
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      result.write(raw);
    } else {
      final left = raw.length - raw.trimLeft().length;
      final right = raw.trimRight().length;
      var content = _escape(trimmed);
      if (style.has(TextModifier.bold)) content = '**$content**';
      if (style.has(TextModifier.italic)) content = '*$content*';
      if (style.has(TextModifier.strikethrough)) content = '~~$content~~';
      if (style.has(TextModifier.underline)) content = '<u>$content</u>';
      result.write('${raw.substring(0, left)}$content${raw.substring(right)}');
    }
    start = end;
  }
  return result.toString();
}
