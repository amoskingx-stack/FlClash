import 'dart:ui' show ImageFilter;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/ip_quality/labels.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/views/dashboard/layout.dart';
import 'package:fl_clash/views/dashboard/style.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'card.dart';
import 'current_outbound_toggle.dart';

/// The hero start button over its glow, so it reads as the screen's one
/// action against the art.
class VelaHeroPowerButton extends StatelessWidget {
  const VelaHeroPowerButton({
    super.key,
    required this.size,
    required this.running,
    required this.suspended,
  });

  final double size;
  final bool running;
  final bool suspended;

  @override
  Widget build(BuildContext context) {
    final primary = context.colorScheme.primary;
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: size * 1.3,
          height: size * 1.3,
          decoration: ShapeDecoration(
            color: primary.withValues(alpha: running ? 0.16 : 0.08),
            shape: AppShape.circle,
            shadows: [
              BoxShadow(
                color: primary.withValues(alpha: running ? 0.45 : 0.25),
                blurRadius: 36,
                spreadRadius: 4,
              ),
            ],
          ),
        ),
        BloomStartToggle(size: size, running: running, suspended: suspended),
      ],
    );
  }
}

/// The group the hero card reports on: the global group in global mode, the
/// first shown group in rule mode, none in direct mode.
Group? _primaryGroup(Mode mode, List<Group> groups) => switch (mode) {
  Mode.direct => null,
  Mode.global =>
    groups.getGroup('GLOBAL') ??
        groups.where((group) => group.hidden == false).firstOrNull ??
        groups.firstOrNull,
  Mode.rule => groups.where((group) => group.hidden == false).firstOrNull,
};

/// A node's network kind, read off its group and node names, as the proxy
/// cards read it: subscriptions carry no per-node label, so an unmatched
/// node stays unmarked rather than guessed.
IpType? _networkKindOf(String groupName, String proxyName) {
  final text = '$groupName $proxyName'.toLowerCase();
  bool has(List<String> keywords) => keywords.any(text.contains);
  if (has(['家宽', '住宅', '宽带', 'residential', 'broadband', 'isp'])) {
    return IpType.residential;
  }
  if (has(['移动', 'mobile', 'cellular', 'lte', '5g', '4g'])) {
    return IpType.mobile;
  }
  if (has(['商业', '企业', 'business', 'corp'])) {
    return IpType.business;
  }
  if (has(['机房', 'hosting', 'idc', 'datacenter', 'data center', 'vps'])) {
    return IpType.hosting;
  }
  return null;
}

