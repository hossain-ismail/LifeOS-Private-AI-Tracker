import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../shared/widgets/lifeos_logo.dart';
import '../theme/app_colors.dart';
import '../translations/strings.dart';
import 'splash_controller.dart';
import '../../core/layout/scale.dart';

/// S00. The branded screen shown on every cold start while the app opens its
/// encrypted database. Layout and timings follow the design.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with TickerProviderStateMixin {
  // Design: pop 0.8s, then title / tagline / legend rise in 0.6s each, 0.15s
  // apart, so the whole introduction takes about 1.05s.
  static const _introDuration = Duration(milliseconds: 1050);
  static const _loadDuration = Duration(milliseconds: 1400);

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: _introDuration,
  );
  late final AnimationController _load = AnimationController(
    vsync: this,
    duration: _loadDuration,
  );

  late final Animation<double> _logoFade = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0, 0.762),
  );
  late final Animation<double> _logoScale = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0, 0.762, curve: Cubic(0.2, 1.4, 0.4, 1)),
  );
  late final Animation<double> _title = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.143, 0.714, curve: Curves.ease),
  );
  late final Animation<double> _tagline = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.286, 0.857, curve: Curves.ease),
  );
  late final Animation<double> _legend = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.429, 1, curve: Curves.ease),
  );

  bool _animationsStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_animationsStarted) return;
    _animationsStarted = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      // The phone asks for less motion: show the finished screen at once.
      _intro.value = 1;
      _load.value = 0.45;
    } else {
      _intro.forward();
      _load.repeat();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    _load.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<SplashController>();
    final size = MediaQuery.sizeOf(context);
    final palette = Theme.of(context).brightness == Brightness.dark
        ? _Palette.dark
        : _Palette.light;
    final logoSize = math.min(250.0, size.width * 0.62);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(decoration: BoxDecoration(gradient: palette.base)),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.76, -1),
                radius: 1.w,
                colors: [palette.violetGlow, Colors.transparent],
                stops: const [0, 0.6],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-1, 1),
                radius: 1.w,
                colors: [palette.greenGlow, Colors.transparent],
                stops: const [0, 0.6],
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(28.w, 0, 28.w, 36.w),
                      child: Column(
                        children: [
                          SizedBox(height: size.height * 0.08),
                          _buildLogo(logoSize, palette),
                          SizedBox(height: 28.w),
                          _Reveal(
                            animation: _title,
                            child: Semantics(
                              header: true,
                              child: Text(
                                'LifeOS',
                                style: TextStyle(
                                  fontSize: 52.sp,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -1.56,
                                  height: 1.1.w,
                                  color: palette.title,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: 8.w),
                          _Reveal(
                            animation: _tagline,
                            child: Text(
                              Strings.splashTagline.text,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 17.sp,
                                fontWeight: FontWeight.w600,
                                height: 1.6.w,
                                color: palette.tagline,
                              ),
                            ),
                          ),
                          SizedBox(height: 26.w),
                          _Reveal(
                            animation: _legend,
                            child: _Legend(color: palette.legend),
                          ),
                          const Spacer(),
                          SizedBox(height: 24.w),
                          Obx(() {
                            switch (controller.status.value) {
                              case SplashStatus.error:
                                return _ErrorMessage(
                                  palette: palette,
                                  onRetry: controller.retry,
                                );
                              case SplashStatus.keyLost:
                                return _KeyLostMessage(
                                  palette: palette,
                                  onStartFresh: controller.startFresh,
                                );
                              case SplashStatus.loading:
                                return _LoadingBar(
                                  animation: _load,
                                  palette: palette,
                                );
                            }
                          }),
                          SizedBox(height: 16.w),
                          Text(
                            Strings.splashFooter.text,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5.sp,
                              fontWeight: FontWeight.w600,
                              color: palette.footer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo(double logoSize, _Palette palette) {
    return AnimatedBuilder(
      animation: _intro,
      builder: (context, child) => Opacity(
        opacity: _logoFade.value.clamp(0.0, 1.0),
        // The pop overshoots slightly past full size, as in the design.
        child: Transform.scale(
          scale: 0.6 + 0.4 * _logoScale.value,
          child: child,
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(logoSize * 0.225),
          boxShadow: [
            BoxShadow(
              color: palette.logoShadow,
              blurRadius: 60.w,
              offset: Offset(0, 30.w),
            ),
          ],
        ),
        // The word "LifeOS" below already names the app for screen readers.
        child: LifeOsLogo(size: logoSize, decorative: true),
      ),
    );
  }
}

/// Fades in while rising 22px, like the design's `up` animation.
class _Reveal extends StatelessWidget {
  const _Reveal({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) => Opacity(
        opacity: animation.value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 22 * (1 - animation.value)),
          child: child,
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color});

  final Color color;

  static const _items = [
    (Strings.legendFinance, AppColors.money),
    (Strings.moduleTime, AppColors.time),
    (Strings.moduleHealth, AppColors.health),
    (Strings.aiShort, AppColors.ai),
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 18,
      runSpacing: 8,
      children: [
        for (final (label, dot) in _items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 9.w,
                  height: 9.w,
                  decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                ),
              ),
              SizedBox(width: 6.w),
              Text(
                label.text,
                style: TextStyle(
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _LoadingBar extends StatelessWidget {
  const _LoadingBar({required this.animation, required this.palette});

  final Animation<double> animation;
  final _Palette palette;

  static const double _width = 140;

  @override
  Widget build(BuildContext context) {
    const fill = _width * 0.4;
    return Semantics(
      label: Strings.splashLoading.text,
      child: Container(
        width: _width,
        height: 5.w,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: palette.track,
          borderRadius: BorderRadius.circular(99.w),
        ),
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, _) {
            // Design: the fill slides from -110% to 340% of its own width.
            final t = Curves.easeInOut.transform(animation.value);
            final dx = fill * (-1.1 + t * (3.4 + 1.1));
            return Stack(
              children: [
                Positioned(
                  left: dx,
                  top: 0,
                  bottom: 0,
                  width: fill,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: palette.fill,
                      borderRadius: BorderRadius.circular(99.w),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage({required this.palette, required this.onRetry});

  final _Palette palette;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            Strings.splashError.text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w600,
              height: 1.5.w,
              color: palette.tagline,
            ),
          ),
        ),
        SizedBox(height: 12.w),
        FilledButton(onPressed: onRetry, child: Text(Strings.tryAgain.text)),
      ],
    );
  }
}

/// The database key is gone. Trying again cannot help, so the only way on is
/// to erase the unreadable data, and that asks first.
class _KeyLostMessage extends StatelessWidget {
  const _KeyLostMessage({required this.palette, required this.onStartFresh});

  final _Palette palette;
  final Future<void> Function() onStartFresh;

  Future<void> _confirm(BuildContext context) async {
    final erase = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(Strings.eraseTitle.text),
        content: Text(Strings.eraseBody.text),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(Strings.cancel.text),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(Strings.eraseConfirm.text),
          ),
        ],
      ),
    );
    if (erase == true) await onStartFresh();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            Strings.splashKeyLost.text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w600,
              height: 1.5.w,
              color: palette.tagline,
            ),
          ),
        ),
        SizedBox(height: 12.w),
        FilledButton(
          onPressed: () => _confirm(context),
          child: Text(Strings.startFresh.text),
        ),
      ],
    );
  }
}

