import 'dart:io';
import 'dart:typed_data' show BytesBuilder;
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../models/app_settings.dart';
import '../models/book_record.dart';
import '../models/rich_page.dart';

// Render with Flutter's shaping and font fallback. A PDF ActualText layer
// carries the original Unicode lines for readers that support extraction.
const _width = 432, _height = 612, _scale = 3;

Future<Uint8List> bookPdf(BookRecord book, PageDateFormat dates) async {
  final pdf = _PdfWriter();
  final count = book.pages.length;
  pdf.object('<< /Type /Catalog /Pages 2 0 R >>');
  pdf.object(
    '<< /Type /Pages /Count $count /Kids [${List.generate(count, (i) => "${4 + i * 3} 0 R").join(" ")}] >>',
  );
  pdf.object('<< /Type /Font /Subtype /Type1 /BaseFont /Courier >>');
  for (final (index, page) in book.pages.indexed) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(_scale.toDouble());
    final sheet = _Sheet(canvas);
    sheet.paint(book, page, dates, index);
    final picture = recorder.endRecording();
    final image = await picture.toImage(_width * _scale, _height * _scale);
    picture.dispose();
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    if (data == null) throw StateError('Cannot render page ${index + 1}.');
    final pixels = await compute(_rgbDeflate, data.buffer.asUint8List());
    final id = 4 + index * 3;
    pdf.object(
      '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 $_width $_height] '
      '/Resources << /XObject << /Sheet ${id + 1} 0 R >> /Font << /F1 3 0 R >> >> '
      '/Contents ${id + 2} 0 R >>',
    );
    pdf.stream(
      '/Type /XObject /Subtype /Image /Width ${_width * _scale} /Height ${_height * _scale} '
      '/ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /FlateDecode',
      pixels,
    );
    pdf.stream(
      '',
      Uint8List.fromList(
        'q $_width 0 0 $_height 0 0 cm /Sheet Do Q\n${sheet.layer}'.codeUnits,
      ),
    );
  }
  return pdf.finish();
}

Uint8List _rgbDeflate(Uint8List rgba) {
  final rgb = Uint8List(rgba.length ~/ 4 * 3);
  var dest = 0;
  for (var i = 0; i < rgba.length; i += 4) {
    rgb[dest++] = rgba[i];
    rgb[dest++] = rgba[i + 1];
    rgb[dest++] = rgba[i + 2];
  }
  return Uint8List.fromList(ZLibEncoder(level: 4).convert(rgb));
}

class _Sheet {
  _Sheet(this.canvas);
  final Canvas canvas;
  final layer = StringBuffer();
  static const ink = Color(0xff36251e), accent = Color(0xff81532c);
  static const small = TextStyle(fontSize: 11, color: accent);

  void paint(BookRecord book, RichPage page, PageDateFormat dates, int index) {
    canvas.drawColor(const Color(0xfffffcf4), BlendMode.src);
    final rule = Paint()
      ..color = const Color(0xffb99668)
      ..strokeWidth = 0.8;
    for (final y in [88.0, 551.0]) {
      canvas.drawLine(Offset(36, y), Offset(396, y), rule);
      canvas.drawRect(
        Rect.fromCenter(center: Offset(216, y), width: 5, height: 5),
        rule,
      );
    }
    line(
      book.title,
      216,
      book.author.isEmpty ? 52 : 42,
      360,
      const TextStyle(
        fontSize: 22,
        fontFamily: 'serif',
        fontWeight: FontWeight.bold,
        color: ink,
      ),
      align: LineAlignment.center,
    );
    if (book.author.isNotEmpty)
      line(
        'By ${book.author}',
        216,
        67,
        350,
        small,
        align: LineAlignment.center,
      );
    final rows = page.text.split('\n');
    final styles = page.expandStyles();
    final step = math.min(24.0, 432 / rows.length);
    var offset = 0;
    for (final (row, text) in rows.indexed) {
      final align = page.alignmentForLine(row);
      final x = switch (align) {
        LineAlignment.left => 40.0,
        LineAlignment.center => 216.0,
        LineAlignment.right => 392.0,
      };
      line(
        text,
        x,
        104 + step * (row + .5),
        352,
        TextStyle(fontSize: math.min(14.0, step * .65), color: ink),
        align: align,
        styles: styles,
        offset: offset,
      );
      offset += text.length + 1;
    }
    final date =
        page.dateText ??
        (page.dateStamp == null ? '' : formatPageDate(page.dateStamp!, dates));
    line(
      date,
      36,
      575,
      255,
      small,
      styles: RichPage(
        text: date,
        runs: page.effectiveDateRuns(date),
      ).expandStyles(),
    );
    line(
      '${index + 1} / ${book.pages.length}',
      396,
      575,
      90,
      small,
      align: LineAlignment.right,
    );
  }

