import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Renders the small orange social glyphs used by the release mail into
/// docs/assets/icons/. Run with `flutter test test/generate_social_icons_test.dart`.
Future<void> _loadIconFont() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  final file = File(
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  final bytes = await file.readAsBytes();
  final loader = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

Future<void> _drawIcon(String name, int codePoint) async {
  const size = 64.0;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final builder = ui.ParagraphBuilder(ui.ParagraphStyle(
    fontFamily: 'MaterialIcons',
    fontSize: 56,
    textAlign: ui.TextAlign.center,
  ))
    ..pushStyle(ui.TextStyle(
      color: const ui.Color(0xFFEA5328),
      fontFamily: 'MaterialIcons',
      fontSize: 56,
    ))
    ..addText(String.fromCharCode(codePoint));
  final paragraph = builder.build()
    ..layout(const ui.ParagraphConstraints(width: size));
  canvas.drawParagraph(
      paragraph, ui.Offset(0, (size - paragraph.height) / 2));
  final image =
      await recorder.endRecording().toImage(size.toInt(), size.toInt());
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  final dir = Directory('docs/assets/icons');
  if (!dir.existsSync()) dir.createSync(recursive: true);
  File('docs/assets/icons/$name.png')
      .writeAsBytesSync(data!.buffer.asUint8List());
}

void main() {
  test('generate social icons', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadIconFont();
    await _drawIcon('github', 0xe176); // code
    await _drawIcon('website', 0xe4f0); // public
    await _drawIcon('mail', 0xe3c3); // mail
  });
}
