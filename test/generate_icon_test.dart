import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('generate Png icon', () async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);

    // Scale 512 base coordinate system up to 1024.
    canvas.scale(2.0, 2.0);

    // Forest-green paper background.
    final bgRect = const ui.Rect.fromLTWH(0, 0, 512, 512);
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(bgRect, const ui.Radius.circular(110)),
      ui.Paint()..color = const ui.Color(0xFF1E4A37),
    );

    // Hard offset shadow under the sticker.
    final sticker = ui.RRect.fromRectAndRadius(
      const ui.Rect.fromLTWH(96, 96, 320, 320),
      const ui.Radius.circular(80),
    );
    canvas.drawRRect(
      sticker.shift(const ui.Offset(0, 14)),
      ui.Paint()..color = const ui.Color(0xFF0B1F16),
    );

    // Lime sticker with ink outline.
    canvas.drawRRect(
      sticker,
      ui.Paint()..color = const ui.Color(0xFFB6F522),
    );
    canvas.drawRRect(
      sticker,
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 18
        ..color = const ui.Color(0xFF0B1F16),
    );

    // Chunky ink "B".
    final bPaint = ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..color = const ui.Color(0xFF0F2A1E)
      ..strokeWidth = 42
      ..strokeCap = ui.StrokeCap.round
      ..strokeJoin = ui.StrokeJoin.round;

    canvas.drawPath(
      ui.Path()
        ..moveTo(210, 190)
        ..lineTo(210, 340),
      bPaint,
    );

    canvas.drawPath(
      ui.Path()
        ..moveTo(210, 190)
        ..cubicTo(290, 190, 315, 215, 315, 240)
        ..cubicTo(315, 265, 290, 275, 240, 275),
      bPaint,
    );

    canvas.drawPath(
      ui.Path()
        ..moveTo(210, 275)
        ..cubicTo(290, 275, 320, 295, 320, 315)
        ..cubicTo(320, 335, 290, 345, 210, 345),
      bPaint,
    );

    final picture = recorder.endRecording();
    final image = await picture.toImage(1024, 1024);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    final buffer = byteData!.buffer.asUint8List();

    final dir = Directory('assets');
    if (!dir.existsSync()) {
      dir.createSync();
    }
    final file = File('assets/icon.png');
    file.writeAsBytesSync(buffer);
    debugPrint('PNG Generated successfully!');
  });
}
