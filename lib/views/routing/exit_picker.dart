part of 'routing.dart';

const _preferredRegions = ['JP', 'US', 'SG'];

List<MapEntry<String?, List<SmartNode>>> _groupExits(List<SmartNode> nodes) {
  final groups = smartNodesByRegion(nodes);
  int rank(String? region) {
    if (region == null) return _preferredRegions.length + 1;
    final index = _preferredRegions.indexOf(region);
    return index < 0 ? _preferredRegions.length : index;
  }

  return groups.entries.toList()..sort((a, b) {
    final priority = rank(a.key).compareTo(rank(b.key));
    if (priority != 0) return priority;
    final count = b.value.length.compareTo(a.value.length);
    return count == 0 ? (a.key ?? '').compareTo(b.key ?? '') : count;
  });
}

Future<({String? id})?> _showExitPicker(
  BuildContext context, {
  required String title,
  required List<SmartNode> nodes,
  required String? selectedId,
  required String? clearLabel,
  required Set<String> blockedNodeIds,
  required Future<bool> Function(String) onToggleBlocked,
}) async {
  final l10n = context.appLocalizations;
  final groups = _groupExits(nodes);
  final blocked = ValueNotifier<Set<String>>({...blockedNodeIds});
  final pending = <String>{};
  var disposed = false;
  try {
    return await showFormSheet<({String? id})>(
      context: context,
      props: nestedPagedSheetProps,
      builder: (sheetContext) {
        void choose(String? id) => Navigator.of(sheetContext).pop((id: id));
        Future<void> toggleBlocked(String nodeId) async {
          if (!pending.add(nodeId)) return;
          final wasBlocked = blocked.value.contains(nodeId);
          final optimistic = {...blocked.value};
          if (wasBlocked) {
            optimistic.remove(nodeId);
          } else {
            optimistic.add(nodeId);
          }
          blocked.value = optimistic;
          try {
            final ok = await onToggleBlocked(nodeId);
            if (!ok && !disposed) {
              final reverted = {...blocked.value};
              if (wasBlocked) {
                reverted.add(nodeId);
              } else {
                reverted.remove(nodeId);
              }
              blocked.value = reverted;
            }
          } finally {
            pending.remove(nodeId);
          }
        }

        return NestedPagedSheet(
          builder: (context) => Scaffold(
            title: title,
            body: _ExitPickerList(
              children: [
                if (clearLabel != null)
                  generateSection(
                    items: [
                      DecorationListItem(
                        title: Text(clearLabel),
                        isSelected: selectedId == null,
                        trailing: selectedId == null
                            ? const SelectionCheck()
                            : null,
                        onPressed: () => choose(null),
                      ),
                    ],
                  ),
                if (groups.isEmpty)
                  ErrorBanner(message: l10n.smartEmptyPool)
                else
                  generateSection(
                    items: [
                      for (final MapEntry(:key, :value) in groups)
                        _ExitRegionRow(
                          region: key,
                          nodes: value,
                          selectedId: selectedId,
                          blocked: blocked,
                          onToggleBlocked: (nodeId) =>
                              unawaited(toggleBlocked(nodeId)),
                          onChoose: choose,
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  } finally {
    disposed = true;
    blocked.dispose();
  }
}

class _ExitRegionRow extends StatelessWidget {
  const _ExitRegionRow({
    required this.region,
    required this.nodes,
    required this.selectedId,
    required this.blocked,
    required this.onToggleBlocked,
    required this.onChoose,
  });

  final String? region;
  final List<SmartNode> nodes;
  final String? selectedId;
  final ValueListenable<Set<String>> blocked;
  final ValueChanged<String> onToggleBlocked;
  final ValueChanged<String> onChoose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final code = region;
    final label = smartRegionLabel(l10n, code);
    final regionExit = code == null ? null : smartRegionExitId(code);
    return DecorationListItem(
      contentPadding: ListItem.chevronPaddingOf(context),
      leading: code == null
          ? const GlyphIcon(AppGlyphs.nodeGroup)
          : EmojiText(code.countryFlagEmoji),
      title: Text(label),
      subtitle: Text('${nodes.length} · ${l10n.nodes}'),
      isSelected:
          (regionExit != null && regionExit == selectedId) ||
          nodes.any((node) => node.id == selectedId),
      trailing: const GlyphIcon(AppGlyphs.chevronForward),
      onPressed: () => showInSheet<void>(
        context,
        builder: (_) => _ExitRegionNodesView(
          title: label,
          regionExit: regionExit,
          nodes: nodes,
          selectedId: selectedId,
          blocked: blocked,
          onToggleBlocked: onToggleBlocked,
          onChoose: onChoose,
        ),
      ),
    );
  }
}

class _ExitRegionNodesView extends ConsumerWidget {
  const _ExitRegionNodesView({
    required this.title,
    required this.regionExit,
    required this.nodes,
    required this.selectedId,
    required this.blocked,
    required this.onToggleBlocked,
    required this.onChoose,
  });

  final String title;
  final String? regionExit;
  final List<SmartNode> nodes;
  final String? selectedId;
  final ValueListenable<Set<String>> blocked;
  final ValueChanged<String> onToggleBlocked;
  final ValueChanged<String> onChoose;

  static int _delayRank(int? delay) => switch (delay) {
    final value? when value > 0 => 0,
    null => 1,
    _ => 2,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.appLocalizations;
    final delays = <String, int?>{
      for (final node in nodes)
        node.id:
            ref.watch(delayProvider(proxyName: node.id)) ??
            ref.watch(delayProvider(proxyName: node.name)),
    };
    return ValueListenableBuilder<Set<String>>(
      valueListenable: blocked,
      builder: (context, blockedIds, _) {
        final unblockedNodes = [
          for (final node in nodes)
            if (!blockedIds.contains(node.id)) node,
        ];
        final ordered = [...nodes]
          ..sort((a, b) {
            final ma = blockedIds.contains(a.id) ? 1 : 0;
            final mb = blockedIds.contains(b.id) ? 1 : 0;
            if (ma != mb) return ma.compareTo(mb);
            final da = delays[a.id];
            final db = delays[b.id];
            final order = _delayRank(da).compareTo(_delayRank(db));
            if (order != 0) return order;
            if (da != null && db != null && da > 0 && db > 0) {
              return da.compareTo(db);
            }
            return 0;
          });
        return Scaffold(
          title: title,
          body: _ExitPickerList(
            children: [
              if (regionExit case final exitId?)
                generateSection(
                  items: [
                    DecorationListItem(
                      leading: const GlyphIcon(AppGlyphs.bolt),
                      title: Text(l10n.smartSelectRegion),
                      subtitle: Text(l10n.smartRegionAutomatic),
                      isSelected:
                          unblockedNodes.isNotEmpty && exitId == selectedId,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 4,
                        children: [
                          _ExitDelayTrailing(
                            proxyName: exitId,
                            isSelected:
                                unblockedNodes.isNotEmpty &&
                                exitId == selectedId,
                          ),
                          _RegionDelayTestButton(nodes: unblockedNodes),
                        ],
                      ),
                      onPressed: unblockedNodes.isEmpty
                          ? null
                          : () => onChoose(exitId),
                    ),
                  ],
                ),
              generateSection(
                items: [
                  for (final node in ordered)
                    Builder(
                      builder: (context) {
                        final isBlocked = blockedIds.contains(node.id);
                        return _ExitNodeRow(
                          node: node,
                          delay: delays[node.id],
                          isSelected: !isBlocked && node.id == selectedId,
                          isBlocked: isBlocked,
                          onToggleBlocked: () => onToggleBlocked(node.id),
                          onPressed: isBlocked ? null : () => onChoose(node.id),
                        );
                      },
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ExitNodeRow extends StatelessWidget {
  const _ExitNodeRow({
    required this.node,
    required this.delay,
    required this.isSelected,
    required this.isBlocked,
    required this.onToggleBlocked,
    required this.onPressed,
  });

  final SmartNode node;
  final int? delay;
  final bool isSelected;
  final bool isBlocked;
  final VoidCallback onToggleBlocked;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final l10n = context.appLocalizations;
    return DecorationListItem(
      title: EmojiText(
        node.name,
        style: isBlocked
            ? TextStyle(color: colorScheme.onSurfaceVariant)
            : null,
      ),
      subtitle: Text(node.source),
      isSelected: isSelected,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          _DelayAndCheck(delay: delay, isSelected: isSelected),
          MinIconButtonTheme(
            child: IconButton(
              tooltip: l10n.smartDeprioritizeNode,
              onPressed: onToggleBlocked,
              icon: GlyphIcon(
                AppGlyphs.block,
                fill: isBlocked ? 1 : 0,
                color: isBlocked
                    ? colorScheme.error
                    : colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
      onPressed: onPressed,
    );
  }
}

class _ExitDelayTrailing extends ConsumerWidget {
  const _ExitDelayTrailing({required this.proxyName, required this.isSelected});

  final String proxyName;
  final bool isSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final delay = ref.watch(delayProvider(proxyName: proxyName));
    return _DelayAndCheck(delay: delay, isSelected: isSelected);
  }
}

class _RegionDelayTestButton extends ConsumerStatefulWidget {
  const _RegionDelayTestButton({required this.nodes});

  final List<SmartNode> nodes;

  @override
  ConsumerState<_RegionDelayTestButton> createState() =>
      _RegionDelayTestButtonState();
}

class _RegionDelayTestButtonState
    extends ConsumerState<_RegionDelayTestButton> {
  bool _testing = false;

  Future<void> _test() async {
    if (_testing) return;
    final loaded = {
      for (final group in ref.read(groupsProvider))
        for (final proxy in group.all) proxy.name,
    };
    final targets = [
      for (final node in widget.nodes)
        if (loaded.contains(node.id))
          Proxy(name: node.id, type: '')
        else if (loaded.contains(node.name))
          Proxy(name: node.name, type: '')
        else
          Proxy(name: node.id, type: ''),
    ];
    if (targets.isEmpty) return;
    setState(() => _testing = true);
    try {
      await ref.read(proxiesActionProvider.notifier).delayTest(targets);
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_testing) {
      return const SizedBox.square(
        dimension: 32,
        child: Center(child: ActivityIndicator(size: 18)),
      );
    }
    return MinIconButtonTheme(
      child: IconButton(
        tooltip: context.appLocalizations.delayTest,
        onPressed: widget.nodes.isEmpty ? null : _test,
        icon: const GlyphIcon(AppGlyphs.bolt),
      ),
    );
  }
}

class _DelayAndCheck extends StatelessWidget {
  const _DelayAndCheck({required this.delay, required this.isSelected});

  final int? delay;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final delay = this.delay;
    if (delay == null && !isSelected) {
      return const SizedBox.shrink();
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        if (delay != null)
          Text(
            delay > 0
                ? '$delay ms'
                : delayFailureText(delay, context.appLocalizations),
            maxLines: 1,
            style: AppTextStyle.caption2
                .of(context, emphasized: true)
                .copyWith(color: context.colorScheme.delayColor(delay)),
          ),
        if (isSelected) const SelectionCheck(),
      ],
    );
  }
}

class _ExitPickerList extends StatelessWidget {
  const _ExitPickerList({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView(
      shrinkWrap: true,
      padding: context.listInsets.page(
        top: context.sectionsTopPadding,
        bottom: 20 + context.bottomInset,
      ),
      children: children,
    );
  }
}
