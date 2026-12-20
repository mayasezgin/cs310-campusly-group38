import 'dart:math' as math;
import 'dart:ui' as ui show Gradient, lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import 'campusly_wordmark.dart';

/// The branded launch animation, shown over the app once per cold launch.
///
/// It continues the native launch screen, which shows the same "c." mark on
/// the same green: the orange dot travels to the end of the word, revealing
/// "ampusly" behind it, and the finished "campusly." wordmark fades into the
/// app. The wordmark stays centered throughout.
///
/// The app builds underneath from the first frame, so the animation adds no
/// loading time of its own, and it is removed once it has faded out. With
/// reduced motion the mark only fades out.
class CampuslyLaunchSplash extends StatefulWidget {
  const CampuslyLaunchSplash({super.key, required this.child});

  /// The app, shown underneath.
  final Widget child;

  /// How long the "c." mark takes to become the wordmark.
  static const logoDuration = AppMotion.launch;

  /// How long the finished wordmark stays on screen.
  static const holdDuration = AppMotion.launchHold;

  /// How long the wordmark takes to fade into the app.
  static const fadeDuration = AppMotion.short;

  /// System bars over the green launch screens: light content on green,
  /// as on the native launch screens.
  static const systemUiStyle = SystemUiOverlayStyle(
    statusBarColor: Color(0x00000000),
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: CampuslySplashLayout.background,
    systemNavigationBarIconBrightness: Brightness.light,
  );

  /// System bars of the app once the animation is over, as they were
  /// before it: on Android, Flutter's translucent status bar and the
  /// theme's black navigation bar; on iOS, dark status bar content. App
  /// bars still set their own.
  static const appSystemUiStyle = SystemUiOverlayStyle(
    statusBarColor: Color(0x40000000),
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF000000),
    systemNavigationBarIconBrightness: Brightness.light,
  );

  @override
  State<CampuslyLaunchSplash> createState() => _CampuslyLaunchSplashState();
}

