import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/outbound_ip.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/routed_probe.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/dashboard/dashboard.dart';
import 'package:fl_clash/views/dashboard/layout.dart';
import 'package:fl_clash/views/dashboard/widgets/current_outbound_toggle.dart';
import 'package:fl_clash/views/dashboard/widgets/status_card.dart';
import 'package:fl_clash/views/dashboard/widgets/vela_hero_background.dart';
import 'package:fl_clash/views/dashboard/widgets/vela_status_hero_card.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/host_scaffold.dart';
import '../../helpers/test_app.dart';
import '../../helpers/test_profiles.dart';

const _testUrl = 'https://example.com/generate_204';

const _group = Group(
  name: '家宽线路',
  type: GroupType.Selector,
  hidden: false,
  now: 'JP-01',
  testUrl: _testUrl,
  all: [Proxy(name: 'JP-01', type: 'Shadowsocks')],
);

class _Ips extends OutboundIpProbe {
  @override
  RoutedProbeState<String, IpInfo> build() => const RoutedProbeState({});

  @override
  void watch(String target) {}

  @override
  void unwatch(String target) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProviderContainer container;

  ProviderContainer containerWith({
    Mode mode = Mode.rule,
    int? runTime = 756000,
  }) => ProviderContainer(
    overrides: [
      initProvider.overrideWithBuild((_, _) => true),
      runTimeProvider.overrideWithBuild((_, _) => runTime),
      patchClashConfigProvider.overrideWithBuild(
        (_, _) => PatchClashConfig(mode: mode),
      ),
      groupsProvider.overrideWithValue(const [_group]),
      delayDataSourceProvider.overrideWithBuild(
        (_, _) => const {
          _testUrl: {'JP-01': 38},
        },
      ),
      trafficsProvider.overrideWithBuild(
        (_, _) => FixedList<Traffic>(
          60,
          list: [const Traffic(up: 9122611, down: 13107200)],
        ),
      ),
      totalTrafficProvider.overrideWithBuild(
        (_, _) => const Traffic(up: 62914560, down: 100663296),
      ),
      suspendProvider.overrideWithValue(false),
      profilesProvider.overrideWith(
        () => TestProfiles(const [
          Profile(
            id: 1,
            autoUpdateDuration: Duration.zero,
            selectedMap: {'家宽线路': 'JP-01'},
          ),
        ]),
      ),
      currentProfileIdProvider.overrideWithBuild((_, _) => 1),
      appSettingProvider.overrideWithBuild(
        (_, _) => const AppSettingProps(
          statusCardStyle: StatusCardStyle.bloom,
          statusCardExitAddress: false,
          trafficStatistics: false,
        ),
      ),
      outboundIpProbeProvider.overrideWith(_Ips.new),
    ],
  );

  tearDown(() => container.dispose());

  Future<void> pumpHero(WidgetTester tester, Widget child) async {
    globalState.container = container;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(
          locale: const Locale('zh'),
          homeBuilder: (child) => HostScaffold(body: child),
          child: DashboardDensityScope(
            density: DashboardDensity.mobile,
            scale: 1,
            child: SingleChildScrollView(
              child: SizedBox(width: 380, child: child),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('hero card reports the selected node with its real figures', (
    tester,
  ) async {
    container = containerWith();
    await pumpHero(
      tester,
      const Column(children: [VelaHeroStatusLine(), VelaStatusHeroCard()]),
    );

    expect(find.textContaining('已连接'), findsOneWidget);
    expect(find.textContaining('00:12:36'), findsOneWidget);
    expect(find.textContaining('JP-01'), findsOneWidget);
    expect(find.textContaining('家宽线路'), findsOneWidget);
    expect(find.text('住宅'), findsOneWidget);
    expect(find.text('38 ms'), findsOneWidget);
    expect(find.textContaining('156'), findsOneWidget);
  });

  testWidgets('hero card falls back to DIRECT in direct mode', (tester) async {
    container = containerWith(mode: Mode.direct, runTime: null);
    await pumpHero(
      tester,
      const Column(children: [VelaHeroStatusLine(), VelaStatusHeroCard()]),
    );

    expect(find.text('已断开'), findsOneWidget);
    expect(find.textContaining('DIRECT'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
  });

  testWidgets('the android home runs the hero to the top with no app bar', (
    tester,
  ) async {
    container = containerWith();
    const size = Size(412, 915);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    container.read(viewSizeProvider.notifier).value = size;
    globalState.container = container;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(
          child: DashboardView(platform: SupportPlatform.Android),
        ),
      ),
    );
    await tester.pump();

    final art = tester.getRect(find.byType(VelaHeroBackground));
    expect(art.top, 0);
    expect(find.text('Dashboard'), findsNothing);
    expect(find.text('VELA'), findsOneWidget);
    final button = tester.getCenter(find.byType(BloomStartToggle));
    expect(button.dy, inInclusiveRange(size.height * 0.55, size.height * 0.65));
    final card = tester.getRect(find.byType(VelaStatusHeroCard));
    expect(card.top, lessThan(art.bottom));
    expect(
      find.descendant(
        of: find.byType(VelaStatusHeroCard),
        matching: find.byType(BackdropFilter),
      ),
      findsOneWidget,
    );
    final edit = tester.getRect(find.byTooltip('Edit'));
    // The overlay row stands 8 dp below the status bar and centres the
    // 40 dp button beside the taller live-status pill.
    expect(edit.top, 12);
    expect(edit.right, size.width - 16);

    await tester.tap(find.byTooltip('Edit'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byTooltip('Done'), findsOneWidget);
    await tester.tap(find.byTooltip('Done'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byTooltip('Edit'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('status card leaves its start button to the hero header', (
    tester,
  ) async {
    container = containerWith(runTime: null);
    await pumpHero(tester, const StatusCard());
    expect(find.byType(BloomStartToggle), findsOneWidget);

    await pumpHero(
      tester,
      const VelaHeroScope(active: true, child: StatusCard()),
    );
    expect(find.byType(BloomStartToggle), findsNothing);
    expect(find.byType(OutboundStartToggle), findsNothing);
  });
}
