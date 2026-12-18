import 'package:flutter/material.dart';

import '../models/book_record.dart';
import '../services/book_storage.dart';
import '../theme/book_and_quill_theme.dart';
import 'chiseled_bookshelf.dart';

class ShelfOverview extends StatefulWidget {
  const ShelfOverview({
    super.key,
    required this.names,
    required this.slots,
    required this.current,
  });
  final List<String> names;
  final List<BookRecord?> slots;
  final int current;

  @override
  State<ShelfOverview> createState() => _ShelfOverviewState();
}

class _ShelfOverviewState extends State<ShelfOverview> {
  String _query = '';
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  static const _size = BookStorage.shelfSize;
  bool _matches(int index) {
    if (_query.isEmpty ||
        '${index + 1}' == _query ||
        widget.names[index].toLowerCase().contains(_query))
      return true;
    for (var i = 0; i < _size; i++) {
      final book = widget.slots[index * _size + i];
      if (book != null &&
          (book.title.toLowerCase().contains(_query) ||
              book.author.toLowerCase().contains(_query)))
        return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final visible = Iterable<int>.generate(
      widget.names.length,
    ).where(_matches).toList();
    const gold = BookAndQuillColors.gold;
    return Dialog(
      insetPadding: const EdgeInsets.all(12),
      backgroundColor: const Color(0xff211920),
      shape: const RoundedRectangleBorder(
        side: BorderSide(color: Color(0xff76533b), width: 3),
      ),
      child: SizedBox(
        width: 940,
        height: 660,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
          child: Column(
            children: [
              Row(
                children: [
                  const Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'ALL SHELVES',
                        style: TextStyle(
                          color: gold,
                          fontSize: 19,
                          letterSpacing: 1.6,
                        ),
                      ),
                    ),
                  ),
                  Text('${visible.length} / ${widget.names.length}'),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              TextField(
                style: const TextStyle(fontSize: 14),
                decoration: const InputDecoration(
                  hintText: 'Shelf, number, title or author',
                  isDense: true,
                  prefixIcon: Icon(Icons.search),
                  filled: true,
                  fillColor: Color(0xff130f13),
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) {
                  if (_scroll.hasClients) _scroll.jumpTo(0);
                  setState(() => _query = value.trim().toLowerCase());
                },
                onSubmitted: (_) {
                  if (visible.length == 1)
                    Navigator.pop(context, visible.single);
                },
              ),
              const SizedBox(height: 12),
              Expanded(
                child: visible.isEmpty
                    ? const Center(child: Text('No matching shelves.'))
                    : Scrollbar(
                        controller: _scroll,
                        child: GridView.builder(
                          controller: _scroll,
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.only(right: 8),
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 205,
                                mainAxisExtent: 200,
                                crossAxisSpacing: 10,
                                mainAxisSpacing: 10,
                              ),
                          itemCount: visible.length,
                          itemBuilder: (context, i) {
                            final index = visible[i];
                            final slots = widget.slots.sublist(
                              index * _size,
                              (index + 1) * _size,
                            );
                            final active = index == widget.current;
                            final name = widget.names[index];
                            return Material(
                              color: active
                                  ? const Color(0xff453622)
                                  : const Color(0xff30242a),
                              shape: RoundedRectangleBorder(
                                side: BorderSide(
                                  color: active
                                      ? gold
                                      : const Color(0xff644c42),
                                  width: active ? 2 : 1,
                                ),
                              ),
                              child: InkWell(
                                key: ValueKey('overview-shelf-$index'),
                                hoverColor: const Color(0x22ffd27a),
                                onTap: () => Navigator.pop(context, index),
                                child: Padding(
                                  padding: const EdgeInsets.all(9),
                                  child: Column(
                                    children: [
                                      Expanded(
                                        child: Center(
                                          child: ExcludeSemantics(
                                            child: IgnorePointer(
                                              child: TickerMode(
                                                enabled: false,
                                                child: ChiseledBookshelf(
                                                  slots: slots,
                                                  onSlotPressed: (_) {},
                                                  onSlotSecondaryPressed:
                                                      (_, __) {},
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 7),
                                      Tooltip(
                                        message: name,
                                        child: Text(
                                          name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: active ? gold : Colors.white,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            '#${index + 1}',
                                            style: const TextStyle(
                                              color: Color(0xffd0bbb0),
                                              fontSize: 12,
                                            ),
                                          ),
                                          if (active)
                                            const Icon(
                                              Icons.check,
                                              size: 15,
                                              color: gold,
                                            ),
                                          Text(
                                            '${slots.whereType<BookRecord>().length} / $_size',
                                            style: const TextStyle(
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