class _CampuslyLaunchSplashState extends State<CampuslyLaunchSplash>
    with TickerProviderStateMixin {
  /// Moved on frame by frame by [_tick], never by its own ticker.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration:
        CampuslyLaunchSplash.logoDuration +
        CampuslyLaunchSplash.holdDuration +
        CampuslyLaunchSplash.fadeDuration,
  );

  late final Ticker _ticker = createTicker(_tick);
  Duration _lastTick = Duration.zero;

  /// The most the animation moves on in one frame: two frames at 60 Hz.
  /// While the app underneath starts, a frame can come late; the motion
  /// then waits for it rather than skip ahead.
  static const _maxStep = Duration(milliseconds: 32);

  /// Where the logo animation ends and where the fade begins, as fractions
  /// of the whole animation. Between them the wordmark rests.
  late final double _logoEnd =
      CampuslyLaunchSplash.logoDuration.inMicroseconds /
      _controller.duration!.inMicroseconds;
  late final double _fadeStart =
      (CampuslyLaunchSplash.logoDuration + CampuslyLaunchSplash.holdDuration)
          .inMicroseconds /
      _controller.duration!.inMicroseconds;

  /// The dot's travel.
  late final _travel = CurvedAnimation(
    parent: _controller,
    curve: Interval(0, _logoEnd, curve: AppMotion.travelCurve),
  );

  late final _fadeOut = CurvedAnimation(
    parent: _controller,
    curve: Interval(_fadeStart, 1, curve: AppMotion.curve),
  );

  late final _opacity = ReverseAnimation(_fadeOut);

  CampuslySplashLayout? _layout;
  bool _started = false;
  bool _reduced = false;
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((status) {
      if (status != AnimationStatus.completed) return;
      SystemChrome.setSystemUIOverlayStyle(
        CampuslyLaunchSplash.appSystemUiStyle,
      );
      setState(() => _visible = false);
      _layout?.dispose();
      _layout = null;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _layout = CampuslySplashLayout.resolve();
    // Decided once: the animation does not change course halfway.
    _reduced = AppMotion.reduced(context);
    if (_reduced) _controller.value = _fadeStart;
    // Starts with the first frame, which shows the "c." mark at rest, as the
    // native launch screen it replaces does: a ticker's first tick is at
    // zero, so nothing is skipped.
    _ticker.start();
  }

  void _tick(Duration elapsed) {
    final step = elapsed - _lastTick;
    _lastTick = elapsed;
    final played = step < _maxStep ? step : _maxStep;
    _controller.value +=
        played.inMicroseconds / _controller.duration!.inMicroseconds;
    if (_controller.isCompleted) _ticker.stop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _fadeOut.dispose();
    _travel.dispose();
    _controller.dispose();
    _layout?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layout = _layout;
    final display = View.of(context).display;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_visible && layout != null)
          AnnotatedRegion<SystemUiOverlayStyle>(
            value: CampuslyLaunchSplash.systemUiStyle,
            child: BlockSemantics(
              child: Semantics(
                label: CampuslyWordmark.semanticsLabel,
                container: true,
                child: AbsorbPointer(
                  child: FadeTransition(
                    opacity: _opacity,
                    child: RepaintBoundary(
                      child: ColoredBox(
                        color: CampuslySplashLayout.background,
                        child: CustomPaint(
                          painter: _SplashPainter(
                            layout: layout,
                            progress: _travel,
                            reduced: _reduced,
                            displaySize:
                                display.size / display.devicePixelRatio,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Where each part of the launch wordmark sits.
///
/// Positions come from the platform's own layout of "campusly.", so kerning
/// and letter spacing match the wordmark in the app. The native launch
/// images are drawn with [paint] too (see `tool/capture_launch_mark.dart`),
/// so the first Flutter frame matches them exactly.
class CampuslySplashLayout {
  CampuslySplashLayout._({
    required this.c,
    required this.letters,
    required this.dot,
    required this.lettersX,
    required this.dotStartX,
    required this.dotEndX,
    required this.startWidth,
    required this.endWidth,
  });

  /// Builds the layout with the platform's fonts.
  factory CampuslySplashLayout.resolve() {
    TextPainter painter(String text, Color color) => TextPainter(
      text: TextSpan(
        text: text,
        style: CampuslyWordmark.textStyle(size: fontSize, color: color),
      ),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
      maxLines: 1,
    )..layout();

    Rect box(TextPainter painter, int start, int end) => painter
        .getBoxesForSelection(
          TextSelection(baseOffset: start, extentOffset: end),
        )
        .map((box) => box.toRect())
        .reduce((a, b) => a.expandToInclude(b));

    final word = painter('campusly.', letterColor);
    final pair = painter('c.', letterColor);
    final c = box(word, 0, 1);
    final letters = box(word, 1, 8);
    final dot = box(word, 8, 9);
    final pairC = box(pair, 0, 1);
    final pairDot = box(pair, 1, 2);
    word.dispose();
    pair.dispose();

    return CampuslySplashLayout._(
      c: painter('c', letterColor),
      letters: painter('ampusly', letterColor),
      dot: painter('.', dotColor),
      lettersX: letters.left - c.left,
      dotStartX: pairDot.left - pairC.left,
      dotEndX: dot.left - c.left,
      startWidth: pairDot.right - pairC.left,
      endWidth: dot.right - c.left,
    );
  }

  /// Font size of the launch wordmark. The native launch images are drawn
  /// at this size: regenerate them after changing it.
  static const double fontSize = 64;

  static const background = AppColors.primary;
  static const letterColor = AppColors.accent;
  static const dotColor = AppColors.brandOrange;

  /// Half the x-height of San Francisco and Roboto, in ems. The baseline
  /// sits this far below the center, which centers the lowercase letters;
  /// the ascender of "l" and the descenders of "p" and "y" balance out.
  static const double _xHeightCenter = 0.265;

  /// Soft edge of the revealed letters, in ems. It sharpens as the dot lands.
  static const double _feather = 0.35;

  final TextPainter c;
  final TextPainter letters;
  final TextPainter dot;

  /// Offsets from the left of the "c": where "ampusly" starts, where the dot
  /// sits after "c" and after "ampusly", and the width of "c." and of
  /// "campusly.".
  final double lettersX;
  final double dotStartX;
  final double dotEndX;
  final double startWidth;
  final double endWidth;

  /// Width of the finished wordmark, at full size.
  double get width => endWidth;

  /// Paints the wordmark at [progress], from the "c." mark (0) to the
  /// finished "campusly." (1), centered on [center] and scaled by [scale].
  void paint(
    Canvas canvas,
    Offset center,
    double progress, {
    double scale = 1,
  }) {
    final left = -ui.lerpDouble(startWidth, endWidth, progress)! / 2;
    final top =
        _xHeightCenter * fontSize -
        c.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    final dotLeft = left + ui.lerpDouble(dotStartX, dotEndX, progress)!;

    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..scale(scale);
    c.paint(canvas, Offset(left, top));

    if (progress > 0) {
      // "ampusly" shows only behind the dot. The edge starts where "a"
      // begins and ends under the dot's center, where no letter reaches.
      final edge =
          left + ui.lerpDouble(lettersX, dotEndX + dot.width / 2, progress)!;
      final feather = _feather * fontSize * (1 - progress);
      final bounds = Rect.fromLTRB(
        left + lettersX - fontSize,
        top - fontSize,
        edge,
        top + letters.height + fontSize,
      );
      canvas
        ..save()
        ..clipRect(bounds)
        ..saveLayer(bounds, Paint());
      letters.paint(canvas, Offset(left + lettersX, top));
      if (feather > 0) {
        canvas.drawRect(
          Rect.fromLTRB(edge - feather, bounds.top, edge, bounds.bottom),
          Paint()
            ..blendMode = BlendMode.dstIn
            ..shader = ui.Gradient.linear(
              Offset(edge - feather, 0),
              Offset(edge, 0),
              const [Color(0xFF000000), Color(0x00000000)],
            ),
        );
      }
      canvas
        ..restore()
        ..restore();
    }

    dot.paint(canvas, Offset(dotLeft, top));
    canvas.restore();
  }

  void dispose() {
    c.dispose();
    letters.dispose();
    dot.dispose();
  }
}

class _SplashPainter extends CustomPainter {
  _SplashPainter({
    required this.layout,
    required this.progress,
    required this.reduced,
    required this.displaySize,
  }) : super(repaint: progress);

  final CampuslySplashLayout layout;
  final Animation<double> progress;
  final bool reduced;

  /// Size of the whole display, in logical pixels.
  final Size displaySize;

  /// Space kept on each side if the screen is too narrow for the wordmark.
  static const double _margin = 24;

  /// Where the native launch screens put the mark: the middle of the
  /// display. On Android 14 and earlier the app stops above the navigation
  /// bar, so the middle of the app is a little higher. In split screen, the
  /// app's own middle.
  Offset _center(Size size) {
    final fillsHeight =
        size.height <= displaySize.height + 0.5 &&
        size.height >= displaySize.height * 0.85;
    return Offset(
      size.width / 2,
      fillsHeight ? displaySize.height / 2 : size.height / 2,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final value = reduced ? 0.0 : progress.value;
    // Shrinks only as the word grows, so the first frame always matches the
    // native launch image.
    final fit = math.min(1.0, (size.width - 2 * _margin) / layout.width);
    layout.paint(
      canvas,
      _center(size),
      value,
      scale: ui.lerpDouble(1, fit, value)!,
    );
  }

  @override
  bool shouldRepaint(_SplashPainter oldDelegate) =>
      oldDelegate.layout != layout ||
      oldDelegate.progress != progress ||
      oldDelegate.reduced != reduced ||
      oldDelegate.displaySize != displaySize;
}
