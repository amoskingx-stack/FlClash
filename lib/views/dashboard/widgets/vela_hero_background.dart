import 'package:fl_clash/views/dashboard/style.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

/// Whether the mobile hero header carries the start button, so the status
/// card below it leaves its own out.
class VelaHeroScope extends InheritedWidget {
  const VelaHeroScope({super.key, required this.active, required super.child});

  final bool active;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<VelaHeroScope>()?.active ??
      false;

  @override
  bool updateShouldNotify(VelaHeroScope oldWidget) =>
      active != oldWidget.active;
}

/// The hero art behind the mobile home header, fading into the page at its
/// foot so the start button and status line sit on the page's own ground.
class VelaHeroBackground extends StatelessWidget {
  const VelaHeroBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final page = DashboardColors.of(context).page;
    final top = MediaQuery.paddingOf(context).top;
    return Stack(
      fit: StackFit.expand,
      children: [
        _HeroFallback(page: page),
        Image.asset(
          'assets/images/vela_hero.webp',
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          cacheWidth: 1080,
          frameBuilder: (_, child, frame, wasSynchronouslyLoaded) {
            if (wasSynchronouslyLoaded) return child;
            return AnimatedOpacity(
              opacity: frame == null ? 0 : 1,
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOut,
              child: child,
            );
          },
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x38000000), Color(0x00000000)],
              stops: [0, 0.22],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                page.withValues(alpha: 0),
                page.withValues(alpha: 0),
                page.withValues(alpha: 0.55),
                page,
              ],
              stops: const [0, 0.68, 0.88, 1],
            ),
          ),
        ),
        PositionedDirectional(
          top: top + 12,
          start: 20,
          child: const _Wordmark(),
        ),
      ],
    );
  }
}

class _HeroFallback extends StatelessWidget {
  const _HeroFallback({required this.page});

  final Color page;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFF0B2160), const Color(0xFF12306E), page],
          stops: const [0, 0.6, 1],
        ),
      ),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  static const _shadow = Shadow(
    color: Color(0x59000000),
    offset: Offset(0, 1),
    blurRadius: 8,
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'VELA',
          style: AppTextStyle.title2
              .of(context, emphasized: true)
              .copyWith(color: const Color(0xFFFFFFFF), shadows: [_shadow]),
        ),
        Text(
          'PRIVATE NETWORK',
          style: AppTextStyle.caption2
              .of(context)
              .copyWith(
                color: const Color(0xB8FFFFFF),
                letterSpacing: 2.4,
                shadows: [_shadow],
              ),
        ),
      ],
    );
  }
}
