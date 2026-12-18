import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:book_and_quill/models/book_record.dart';
import 'package:book_and_quill/models/book_search.dart';
import 'package:book_and_quill/models/rich_page.dart';
import 'package:book_and_quill/services/android_platform.dart';
import 'package:book_and_quill/services/book_export.dart';
import 'package:book_and_quill/services/book_file_service.dart';
import 'package:book_and_quill/services/book_storage.dart';
import 'package:book_and_quill/widgets/chiseled_bookshelf.dart';
import 'package:book_and_quill/widgets/export_dialog.dart';
import 'package:book_and_quill/widgets/shelf_overview.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final book = BookRecord.fresh(0).copyWith(
    title: 'North: diary',
    author: 'Nadia',
    pages: const [
      RichPage(
        text: 'Lamps by\nthe gate',
        dateText: 'Sunday',
        runs: [
          StyleRun(
            start: 0,
            end: 5,
            style: CharacterStyle(modifiers: {TextModifier.bold}),
          ),
        ],
      ),
      RichPage(text: 'at night.\nسلام دنیا'),
    ],
  );

  for (final bad in [
    null,
    'broken',
    '{}',
    '{"books":[{"pages":"oops"}]}',
    '{"books":[{"pages":[null]}]}',
  ]) {
    test('recovery protects valid backup with primary $bad', () async {
      final dir = await Directory.systemTemp.createTemp('quill-recover-');
      addTearDown(() => dir.delete(recursive: true));
      final storage = BookStorage(dataDirectory: dir);
      final file = File('${dir.path}/library.json');
      final backup = File('${dir.path}/library.backup.json');
      await storage.saveSlots([book]);
      await storage.saveSlots([book.copyWith(title: 'Later')]);
      final good = await backup.readAsString();
      if (bad == null) {
        await file.delete();
      } else {
        await file.writeAsString(bad);
      }
      final fresh = BookStorage(dataDirectory: dir);
      final slots = await fresh.loadSlots();
      expect(slots.first!.title, book.title);
      slots[0] = slots.first!.copyWith(title: 'After recovery');
      await fresh.saveSlots(slots);
      expect(await backup.readAsString(), good);
      expect((await fresh.loadSlots()).first!.title, 'After recovery');
    });
  }

  test(
    'search matches literal phrases across lines and pages at their original offsets',
    () {
      final search = BookSearch('BY   the gate at night.');
      expect(search.matches(book), isTrue);
      expect(search.snippet(book), contains('by the gate at night.'));
      final ranges = search.highlights(book);
      expect(ranges[0], const [TextRange(start: 6, end: 17)]);
      expect(ranges[1], const [TextRange(start: 0, end: 9)]);
      expect(BookSearch('at night?').matches(book), isFalse);
      expect(BookSearch('NADIA').matches(book), isTrue);
      expect(BookSearch('سلام دنیا').matches(book), isTrue);
    },
  );

  test(
    'Markdown and text retain the writing, author, dates and boundaries',
    () async {
      final md = utf8.decode(await encodeBook(book, BookFormat.markdown));
      final plain = utf8.decode(await encodeBook(book, BookFormat.text));
      for (final data in [md, plain]) {
        expect(data, contains('North: diary'));
        expect(data, contains('By Nadia'));
        expect(data, contains('Sunday'));
        expect(data, contains('سلام دنیا'));
      }
      expect(md, contains('**Lamps** by  \nthe gate'));
      expect(md, contains('## Page 2'));
      expect(plain, contains('Lamps by\nthe gate'));
      expect(plain.split('\f'), hasLength(2));
    },
  );

  test('PDF has two pages with consistent cross references', () async {
    final bytes = await encodeBook(book, BookFormat.pdf);
    final data = latin1.decode(bytes);
    expect(data, startsWith('%PDF-1.4'));
    expect(data, contains('/Count 2 '));
    expect(data, contains('/ActualText <FEFF'));
    final offset = int.parse(RegExp(r'startxref\n(\d+)').firstMatch(data)![1]!);
    final table = data.substring(offset).split('\n');
    expect(table.first, 'xref');
    for (var i = 1; i <= 9; i++) {
      final at = int.parse(table[i + 2].substring(0, 10));
      expect(data.startsWith('$i 0 obj', at), isTrue);
    }
  });

  test(
    'Android document picker receives binary bytes and cancellation propagates',
    () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() {
        messenger.setMockMethodCallHandler(AndroidPlatform.channel, null);
        debugDefaultTargetPlatformOverride = null;
      });
      for (final format in [
        BookFormat.text,
        BookFormat.markdown,
        BookFormat.pdf,
      ]) {
        messenger.setMockMethodCallHandler(AndroidPlatform.channel, (
          call,
        ) async {
          expect(call.method, 'exportBook');
          final args = call.arguments as Map;
          expect(args['filename'], 'North_ diary.${format.extension}');
          expect(args['mime'], format.mime);
          final data = args['bytes'] as Uint8List;
          if (format == BookFormat.pdf) {
            expect(ascii.decode(data.take(4).toList()), '%PDF');
          } else {
            expect(utf8.decode(data), contains('سلام دنیا'));
          }
          return false;
        });
        expect(
          await BookFileService().exportBook(book, format: format),
          isFalse,
        );
      }
    },
  );

  testWidgets(
    'empty shelf hint is nonblocking and tooltip gives full details',
    (t) async {
      var chosen = -1;
      Future<void> shelf(BookRecord? b) => t.pumpWidget(
        MaterialApp(
          home: Center(
            child: ChiseledBookshelf(
              firstBookHint: true,
              slots: [b, null, null, null, null, null],
              onSlotPressed: (i) => chosen = i,
              onSlotSecondaryPressed: (_, __) {},
            ),
          ),
        ),
      );
      await shelf(null);
      expect(find.textContaining('create your first book'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('shelf-slot-0')));
      expect(chosen, 0);
      await shelf(book);
      expect(find.textContaining('create your first book'), findsNothing);
      expect(find.byTooltip(bookDetails(book)), findsOneWidget);
      expect(
        bookDetails(book),
        contains('North: diary\nby Nadia\n2 pages\nLast edited'),
      );
      await t.pumpWidget(const SizedBox.shrink());
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'filter many shelves on a narrow phone and jump to a matching book',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(360, 780);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetViewInsets);
      final slots = List<BookRecord?>.filled(600, null)
        ..[594] = book.copyWith(slot: 594);
      int? selected;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  selected = await showDialog<int>(
                    context: context,
                    builder: (_) => ShelfOverview(
                      names: List.generate(100, (i) => 'Shelf ${i + 1}'),
                      slots: slots,
                      current: 0,
                    ),
                  );
                },
                child: const Text('OPEN'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('OPEN'));
      await t.pumpAndSettle();
      t.view.viewInsets = const FakeViewPadding(bottom: 320);
      await t.pumpAndSettle();
      for (final query in ['100', 'Shelf 100', 'Nadia', 'diary']) {
        await t.enterText(find.byType(TextField), query);
        await t.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('overview-shelf-99')),
            matching: find.text('Shelf 100'),
          ),
          findsOneWidget,
        );
        expect(find.text('1 / 100'), findsOneWidget);
      }
      await t.tap(find.byKey(const ValueKey('overview-shelf-99')));
      await t.pumpAndSettle();
      expect(selected, 99);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets('export menu provides all formats and returns the selection', (
    t,
  ) async {
    BookFormat? choice;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                choice = await chooseExportFormat(context);
              },
              child: const Text('OPEN'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('OPEN'));
    await t.pumpAndSettle();
    for (final format in BookFormat.values) {
      expect(find.textContaining('(.${format.extension})'), findsOneWidget);
    }
    await t.tap(find.textContaining('(.md)'));
    await t.pumpAndSettle();
    expect(choice, BookFormat.markdown);
  });
}
