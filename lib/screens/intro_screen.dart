import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'today_plate.dart';

/// Animated intro shown when the app opens.
///
/// Plays a short animation (logo pops in, title and tagline fade up), then
/// fades into [next]. Tap anywhere to skip.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key, required this.next});

  /// The screen to show after the intro (the main app).
  final Widget next;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with SingleTickerProviderStateMixin {
  // How long the animation takes, and how long it stays before moving on.
  static const _animationTime = Duration(milliseconds: 1800);
  static const _holdTime = Duration(milliseconds: 900);

  late final AnimationController _controller;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _taglineFade;

  Timer? _timer;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _animationTime,
      // Play the intro even if the phone has "Remove animations" or a
      // power-saving mode turned on (Flutter skips animations by default).
      animationBehavior: AnimationBehavior.preserve,
    );

    // Each animation uses a different part of the timeline (0.0 to 1.0),
    // so things appear one after another.
    _logoScale = Tween<double>(begin: 0.4, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.5, curve: Curves.elasticOut),
      ),
    );
    _logoFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.3, curve: Curves.easeOut),
    );
    _titleFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.35, 0.7, curve: Curves.easeOut),
    );
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.4),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.35, 0.7, curve: Curves.easeOutCubic),
      ),
    );
    _taglineFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.6, 1.0, curve: Curves.easeOut),
    );

    // Start after the first frame is on screen, plus a short pause. In debug
    // mode the first frames can be slow, and starting earlier would make the
    // animation look like it had already finished.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      await _controller.forward();
      if (!mounted) return;
      _timer = Timer(_holdTime, _goToApp);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _goToApp() {
    if (_leaving || !mounted) return;
    _leaving = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, _, _) => widget.next,
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _goToApp, // tap to skip
      child: Scaffold(
        backgroundColor: AppColors.pandan,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // The plate pops in, then its ring fills meal by meal.
                FadeTransition(
                  opacity: _logoFade,
                  child: ScaleTransition(
                    scale: _logoScale,
                    alignment: Alignment.centerLeft,
                    child: AnimatedBuilder(
                      animation: _taglineFade,
                      builder: (context, _) =>
                          PlateMark(size: 132, progress: 0.15 + 0.85 * _titleFade.value),
                    ),
                  ),
                ),
                const SizedBox(height: 36),
                FadeTransition(
                  opacity: _titleFade,
                  child: SlideTransition(
                    position: _titleSlide,
                    child: Text(
                      'Diet App',
                      style: AppFonts.heading(64,
                          weight: 800, width: 78, color: Colors.white, height: 0.95),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FadeTransition(
                  opacity: _taglineFade,
                  child: Text(
                    'Hawker food, counted.',
                    style: AppFonts.heading(24, weight: 600, color: AppColors.kaya),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