/// The connection state under the hero start button: a lit dot, the state,
/// and how long the tunnel has run.
class VelaHeroStatusLine extends ConsumerWidget {
  const VelaHeroStatusLine({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final colorScheme = context.colorScheme;
    final running = ref.watch(isStartProvider);
    final suspended = running && ref.watch(servicePausedProvider);
    final runTime = ref.watch(runTimeProvider);
    final (label, dot) = suspended
        ? (appLocalizations.suspended, colorScheme.warningFill)
        : running
        ? (appLocalizations.connected, colorScheme.successFill)
        : (appLocalizations.disconnected, colorScheme.outline);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 8,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: ShapeDecoration(
            color: dot,
            shape: AppShape.circle,
            shadows: running && !suspended
                ? [
                    BoxShadow(
                      color: dot.withValues(alpha: 0.5),
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
        ),
        Flexible(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: label,
                  style: AppTextStyle.title3.of(context, emphasized: true),
                ),
                if (running)
                  TextSpan(
                    text: '  ${getTimeText(runTime)}',
                    style: AppTextStyle.subheadline
                        .of(context)
                        .toTabular
                        .copyWith(color: colorScheme.onSurfaceVariant),
                  ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// The hero card under the status line: the node traffic leaves by, its
/// delay, and the live speeds and totals.
class VelaStatusHeroCard extends ConsumerWidget {
  const VelaStatusHeroCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(
      patchClashConfigProvider.select((state) => state.mode),
    );
    final groups = ref.watch(groupsProvider);
    final group = _primaryGroup(mode, groups);
    final leaf = group == null
        ? 'DIRECT'
        : ref.watch(realSelectedProxyStateProvider(group.name)).proxyName;
    final delay = group == null
        ? null
        : ref.watch(
            delayProvider(proxyName: group.name, testUrl: group.testUrl),
          );
    final latest = ref.watch(
      trafficsProvider.select((state) => state.list.safeLast(const Traffic())),
    );
    final total = ref.watch(totalTrafficProvider);
    return _GlassCard(
      semanticLabel: context.appLocalizations.status,
      child: Column(
        children: [
          Row(
            spacing: 12,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: ShapeDecoration(
                  color: DashboardColors.of(context).tone,
                  shape: AppShape.all(DashboardCorner.badge),
                ),
                child: Center(
                  child: GlyphIcon(
                    AppGlyphs.proxies,
                    size: 20,
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Expanded(
                child: _NodeName(group: group, leaf: leaf),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            spacing: 12,
            children: [
              Expanded(child: _DelayMetric(delay: delay)),
              Expanded(
                child: _SpeedFigure(
                  glyph: AppGlyphs.arrowDown,
                  label: context.appLocalizations.download,
                  speed: latest.down,
                  color: context.colorScheme.primary,
                ),
              ),
              Expanded(
                child: _SpeedFigure(
                  glyph: AppGlyphs.arrowUp,
                  label: context.appLocalizations.upload,
                  speed: latest.up,
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ),
              Expanded(
                child: _Metric(
                  glyph: AppGlyphs.dataUsage,
                  label: context.appLocalizations.traffic,
                  value: dashboardTraffic(total.up + total.down),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The hero card's frosted glass: the card fill gone translucent over one
/// backdrop blur, so the hero art's tail shows through it.
class _GlassCard extends StatelessWidget {
  const _GlassCard({required this.semanticLabel, required this.child});

  final String semanticLabel;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final density = DashboardDensityScope.of(context);
    final radius = dashboardCardRadius(density);
    final dark = context.colorScheme.brightness == Brightness.dark;
    final fill = DashboardColors.of(
      context,
    ).card.withValues(alpha: dark ? 0.55 : 0.72);
    final rim = (dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000))
        .withValues(alpha: dark ? 0.16 : 0.08);
    return Semantics(
      container: true,
      label: semanticLabel,
      child: RepaintBoundary(
        child: DecoratedBox(
          decoration: ShapeDecoration(
            shape: AppShape.all(radius),
            shadows: DashboardShadows.e1(context),
          ),
          child: ClipRSuperellipse(
            borderRadius: BorderRadius.circular(radius),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: fill,
                  shape: AppShape.all(
                    radius,
                  ).copyWith(side: BorderSide(color: rim)),
                ),
                child: Padding(
                  padding: dashboardCardPadding(density),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NodeName extends StatelessWidget {
  const _NodeName({required this.group, required this.leaf});

  final Group? group;
  final String leaf;

  @override
  Widget build(BuildContext context) {
    final group = this.group;
    final kind = group == null ? null : _networkKindOf(group.name, leaf);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EmojiText(
          leaf.isEmpty ? '—' : leaf,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyle.title3.of(context, emphasized: true),
        ),
        const SizedBox(height: 3),
        Row(
          spacing: 6,
          children: [
            Flexible(
              child: EmojiText(
                group?.name ?? context.appLocalizations.direct,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DashboardText.label(context),
              ),
            ),
            _NetworkTag(kind: kind),
          ],
        ),
      ],
    );
  }
}

class _NetworkTag extends StatelessWidget {
  const _NetworkTag({required this.kind});

  final IpType? kind;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final kind = this.kind;
    final color = switch (kind) {
      IpType.residential => colorScheme.success,
      IpType.hosting => colorScheme.primary,
      IpType.mobile || IpType.business => colorScheme.warning,
      null => colorScheme.onSurfaceVariant,
    };
    return DecoratedBox(
      decoration: ShapeDecoration(color: color.opacity15, shape: AppShape.full),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        child: Text(
          kind?.shortLabel(context) ?? '未标注',
          maxLines: 1,
          style: AppTextStyle.caption2
              .of(context, emphasized: true)
              .copyWith(color: color),
        ),
      ),
    );
  }
}

class _SpeedFigure extends StatelessWidget {
  const _SpeedFigure({
    required this.glyph,
    required this.label,
    required this.speed,
    required this.color,
  });

  final Glyph glyph;
  final String label;
  final num speed;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final show = speed.traffic;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: show.value,
                style: DashboardText.figure(context, AppTextStyle.title2),
              ),
              TextSpan(
                text: ' ${show.unit}/s',
                style: DashboardText.unit(context, AppTextStyle.footnote),
              ),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        _FigureLabel(glyph: glyph, label: label, color: color),
      ],
    );
  }
}

class _DelayMetric extends StatelessWidget {
  const _DelayMetric({required this.delay});

  final int? delay;

  @override
  Widget build(BuildContext context) {
    final delay = this.delay;
    final text = delay == null
        ? '—'
        : delay > 0
        ? '$delay ms'
        : delayFailureText(delay, context.appLocalizations);
    return _Metric(
      glyph: AppGlyphs.speed,
      label: context.appLocalizations.delay,
      value: text,
      valueColor: context.colorScheme.delayColor(delay),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.glyph,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final Glyph glyph;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: DashboardText.figure(
            context,
            AppTextStyle.title2,
          ).copyWith(color: valueColor),
        ),
        const SizedBox(height: 2),
        _FigureLabel(
          glyph: glyph,
          label: label,
          color: context.colorScheme.onSurfaceVariant,
        ),
      ],
    );
  }
}

class _FigureLabel extends StatelessWidget {
  const _FigureLabel({
    required this.glyph,
    required this.label,
    required this.color,
  });

  final Glyph glyph;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 3,
      children: [
        GlyphIcon(glyph, size: 13, color: color),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DashboardText.label(context),
          ),
        ),
      ],
    );
  }
}
