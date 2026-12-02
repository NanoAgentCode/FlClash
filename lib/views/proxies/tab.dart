import 'dart:async';
import 'dart:math';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/common.dart';
import 'package:fl_clash/models/smart_routing.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'card.dart';
import 'common.dart';
import 'group_tabs.dart';

class ProxiesTabView extends ConsumerStatefulWidget {
  const ProxiesTabView({super.key});

  static Map<String, PageStorageKey> pageListStoreMap = {};

  @override
  ConsumerState<ProxiesTabView> createState() => ProxiesTabViewState();
}

class ProxiesTabViewState extends ConsumerState<ProxiesTabView>
    with TickerProviderStateMixin {
  TabController? _tabController;
  final Map<String, ScrollController> _scrollControllers = {};
  int _columns = 1;

  @override
  void initState() {
    super.initState();
    ref.listenManual(proxiesTabControllerStateProvider, (prev, next) {
      if (prev == next) {
        return;
      }
      if (!stringListEquality.equals(prev?.groupNames, next.groupNames)) {
        final groupNames = next.groupNames;
        final currentGroupName = next.currentGroupName;
        final priorIndex = _tabController?.index;
        final priorGroup = priorIndex == null
            ? null
            : prev?.groupNames.elementAtOrNull(priorIndex);
        final activeRouting = ref.read(smartRoutingStatusProvider).applied;
        final preferred = activeRouting == null ? currentGroupName : priorGroup;
        final index = groupNames.indexOf(preferred ?? '');
        _updateTabController(groupNames.length, index);
      }
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _destroyTabController();
    for (final controller in _scrollControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  ScrollController _scrollControllerOf(String groupName) {
    return _scrollControllers.putIfAbsent(
      groupName,
      () => sheetScrollController(context),
    );
  }

  // The page of a dropped group still holds its controller until this frame
  // unmounts it.
  void _pruneScrollControllers(List<Group> groups) {
    final names = {for (final group in groups) group.name};
    final dropped = [
      for (final entry in _scrollControllers.entries)
        if (!names.contains(entry.key)) entry,
    ];
    for (final entry in dropped) {
      _scrollControllers.remove(entry.key);
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => entry.value.dispose(),
      );
    }
  }

  void scrollToGroupSelected() {
    final group = currentGroup;
    final controller = _scrollControllers[group?.name];
    if (group == null || controller == null) {
      return;
    }
    final cardType = ref.read(proxiesTabStateProvider).proxyCardType;
    final rowOffset = selectedRowOffset(
      proxies: group.all,
      selectedProxyName: ref.read(selectedProxyNameProvider(group.name)),
      columns: _columns,
      rowExtent: getRowExtent(cardType),
    );
    if (rowOffset == null) {
      return;
    }
    animateScrollTo(controller, rowOffset);
  }

  Future<void> delayTestCurrentGroup() async {
    final group = currentGroup;
    if (group == null) {
      return;
    }
    await ref
        .read(proxiesActionProvider.notifier)
        .delayTestPageGroup(group.name);
  }

  Group? get currentGroup {
    return _getGroup(_tabController?.index);
  }

  Group? _getGroup(int? index) {
    final groups = ref.read(proxiesTabStateProvider).groups;
    if (index == null || index < 0 || index >= groups.length) {
      return null;
    }
    return groups[index];
  }

  void _tabControllerListener([int? index]) {
    final group = _getGroup(index ?? _tabController?.index);
    if (group == null) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      ref
          .read(proxiesActionProvider.notifier)
          .updateCurrentGroupName(group.name);
    });
  }

  void _destroyTabController() {
    _tabController?.removeListener(_tabControllerListener);
    _tabController?.dispose();
    _tabController = null;
  }

  // An empty group list keeps the previous controller: the outgoing tab bar
  // still drives it while the empty state animates in.
  void _updateTabController(int length, int index) {
    if (length == 0) {
      return;
    }
    _destroyTabController();
    final realIndex = index == -1 ? 0 : index;
    final controller = TabController(
      length: length,
      initialIndex: realIndex,
      vsync: this,
    );
    _tabController = controller;
    _tabControllerListener(realIndex);
    controller.addListener(_tabControllerListener);
  }

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    ref.watch(themeSettingProvider.select((state) => state.textScale));
    final groups = ref.watch(
      proxiesTabStateProvider.select((state) => state.groups),
    );
    final cardType = ref.watch(
      proxiesTabStateProvider.select((state) => state.proxyCardType),
    );
    final proxiesLayout = ref.watch(
      proxiesStyleSettingProvider.select((state) => state.layout),
    );
    final isSearching = ref.watch(
      queryProvider(
        QueryTag.proxies,
      ).select((query) => SearchQuery(query).isNotEmpty),
    );
    _pruneScrollControllers(groups);
    final controller = _tabController;
    final routing = ref.watch(
      smartRoutingStatusProvider.select((state) => state.applied),
    );
    final labels = {
      if (routing != null) ...{
        smartNodePoolGroup: appLocalizations.smartAllNodes,
        for (final category in routing.categories)
          category.group:
              '${appLocalizations.smartRoute} · ${category.label(appLocalizations)}',
      },
    };
    return NullStatusSwitcher(
      isEmpty: groups.isEmpty || controller == null,
      isSearching: isSearching,
      nullStatus: NullStatus(
        illustration: NullStatusIllustration.proxies,
        label: appLocalizations.nullTip(appLocalizations.proxies),
      ),
      child: controller == null
          ? const SizedBox.shrink()
          : AppBarClearance(
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.only(
                      top: context.contentTopPadding - context.appBarInset,
                      bottom: 16,
                    ),
                    child: GroupTabs(
                      controller: controller,
                      groups: groups,
                      labels: labels,
                    ),
                  ),
                  Expanded(
                    child: WidthBuilder(
                      builder: (_, width) {
                        final columns = getProxiesColumns(
                          max(width - 32, 0),
                          proxiesLayout,
                        );
                        _columns = columns;
                        return TabBarView(
                          controller: controller,
                          children: [
                            for (final group in groups)
                              ProxyGroupView(
                                key: ValueKey(group.name),
                                controller: _scrollControllerOf(group.name),
                                group: group,
                                columns: columns,
                                cardType: cardType,
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class ProxyGroupView extends ConsumerWidget {
  final Group group;
  final ScrollController controller;
  final int columns;
  final ProxyCardType cardType;

  const ProxyGroupView({
    super.key,
    required this.group,
    required this.controller,
    required this.columns,
    required this.cardType,
  });

  PageStorageKey _getPageStorageKey(WidgetRef ref) {
    final profile = ref.read(currentProfileProvider);
    final key =
        '${profile?.id}_${ScrollPositionCacheKey.proxiesTabList.name}_${group.name}';
    return ProxiesTabView.pageListStoreMap.updateCacheValue(
      key,
      () => PageStorageKey(key),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final proxies = group.all;
    final list = Scrollbar(
      controller: controller,
      thumbVisibility: true,
      child: ArrivalCacheExtentBuilder(
        builder: (cacheExtent) => GridView.builder(
          key: _getPageStorageKey(ref),
          controller: controller,
          scrollCacheExtent: cacheExtent,
          padding: context.listInsets.page(bottom: 16 + context.bottomInset),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: proxyGridSpacing,
            crossAxisSpacing: 8,
            mainAxisExtent: getItemHeight(cardType),
          ),
          itemCount: proxies.length,
          addAutomaticKeepAlives: false,
          findChildIndexCallback: proxyIndexFinder(proxies),
          itemBuilder: (_, index) {
            final proxy = proxies[index];
            return MemoBuilder(
              key: ValueKey(proxy.name),
              inputs: [proxy, group.name, group.type, group.testUrl, cardType],
              builder: (_) => ProxyCard(
                testUrl: group.testUrl,
                groupType: group.type,
                type: cardType,
                proxy: proxy,
                groupName: group.name,
              ),
            );
          },
        ),
      ),
    );
    final routing = ref.watch(
      smartRoutingStatusProvider.select((state) => state.applied),
    );
    final category = routing?.categories
        .where((item) => item.group == group.name)
        .firstOrNull;
    if (category == null) return list;
    final l10n = context.appLocalizations;
    final exit = ref.watch(
      groupsProvider.select((groups) => groups.getGroup(group.name)?.now),
    );
    final defaultExit = routing?.defaultExitId;
    final region = smartRegionCodeOfExit(exit);
    final usesDefault =
        !category.isDirect &&
        category.exitId == null &&
        exit != null &&
        (exit == defaultExit ||
            (region != null && region == smartRegionCodeOfExit(defaultExit)));
    final node = ref.watch(
      smartRoutingNodeIndexProvider.select((nodes) => nodes[exit]),
    );
    final label = category.isDirect
        ? 'DIRECT'
        : smartRegionExitLabel(l10n, exit) ??
              (node == null
                  ? l10n.smartInvalidExit
                  : '${node.name} · ${node.source}');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: context.listInsets.page(bottom: 8),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: Text(
                  usesDefault ? '${l10n.smartInherit} · $label' : label,
                ),
              ),
              if (!category.isDirect && category.exitId != null)
                TextButton(
                  onPressed: () => ref
                      .read(proxiesActionProvider.notifier)
                      .changeProxy(groupName: group.name, proxyName: ''),
                  child: Text(l10n.smartInherit),
                ),
            ],
          ),
        ),
        Expanded(child: list),
      ],
    );
  }
}
