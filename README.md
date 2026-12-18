# Book and Quill

**Version 3.7.0 · Build 39**

A Minecraft-inspired writing app for Windows and Android, built with **Dart and Flutter** by **SHANTIASHAMS**.

**Not an official Minecraft product. Not approved by or associated with
Mojang or Microsoft.**

## What's new in 3.7.0

- An empty library highlights the first slot and explains how to start a book.
- Open **All shelves** with the grid button beside Settings or press **Ctrl+L** on Windows. Filter the previews by shelf name, shelf number, book title or author. Select any shelf to jump there.
- Hover over a book for its full title, author if present, page count and last edit time. On Android, hold the book to see its details and actions.
- Search matches phrases across wrapped lines and page boundaries. Opening a result takes you to the highlighted passage.
- The library checks for a pending save or valid backup if the primary file is missing or damaged. Recovery preserves the last healthy backup. Closing the editor no longer saves the same change twice.
- Book and shelf counts use the correct singular and plural forms.

## Writing and exporting

Write on a single page or a two-page spread, format text, add dates and customize backgrounds and covers. Organize books on six-slot shelves. Signing makes a copy read-only. Duplicate it first to keep an editable draft. The statistics screen tracks writing activity. The music controls support Windows and Android media sessions.

On Windows, **F1** toggles the floating book in the editor and **F11** toggles fullscreen. **Delete** removes the current page or clears the only page. **Ctrl+Z** undoes an edit. Press **Esc** to save and return to the library.

Right-click a book on Windows or hold it on Android and choose **Export book**. You can also use **Export** in the editor.

| Format | Contents |
| --- | --- |
| Book and Quill (`.qbook`) | Editable data including styles, dates, cover and signature |
| PDF (`.pdf`) | One sheet per page with alignment, colors, emphasis, dates and numbering |
| Markdown (`.md`) | UTF-8 text with page headings, emphasis and dates |
| Plain text (`.txt`) | UTF-8 text with page numbers, dates and form-feed separators |

Import a `.qbook` or compatible book JSON file through Settings. The three reading formats show the underlying text of the animated obfuscation style. PDF uses device fonts and includes a Unicode text layer for compatible readers.

## Downloads

Published Windows builds will be available on the
[Releases page](https://github.com/shantiashams/book-and-quill/releases).
When available, use the x64 installer or extract the complete portable ZIP.
The source archive is for building the application, not for installation.

## Build from source on Windows

The repository includes textures, album artwork, sounds, music and both generated fonts in [assets/imported](assets/imported/). The local asset importer is optional. A normal checkout contains the resources required to build. The Windows icon is generated from the included book texture.

Install Flutter 3.44.0 or newer with Dart 3.12.0 or newer and Visual Studio's **Desktop development with C++** workload. Run the following in PowerShell.

```powershell
git clone https://github.com/shantiashams/book-and-quill.git
cd book-and-quill
flutter pub get --enforce-lockfile
.\tools\install_windows_app_icon.ps1
flutter run -d windows
```

For Android, see [Android setup](ANDROID_SETUP.md) for SDK requirements, build commands and signing instructions.

## Build an installer

Install [Inno Setup](https://jrsoftware.org/isdl.php) 6.3 or newer.
Close the running app and run the packaging script in PowerShell.

```powershell
.\tools\package_windows.ps1
```

This creates an installer, portable ZIP and checksums under
`dist/3.7.0/<build-id>/`. Pass `-CheckOnly` to check prerequisites.
The installer bundles the included assets.

## Testing and version numbers

Run `flutter test` and `dart analyze lib test`. The test suite covers storage recovery, editing, search, shelf navigation and document exports. Test the native file pickers and media controls on the target device before releasing a build.

Use **main.feature.fix** numbering. Increase the first number for major updates, the second for smaller feature updates and the third for bug fixes. Reset lower numbers to zero when increasing a higher number. Keep `lib/app_version.dart` and `pubspec.yaml` in sync and increment the numeric build suffix for each release.

## Save location

On Windows, the app stores books and settings in the following folder.

```text
%LOCALAPPDATA%\Book and Quill
```

The installer uses a separate program directory and leaves the save folder intact on uninstall. The portable build uses the same saves. Android stores writing in private app storage.

The app keeps one previous library in `library.backup.json`. Store separate `.qbook` copies of important writing, especially before removing the Android app.

## Assets and licensing

This project includes textures, sounds, music, fonts, and app icon assets sourced from or derived from Minecraft, alongside album artwork.

These assets belong to their respective rights holders. Their inclusion does not grant additional redistribution rights. See the [Minecraft usage guidelines](https://www.minecraft.net/en-us/usage-guidelines).

Third-party assets and dependencies retain their respective rights and license terms. No project-wide source-code license has been selected yet.


## Feedback

Report bugs or suggest improvements through
[GitHub Issues](https://github.com/shantiashams/book-and-quill/issues).
For bugs, include the app version, operating system version, steps to reproduce, and
relevant errors. Remove personal writing and private paths from public logs.
