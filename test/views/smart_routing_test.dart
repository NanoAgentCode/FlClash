import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/smart_routing.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/ui.dart' show DecorationListItem, IconButton;
import 'package:fl_clash/views/proxies/tab.dart';
import 'package:fl_clash/views/routing/routing.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_paths.dart';
import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

void main() {
  testWidgets('proxy tab shows the applied exit when the default is excluded', (
    tester,
  ) async {
    const category = SmartCategory(id: 'other', excludedProfileIds: {1});
    const exit = (id: 'us', profileId: 2, name: 'US Seattle', source: 'Sub B');
    final group = Group(name: category.group, type: GroupType.Selector);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith(TestProfiles.new),
        groupsProvider.overrideWithBuild(
          (_, _) => [group.copyWith(now: exit.id)],
        ),
        smartRoutingStatusProvider.overrideWithBuild(
          (_, _) => (
            applied: SmartRoutingSettings(
              enabled: true,
              defaultExitId: smartRegionExitId('JP'),
              categories: const [category],
            ),
            nodes: const [exit],
            error: null,
          ),
        ),
      ],
    );
    globalState.container = container;
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(
          child: ProxyGroupView(
            group: group,
            controller: controller,
            columns: 1,
            cardType: ProxyCardType.standard,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('US Seattle · Sub B'), findsOneWidget);

    container.read(groupsProvider.notifier).value = [
      group.copyWith(now: smartCategoryRegionExitId('JP', category.id)),
    ];
    await tester.pumpAndSettle();
    expect(
      find.text('Use default exit · Japan · Auto select by latency'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('routing rules import and export block YAML', (tester) async {
    final originalPicker = FilePickerPlatform.instance;
    final filePicker = _RoutingFilePicker();
    FilePickerPlatform.instance = filePicker;
    addTearDown(() => FilePickerPlatform.instance = originalPicker);
    await useAppPaths(Directory.systemTemp);
    final container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith(TestProfiles.new),
        smartRoutingPoolProvider.overrideWith(
          (ref) async => (nodes: <SmartNode>[], unavailable: <int>{}),
        ),
        setupActionProvider.overrideWith(_AcceptRouting.new),
      ],
    );
    globalState.container = container;
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(child: SmartRoutingView()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import'));
    await tester.pumpAndSettle();
    const category = SmartCategory(
      id: 'research',
      name: '研发: #网络',
      rules: [SmartRule(SmartRuleKind.domain, 'research.example')],
      lockExit: true,
    );
    expect(container.read(smartRoutingProvider).categories.first, category);

    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();
    expect(filePicker.savedName, 'smart-routing-rules.yaml');
    final exported = utf8.decode(filePicker.savedBytes!);
    expect(exported, startsWith('categories:\n'));
    final decoded = loadPlainYaml(exported) as Map<String, Object?>;
    final categories = decoded['categories'] as List;
    expect(
      SmartCategory.fromJson(categories.first as Map<String, dynamic>),
      category,
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'failed activation keeps the button inactive and shows the reason',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          profilesProvider.overrideWith(TestProfiles.new),
          smartRoutingPoolProvider.overrideWith(
            (ref) async => (nodes: <SmartNode>[], unavailable: <int>{}),
          ),
          setupActionProvider.overrideWith(_RejectRouting.new),
        ],
      );
      globalState.container = container;
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(child: SmartRoutingView()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Participating subscriptions'), findsOneWidget);
      expect(find.text('Incoming traffic'), findsNothing);
      expect(find.text('Match order'), findsNothing);
      expect(find.text('Smart routing'), findsNothing);
      expect(find.text('Add category'), findsNothing);
      final toggle = find.byTooltip('Smart routing');
      final more = find.byTooltip('More');
      expect(find.byTooltip('Save'), findsNothing);
      expect(find.byTooltip('Add'), findsNothing);
      expect(
        tester.getCenter(toggle).dy,
        closeTo(tester.getCenter(more).dy, 1),
      );
      expect(tester.getCenter(toggle).dx, lessThan(tester.getCenter(more).dx));

      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(find.textContaining('test candidate rejected'), findsOneWidget);
      expect(find.byTooltip('Save and apply'), findsNothing);
      expect(_routingButton(tester).isSelected, isFalse);
      expect(container.read(smartRoutingProvider).enabled, isFalse);

      await tester.tap(more);
      await tester.pumpAndSettle();
      expect(find.text('Add'), findsOneWidget);
      expect(find.text('Import'), findsOneWidget);
      expect(find.text('Export'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('the routing button reflects saved activation and deactivation', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith(TestProfiles.new),
        smartRoutingPoolProvider.overrideWith(
          (ref) async => (nodes: <SmartNode>[], unavailable: <int>{}),
        ),
        setupActionProvider.overrideWith(_AcceptRouting.new),
      ],
    );
    globalState.container = container;
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(child: SmartRoutingView()),
      ),
    );
    await tester.pumpAndSettle();

    final toggle = find.byTooltip('Smart routing');
    expect(_routingButton(tester).isSelected, isFalse);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(container.read(smartRoutingProvider).enabled, isTrue);
    expect(_routingButton(tester).isSelected, isTrue);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(container.read(smartRoutingProvider).enabled, isFalse);
    expect(_routingButton(tester).isSelected, isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the compact Chinese routing toolbar opens the category form', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith(TestProfiles.new),
        smartRoutingPoolProvider.overrideWith(
          (ref) async => (nodes: <SmartNode>[], unavailable: <int>{}),
        ),
      ],
    );
    globalState.container = container;
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(locale: Locale('zh'), child: SmartRoutingView()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('参与路由'), findsOneWidget);
    final more = find.byTooltip('更多');
    final morePosition = tester.getCenter(more);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(tester.getCenter(more), morePosition);
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(find.text('导入'), findsOneWidget);
    expect(find.text('导出'), findsOneWidget);
    await tester.tap(find.text('新增'));
    await tester.pumpAndSettle();
    expect(find.text('新增分类'), findsOneWidget);
    expect(find.byType(EditableText), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('exit picker opens the preferred regions before larger groups', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1100, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final nodes = <SmartNode>[
      for (final (index, name) in [
        'Unknown node',
        'FR-01',
        'AU Sydney 01',
        'Singapore 01',
        '🇺🇸 West 01',
        'JP日本高速01',
        'Sydney 02',
        'Australia 03',
        'France 02',
      ].indexed)
        (id: 'node-$index', profileId: 1, name: name, source: 'Subscription A'),
    ];
    final container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith(TestProfiles.new),
        smartRoutingProvider.overrideWithBuild(
          (_, _) => const SmartRoutingSettings(profileIds: {1}),
        ),
        smartRoutingPoolProvider.overrideWith(
          (ref) async => (nodes: nodes, unavailable: <int>{}),
        ),
        setupActionProvider.overrideWith(_AcceptRouting.new),
      ],
    );
    globalState.container = container;
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(child: SmartRoutingView()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Default exit'));
    await tester.pumpAndSettle();
    expect(find.text('JP日本高速01'), findsNothing);
    final regionPositions = [
      for (final region in [
        'Japan',
        'United States',
        'Singapore',
        'Australia',
        'France',
        'Unknown region',
      ])
        tester.getTopLeft(find.text(region)).dy,
    ];
    expect(regionPositions, orderedEquals([...regionPositions]..sort()));
    expect(find.text('3 · Nodes'), findsOneWidget);

    await tester.tap(find.text('Japan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select entire region'));
    await tester.pumpAndSettle();
    expect(find.text('Japan · Auto select by latency'), findsOneWidget);
    expect(
      container.read(smartRoutingProvider).defaultExitId,
      smartRegionExitId('JP'),
    );

    await tester.tap(find.text('Default exit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Japan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('JP日本高速01'));
    await tester.pumpAndSettle();
    expect(find.text('JP日本高速01 · Subscription A'), findsOneWidget);
    expect(container.read(smartRoutingProvider).defaultExitId, 'node-5');
    expect(find.text('Unknown region'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('exit picker shows tested node delays sorted by latency', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1100, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final nodes = <SmartNode>[
      (id: 'node-jp-1', profileId: 1, name: 'JP Timeout', source: 'Sub A'),
      (id: 'node-jp-2', profileId: 1, name: 'JP Untested', source: 'Sub A'),
      (id: 'node-jp-3', profileId: 1, name: 'JP Slow', source: 'Sub A'),
      (id: 'node-jp-4', profileId: 1, name: 'JP Fast', source: 'Sub A'),
    ];
    final container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith(TestProfiles.new),
        smartRoutingProvider.overrideWithBuild(
          (_, _) => const SmartRoutingSettings(profileIds: {1}),
        ),
        smartRoutingPoolProvider.overrideWith(
          (ref) async => (nodes: nodes, unavailable: <int>{}),
        ),
        setupActionProvider.overrideWith(_AcceptRouting.new),
      ],
    );
    container
        .read(delayDataSourceProvider.notifier)
        .setDelay(
          const Delay(name: 'node-jp-1', url: defaultTestUrl, value: -1),
        );
    container
        .read(delayDataSourceProvider.notifier)
        .setDelay(
          const Delay(name: 'node-jp-3', url: defaultTestUrl, value: 320),
        );
    container
        .read(delayDataSourceProvider.notifier)
        .setDelay(
          const Delay(name: 'node-jp-4', url: defaultTestUrl, value: 85),
        );
    globalState.container = container;
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(child: SmartRoutingView()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Default exit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Japan'));
    await tester.pumpAndSettle();

    expect(find.text('85 ms'), findsOneWidget);
    expect(find.text('320 ms'), findsOneWidget);
    expect(find.text('Timeout'), findsOneWidget);
    final regionRow = find.ancestor(
      of: find.text('Select entire region'),
      matching: find.byType(DecorationListItem),
    );
    expect(
      find.descendant(of: regionRow, matching: find.byTooltip('Delay test')),
      findsOneWidget,
    );
    final positions = [
      for (final label in ['JP Fast', 'JP Slow', 'JP Untested', 'JP Timeout'])
        tester.getTopLeft(find.text(label)).dy,
    ];
    expect(positions, orderedEquals([...positions]..sort()));

    final fastRow = find.ancestor(
      of: find.text('JP Fast'),
      matching: find.byType(DecorationListItem),
    );
    await tester.tap(
      find.descendant(
        of: fastRow,
        matching: find.byTooltip('Deprioritize node'),
      ),
    );
    await tester.pumpAndSettle();

    expect(container.read(smartRoutingProvider).deprioritizedNodeIds, {
      'node-jp-4',
    });
    final blockedPositions = [
      for (final label in ['JP Slow', 'JP Untested', 'JP Timeout', 'JP Fast'])
        tester.getTopLeft(find.text(label)).dy,
    ];
    expect(blockedPositions, orderedEquals([...blockedPositions]..sort()));

    await tester.tap(find.text('JP Fast'));
    await tester.pumpAndSettle();
    expect(container.read(smartRoutingProvider).defaultExitId, isNull);
    expect(find.text('Select entire region'), findsOneWidget);
    expect(find.text('JP Fast'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('failed node block reverts optimistic position and state', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1100, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final nodes = <SmartNode>[
      (id: 'node-jp-1', profileId: 1, name: 'JP Slow', source: 'Sub A'),
      (id: 'node-jp-2', profileId: 1, name: 'JP Fast', source: 'Sub A'),
    ];
    final container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith(TestProfiles.new),
        smartRoutingProvider.overrideWithBuild(
          (_, _) => const SmartRoutingSettings(profileIds: {1}),
        ),
        smartRoutingPoolProvider.overrideWith(
          (ref) async => (nodes: nodes, unavailable: <int>{}),
        ),
        setupActionProvider.overrideWith(_RejectRouting.new),
      ],
    );
    container
        .read(delayDataSourceProvider.notifier)
        .setDelay(
          const Delay(name: 'node-jp-1', url: defaultTestUrl, value: 320),
        );
    container
        .read(delayDataSourceProvider.notifier)
        .setDelay(
          const Delay(name: 'node-jp-2', url: defaultTestUrl, value: 85),
        );
    globalState.container = container;
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(child: SmartRoutingView()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Default exit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Japan'));
    await tester.pumpAndSettle();

    final fastRow = find.ancestor(
      of: find.text('JP Fast'),
      matching: find.byType(DecorationListItem),
    );
    await tester.tap(
      find.descendant(
        of: fastRow,
        matching: find.byTooltip('Deprioritize node'),
      ),
    );
    await tester.pumpAndSettle();

    expect(container.read(smartRoutingProvider).deprioritizedNodeIds, isEmpty);
    expect(
      tester.getTopLeft(find.text('JP Fast')).dy,
      lessThan(tester.getTopLeft(find.text('JP Slow')).dy),
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('category form can exclude a subscription from its exit list', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1100, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final profiles = [
      Profile.normal(
        label: 'Sub A',
        url: 'https://a.example.test',
      ).copyWith(id: 1),
      Profile.normal(
        label: 'Sub B',
        url: 'https://b.example.test',
      ).copyWith(id: 2),
    ];
    final nodes = <SmartNode>[
      (id: 'node-a', profileId: 1, name: 'JP From A', source: 'Sub A'),
      (id: 'node-b', profileId: 2, name: 'JP From B', source: 'Sub B'),
    ];
    final container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith(() => TestProfiles(profiles)),
        smartRoutingProvider.overrideWithBuild(
          (_, _) => const SmartRoutingSettings(profileIds: {1, 2}),
        ),
        smartRoutingPoolProvider.overrideWith(
          (ref) async => (nodes: nodes, unavailable: <int>{}),
        ),
        setupActionProvider.overrideWith(_AcceptRouting.new),
      ],
    );
    globalState.container = container;
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(child: SmartRoutingView()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('AI services'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sub A'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();

    expect(
      container
          .read(smartRoutingProvider)
          .categories
          .firstWhere((category) => category.excludedProfileIds.isNotEmpty)
          .excludedProfileIds,
      {1},
    );
    final aiRow = find.ancestor(
      of: find.text('AI services'),
      matching: find.byType(DecorationListItem),
    );
    await tester.tap(
      find.descendant(of: aiRow, matching: find.text('Use default exit')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Japan'));
    await tester.pumpAndSettle();

    expect(find.text('JP From A'), findsNothing);
    expect(find.text('JP From B'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}

IconButton _routingButton(WidgetTester tester) => tester.widget<IconButton>(
  find.byWidgetPredicate(
    (widget) => widget is IconButton && widget.tooltip == 'Smart routing',
  ),
);

class _RoutingFilePicker extends FilePickerPlatform {
  String? savedName;
  Uint8List? savedBytes;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => _RoutingRuleFile();

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    Function(FilePickerStatus)? onFileSaving,
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    savedName = fileName;
    savedBytes = bytes;
    return Uri(scheme: 'content', host: 'test', path: '/$fileName');
  }
}

final class _RoutingRuleFile extends PlatformFile {
  @override
  Future<Uint8List> readAsBytes() async => Uint8List.fromList(
    utf8.encode('''
categories:
  - id: research
    name: "研发: #网络"
    rules:
      - kind: domain
        value: research.example
    lockExit: true
'''),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AcceptRouting extends SetupAction {
  @override
  void build() {}

  @override
  Future<void> saveSmartRouting(
    SmartRoutingSettings Function(SmartRoutingSettings) edit,
  ) async {
    final next = edit(ref.read(smartRoutingProvider));
    ref.read(smartRoutingProvider.notifier).value = next;
  }
}

class _RejectRouting extends SetupAction {
  @override
  void build() {}

  @override
  Future<void> saveSmartRouting(
    SmartRoutingSettings Function(SmartRoutingSettings) edit,
  ) async {
    throw StateError('test candidate rejected');
  }
}
