import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paid_attention/main.dart';
import 'package:paid_attention/theme/tokens.dart';

const screens = [
  '18',
  '01a',
  '01b',
  '01c',
  '02',
  '25',
  '03e',
  '03s',
  '032',
  '03l',
  '031',
  '04',
  '05',
  '15',
  '153',
  '06',
  '06e',
  '05s',
  '16',
  '14',
  '14h',
  '23',
  '07',
  '07b',
  '09',
  '10',
  '11',
  '111',
  '112',
  '08',
  '31',
  '31c',
  '31j',
  '31a',
  '312',
  '35',
  '33',
  '34',
  '36',
  '36d',
  '37',
  '37p',
];

Future<void> _loadFonts() async {
  for (final (family, file) in [
    ('NotoSansKR', 'assets/fonts/NotoSansKR.ttf'),
    ('Silkscreen', 'assets/fonts/Silkscreen-Regular.ttf'),
    ('Inter', 'assets/fonts/Inter.ttf'),
  ]) {
    final bytes = File(file).readAsBytesSync();
    await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  }
}

Rect _globalRect(RenderBox box) => MatrixUtils.transformRect(box.getTransformTo(null), Offset.zero & box.size);

String _r(double v) => v.toStringAsFixed(0);

void main() {
  final only = Platform.environment['DUMP_SCREENS']?.split(',');
  final out = <String, dynamic>{};

  setUpAll(_loadFonts);
  tearDownAll(() {
    Directory('build').createSync(recursive: true);
    File('build/layout_dump.json').writeAsStringSync(const JsonEncoder.withIndent(null).convert(out));
  });

  for (final id in screens) {
    if (only != null && !only.contains(id)) continue;
    testWidgets('dump $id', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'NotoSansKR', scaffoldBackgroundColor: AppColors.neutral50),
          home: previewScreen(id),
        ),
      );
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }

      final texts = <String>[];
      final boxes = <String>[];
      final screenRect = Offset.zero & const Size(390, 844);
      for (final ro in tester.allRenderObjects) {
        if (ro is! RenderBox || !ro.hasSize || !ro.attached) continue;
        final r = _globalRect(ro);
        if (!r.overlaps(screenRect)) continue;
        if (ro is RenderParagraph) {
          final t = ro.text.toPlainText().replaceAll('\n', '⏎').trim();
          if (t.isEmpty) continue;
          double? fs;
          void visit(InlineSpan span, double? inherited) {
            final size = span.style?.fontSize ?? inherited;
            if (span is TextSpan) {
              if ((span.text ?? '').trim().isNotEmpty && size != null && (fs == null || size > fs!)) fs = size;
              for (final c in span.children ?? const <InlineSpan>[]) {
                visit(c, size);
              }
            }
          }

          visit(ro.text, null);
          final len = ro.text.toPlainText().length;
          final glyphs = ro.getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: len));
          var g = Offset.zero & ro.size;
          if (glyphs.isNotEmpty) {
            g = glyphs.map((b) => b.toRect()).reduce((a, b) => a.expandToInclude(b));
          }
          final gr = MatrixUtils.transformRect(ro.getTransformTo(null), g);
          texts.add(
            '${_r(gr.left)},${_r(gr.top)},${_r(gr.width)},${_r(gr.height)},${fs?.toStringAsFixed(0) ?? '-'}|$t',
          );
        } else if (ro is RenderDecoratedBox) {
          if (r.width < 6 || r.height < 6) continue;
          boxes.add('${_r(r.left)},${_r(r.top)},${_r(r.width)},${_r(r.height)}');
        }
      }
      out[id] = {'t': texts, 'b': boxes.toSet().toList()};
    });
  }
}
