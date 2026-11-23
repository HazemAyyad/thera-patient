import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dr_hakeem/core/services/patient_api.dart';
import 'package:dr_hakeem/main.dart';

Future<void> pumpPatientApp(WidgetTester tester, PatientApi api) async {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  final loader = FontLoader('Almarai');
  for (final font in ['Regular', 'Bold', 'ExtraBold', 'Light']) {
    loader.addFont(rootBundle.load('assets/fonts/Almarai-$font.ttf'));
  }
  await loader.load();
  await (FontLoader(
    'MaterialIcons',
  )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  await tester.pumpWidget(
    RepaintBoundary(
      key: const ValueKey('ui_capture'),
      child: MyApp(api: api, showIntroduction: false),
    ),
  );
}

Future<void> capturePatientScreen(WidgetTester tester, String name) async {
  final directory = Platform.environment['THERA_UI_REVIEW_DIR'];
  if (directory == null) return;
  await tester.runAsync(() async {
    for (final widget in tester.widgetList<Image>(find.byType(Image))) {
      await precacheImage(
        widget.image,
        tester.element(find.byType(Image).first),
      );
    }
  });
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('ui_capture')),
    );
    final screenshot = await boundary.toImage(pixelRatio: 1);
    final bytes = await screenshot.toByteData(format: ui.ImageByteFormat.png);
    await Directory(directory).create(recursive: true);
    await File(
      '$directory/$name.png',
    ).writeAsBytes(bytes!.buffer.asUint8List());
    screenshot.dispose();
  });
}