/// Colours for this screen, from the design (light) and derived (dark).
class _Palette {
  const _Palette({
    required this.base,
    required this.violetGlow,
    required this.greenGlow,
    required this.title,
    required this.tagline,
    required this.legend,
    required this.footer,
    required this.track,
    required this.fill,
    required this.logoShadow,
  });

  final Gradient base;
  final Color violetGlow;
  final Color greenGlow;
  final Color title;
  final Color tagline;
  final Color legend;
  final Color footer;
  final Color track;
  final Color fill;
  final Color logoShadow;

  static const light = _Palette(
    base: LinearGradient(
      begin: Alignment(-0.34, -0.94),
      end: Alignment(0.34, 0.94),
      colors: [Color(0xFFF6FBF7), Color(0xFFE7F5EC), Color(0xFFDDF0E4)],
      stops: [0, 0.6, 1],
    ),
    violetGlow: Color(0x296D5DF6),
    greenGlow: Color(0x2E1E7F48),
    title: Color(0xFF145C34),
    tagline: Color(0xFF3E554B),
    legend: Color(0xFF33423B),
    footer: Color(0xFF6B7A73),
    track: Color(0x2E1E7F48),
    fill: AppColors.primary,
    logoShadow: Color(0x38145C34),
  );

  static const dark = _Palette(
    base: LinearGradient(
      begin: Alignment(-0.34, -0.94),
      end: Alignment(0.34, 0.94),
      colors: [Color(0xFF0C1210), Color(0xFF0F1B18), Color(0xFF0C1210)],
      stops: [0, 0.6, 1],
    ),
    violetGlow: Color(0x296D5DF6),
    greenGlow: Color(0x2E1E7F48),
    title: AppColors.darkPrimary,
    tagline: Color(0xFFB4C2BA),
    legend: AppColors.darkInk,
    footer: AppColors.darkMuted,
    track: Color(0x335BC088),
    fill: AppColors.darkPrimary,
    logoShadow: Color(0x66000000),
  );
}