  void line(
    String text,
    double x,
    double center,
    double maxWidth,
    TextStyle base, {
    LineAlignment align = LineAlignment.left,
    List<CharacterStyle>? styles,
    int offset = 0,
  }) {
    if (text.trim().isEmpty) return;
    final spans = <InlineSpan>[];
    if (styles != null) {
      var start = 0;
      while (start < text.length) {
        final style = styles[offset + start];
        var end = start + 1;
        while (end < text.length && styles[offset + end] == style) {
          end++;
        }
        final color = Color(style.color);
        spans.add(
          TextSpan(
            text: text.substring(start, end),
            style: TextStyle(
              color: color.computeLuminance() > .68
                  ? Color.lerp(color, ink, .42)
                  : color,
              fontWeight: style.has(TextModifier.bold)
                  ? FontWeight.bold
                  : FontWeight.normal,
              fontStyle: style.has(TextModifier.italic)
                  ? FontStyle.italic
                  : FontStyle.normal,
              decoration: TextDecoration.combine([
                if (style.has(TextModifier.underline)) TextDecoration.underline,
                if (style.has(TextModifier.strikethrough))
                  TextDecoration.lineThrough,
              ]),
            ),
          ),
        );
        start = end;
      }
    }
    final painter = TextPainter(
      text: TextSpan(
        style: base.copyWith(
          fontFamily: base.fontFamily ?? 'Arial',
          fontFamilyFallback: const ['Roboto', 'Tahoma', 'sans-serif'],
        ),
        text: styles == null ? text : null,
        children: spans,
      ),
      textDirection: RegExp(r'^[^a-zA-Z]*[\u0590-\u08ff]').hasMatch(text)
          ? TextDirection.rtl
          : TextDirection.ltr,
    )..layout();
    final scale = math.min(1.0, maxWidth / math.max(1.0, painter.width));
    final width = painter.width * scale;
    final left =
        x -
        switch (align) {
          LineAlignment.left => 0.0,
          LineAlignment.center => width / 2,
          LineAlignment.right => width,
        };
    canvas.save();
    canvas.translate(left, center - painter.height * scale / 2);
    canvas.scale(scale);
    painter.paint(canvas, Offset.zero);
    canvas.restore();
    painter.dispose();

    // All user data in the PDF command stream is hexadecimal UTF-16BE.
    final hex = text.codeUnits
        .map((n) => n.toRadixString(16).padLeft(4, '0'))
        .join();
    final size = base.fontSize! * scale;
    final stretch = width * 100 / (.6 * text.length * size);
    layer.writeln(
      '/Span << /ActualText <FEFF$hex> >> BDC '
      'BT /F1 ${size.toStringAsFixed(3)} Tf 3 Tr ${stretch.toStringAsFixed(3)} Tz '
      '${left.toStringAsFixed(3)} ${(_height - center - size * .32).toStringAsFixed(3)} Td '
      '(${"x" * text.length}) Tj ET EMC',
    );
  }
}

// Small PDF 1.4 container. Only ASCII syntax is written outside binary streams.
class _PdfWriter {
  final _bytes = BytesBuilder(copy: false);
  final _offsets = <int>[];
  _PdfWriter() {
    _write('%PDF-1.4\n%\xe2\xe3\xcf\xd3\n');
  }
  void _write(String s) => _bytes.add(Uint8List.fromList(s.codeUnits));
  void _begin() {
    _offsets.add(_bytes.length);
    _write('${_offsets.length} 0 obj\n');
  }

  void object(String body) {
    _begin();
    _write('$body\nendobj\n');
  }

  void stream(String attributes, Uint8List data) {
    _begin();
    _write('<< $attributes /Length ${data.length} >>\nstream\n');
    _bytes.add(data);
    _write('\nendstream\nendobj\n');
  }

  Uint8List finish() {
    final start = _bytes.length;
    final count = _offsets.length + 1;
    _write('xref\n0 $count\n0000000000 65535 f \n');
    for (final offset in _offsets) {
      _write('${offset.toString().padLeft(10, "0")} 00000 n \n');
    }
    _write(
      'trailer\n<< /Size $count /Root 1 0 R >>\nstartxref\n$start\n%%EOF\n',
    );
    return _bytes.takeBytes();
  }
}
