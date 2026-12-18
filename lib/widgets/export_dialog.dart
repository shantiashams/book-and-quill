import 'package:flutter/material.dart';
import '../services/book_export.dart';
import '../theme/book_and_quill_theme.dart';

Future<BookFormat?> chooseExportFormat(BuildContext context) =>
    showDialog<BookFormat>(
      context: context,
      builder: (context) => SimpleDialog(
        backgroundColor: const Color(0xff211920),
        insetPadding: const EdgeInsets.all(14),
        shape: const RoundedRectangleBorder(
          side: BorderSide(color: Color(0xff795538), width: 3),
        ),
        title: const Text(
          'EXPORT BOOK',
          style: TextStyle(
            color: BookAndQuillColors.gold,
            fontSize: 19,
            letterSpacing: 1,
          ),
        ),
        children: [
          for (final format in BookFormat.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, format),
              padding: const EdgeInsets.symmetric(horizontal: 21, vertical: 12),
              child: Row(
                children: [
                  Icon(switch (format) {
                    BookFormat.qbook => Icons.menu_book,
                    BookFormat.pdf => Icons.picture_as_pdf_outlined,
                    BookFormat.markdown => Icons.code,
                    BookFormat.text => Icons.notes,
                  }, color: BookAndQuillColors.parchment),
                  const SizedBox(width: 16),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${format.label}  (.${format.extension})',
                          style: const TextStyle(
                            fontSize: 15,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          format.description,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xffcbbba9),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CANCEL'),
            ),
          ),
        ],
      ),
    );
