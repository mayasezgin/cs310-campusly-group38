// Draws the native launch images with the launch animation's own code and
// the platform's own fonts, so the native launch screen matches the first
// Flutter frame exactly.
//
// Run it on an iOS simulator and on an Android emulator:
//   flutter run -t tool/capture_launch_mark.dart -d <device>
//
// Then copy the images it lists:
//   iOS: from the app's tmp/launch_mark folder
//     (xcrun simctl get_app_container booted com.example.campusly data)
//     to ios/Runner/Assets.xcassets/LaunchImage.imageset/
//   Android: each splash_mark-<density>.png
//     (adb exec-out run-as com.example.campusly cat code_cache/launch_mark/<file>)
//     to android/app/src/main/res/drawable-<density>/splash_mark.png

import 'dart:io';
import 'dart:ui' as ui;

import 'package:campusly/widgets/campusly_launch_splash.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Size of the launch image in points (dp on Android). The mark is centered
/// on it, as the launch screens center the image on the screen.
const markSize = Size(80, 64);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final android = defaultTargetPlatform == TargetPlatform.android;
  final outputs = android
      ? {
          'splash_mark-mdpi.png': 1.0,
          'splash_mark-hdpi.png': 1.5,
          'splash_mark-xhdpi.png': 2.0,
          'splash_mark-xxhdpi.png': 3.0,
          'splash_mark-xxxhdpi.png': 4.0,
        }
      : {
          'LaunchImage.png': 1.0,
          'LaunchImage@2x.png': 2.0,
          'LaunchImage@3x.png': 3.0,
        };

  final folder = Directory('${Directory.systemTemp.path}/launch_mark')
    ..createSync(recursive: true);
  final previews = <Uint8List>[];
  for (final MapEntry(key: name, value: ratio) in outputs.entries) {
    final png = await _render(ratio);
    File('${folder.path}/$name').writeAsBytesSync(png);
    previews.add(png);
    debugPrint('launch_mark: ${folder.path}/$name');
  }
  debugPrint('launch_mark: done');

  runApp(
    MaterialApp(
      home: ColoredBox(
        color: CampuslySplashLayout.background,
        child: Center(child: Image.memory(previews.last, scale: 3)),
      ),
    ),
  );
}

Future<Uint8List> _render(double ratio) async {
  final width = (markSize.width * ratio).round();
  final height = (markSize.height * ratio).round();
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(ratio);
  final layout = CampuslySplashLayout.resolve();
  layout.paint(canvas, markSize.center(Offset.zero), 0);
  layout.dispose();
  final image = await recorder.endRecording().toImage(width, height);

  // The mark must not touch the edges, or the image would crop it.
  final pixels = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  int alpha(int x, int y) => pixels.getUint8((y * width + x) * 4 + 3);
  for (var x = 0; x < width; x++) {
    for (var y = 0; y < height; y++) {
      final edge = x == 0 || y == 0 || x == width - 1 || y == height - 1;
      if (edge && alpha(x, y) != 0) {
        throw StateError('The mark touches the edge at $ratio x: enlarge it.');
      }
    }
  }
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return png!.buffer.asUint8List();
}
