import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/smart_routing.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/foundation.dart'
    show ValueListenable, listEquals, setEquals;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

part 'exit_picker.dart';

class SmartRoutingView extends ConsumerStatefulWidget {
  const SmartRoutingView({super.key});

  @override
  ConsumerState<SmartRoutingView> createState() => _SmartRoutingViewState();
}

class _SmartRoutingViewState extends ConsumerState<SmartRoutingView> {
  SmartRoutingSettings? _draft;
  SmartRoutingSettings? _draftBase;
  String? _error;
  bool _saving = false;
  bool _sorting = false;

  SmartRoutingSettings get _settings =>
      _draftAgainst(ref.read(smartRoutingProvider));

  SmartRoutingSettings _draftAgainst(SmartRoutingSettings current) {
    final base = _draftBase;
    final draft = _draft;
    if (draft == null || base == null || current == base) {
      return draft ?? current;
    }
    final before = {for (final item in base.categories) item.id: item};
    final latest = {for (final item in current.categories) item.id: item};
    return draft.copyWith(
      enabled: draft.enabled == base.enabled ? current.enabled : draft.enabled,
      profileIds: setEquals(draft.profileIds, base.profileIds)
          ? current.profileIds
          : draft.profileIds,
      defaultExitId: draft.defaultExitId == base.defaultExitId
          ? current.defaultExitId
          : draft.defaultExitId,
      deprioritizedNodeIds:
          setEquals(draft.deprioritizedNodeIds, base.deprioritizedNodeIds)
          ? current.deprioritizedNodeIds
          : draft.deprioritizedNodeIds,
      categories: listEquals(draft.categories, base.categories)
          ? current.categories
          : [
              for (final item in draft.categories)
                if (latest[item.id] case final existing?
                    when before[item.id]?.exitId == item.exitId)
                  item.copyWith(exitId: existing.exitId)
                else
                  item,
            ],
    );
  }

  void _edit(SmartRoutingSettings Function(SmartRoutingSettings) update) {
    if (_saving) return;
    setState(() {
      final saved = ref.read(smartRoutingProvider);
      _draft = update(_draftAgainst(saved));
      _draftBase = saved;
    });
    unawaited(_save());
  }

  void _toggleSorting() {
    setState(() => _sorting = !_sorting);
  }

  void _toggleCategoryLock(SmartCategory category) {
    _edit(
      (state) => state.copyWith(
        categories: [
          for (final item in state.categories)
            item.id == category.id
                ? item.copyWith(lockExit: !item.lockExit)
                : item,
        ],
      ),
    );
  }

  Future<bool> _toggleBlockedNode(String nodeId) async {
    final l10n = context.appLocalizations;
    try {
      await ref.read(setupActionProvider.notifier).saveSmartRouting((state) {
        final next = {...state.deprioritizedNodeIds};
        if (!next.add(nodeId)) {
          next.remove(nodeId);
        }
        return state.copyWith(deprioritizedNodeIds: next);
      });
      return true;
    } catch (error) {
      dialogs.showBanner(
        smartRoutingError(error, l10n),
        level: BannerLevel.error,
      );
      return false;
    }
  }

  Future<void> _exportRules() async {
    final l10n = context.appLocalizations;
    final payload = const JsonEncoder.withIndent('  ').convert({
      'categories': [for (final item in _settings.categories) item.toJson()],
    });
    final saved = await globalState.safeRun<bool>(() async {
      final path = await picker.saveFile(
        'smart-routing-rules.json',
        Uint8List.fromList(utf8.encode(payload)),
      );
      return path != null;
    }, title: l10n.exportFile);
    if (saved == true && mounted) {
      dialogs.showBanner(l10n.exportSuccess, level: BannerLevel.success);
    }
  }

  Future<void> _importRules(List<SmartNode> nodes) async {
    final l10n = context.appLocalizations;
    final file = await globalState.safeRun(picker.pickerFile);
    if (file == null || !mounted) return;
    final imported = await globalState.safeRun<List<SmartCategory>>(() async {
      final decoded = jsonDecode(utf8.decode(await file.readBytes()));
      final rawList = switch (decoded) {
        {'categories': final List list} => list,
        final List list => list,
        _ => throw MessageException(l10n.smartInvalidCategory),
      };
      final categories = [
        for (final entry in rawList)
          if (entry is Map)
            SmartCategory.fromJson(Map<String, dynamic>.from(entry))
          else
            throw MessageException(l10n.smartInvalidCategory),
      ];
      if (categories.isEmpty) {
        throw MessageException(l10n.smartInvalidCategory);
      }
      final nonFallback = categories.where((c) => !c.isFallback).toList();
      final fallback =
          categories.where((c) => c.isFallback).firstOrNull ??
          const SmartCategory(id: 'other');
      if (!nonFallback.any((c) => c.isDirect)) {
        nonFallback.add(defaultSmartCategories.firstWhere((c) => c.isDirect));
      }
      final normalized = [
        for (final item in [...nonFallback, fallback])
          _sanitizeImportedCategory(item, nodes),
      ];
      validateSmartRouting(
        _settings.copyWith(enabled: false, categories: normalized),
        nodes,
        smartCategoryLabels(l10n),
      );
      return normalized;
    }, title: l10n.importFile);
    if (imported != null && mounted) {
      _edit((state) => state.copyWith(categories: imported));
    }
  }

  SmartCategory _sanitizeImportedCategory(
    SmartCategory item,
    List<SmartNode> nodes,
  ) {
    final participating = _settings.profileIds;
    final excluded = item.isDirect
        ? const <int>{}
        : item.excludedProfileIds.intersection(participating);
    final sanitized = item.copyWith(
      excludedProfileIds: excluded,
      lockExit: item.isDirect ? false : item.lockExit,
      rules: item.isFallback ? const [] : item.rules,
      exitId: item.isDirect ? null : item.exitId,
    );
    if (sanitized.exitId == null) return sanitized;
    final blocked = _settings.deprioritizedNodeIds;
    final eligible = [
      for (final node in smartCategoryNodes(sanitized, nodes))
        if (!blocked.contains(node.id)) node,
    ];
    final available = {
      for (final node in eligible) node.id,
      for (final region in smartNodesByRegion(eligible).keys.nonNulls)
        smartRegionExitId(region),
    };
    return available.contains(sanitized.exitId)
        ? sanitized
        : sanitized.copyWith(exitId: null);
  }

  Future<void> _save() async {
    if (_saving) return;
    final l10n = context.appLocalizations;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(setupActionProvider.notifier)
          .saveSmartRouting(_draftAgainst);
      if (mounted) {
        setState(() {
          _draft = null;
          _draftBase = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          final saved = ref.read(smartRoutingProvider);
          _draft = _draftAgainst(saved).copyWith(enabled: saved.enabled);
          _draftBase = saved;
          _error = smartRoutingError(error, l10n);
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickProfiles(SmartPoolPreview? preview) async {
    final profiles = ref
        .read(profilesProvider)
        .where((profile) => profile.type == ProfileType.url);
    final l10n = context.appLocalizations;
    final selected = {..._settings.profileIds}
      ..retainAll(profiles.map((profile) => profile.id));
    final counts = <int, int>{};
    for (final node in preview?.nodes ?? const <SmartNode>[]) {
      counts.update(node.profileId, (count) => count + 1, ifAbsent: () => 1);
    }
    final result = await showFormSheet<Set<int>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => FormPage(
          title: l10n.smartParticipants,
          onSave: () => Navigator.of(context).pop(selected),
          children: [
            if (profiles.isEmpty)
              ErrorBanner(message: l10n.smartEmptyPool)
            else
              generateSection(
                items: [
                  for (final profile in profiles)
                    ListItem.toggle(
                      title: Text(profile.realLabel),
                      subtitle: Text(
                        preview?.unavailable.contains(profile.id) == true
                            ? l10n.smartSourceUnavailable
                            : preview == null
                            ? l10n.nodes
                            : '${counts[profile.id] ?? 0} · ${l10n.nodes}',
                      ),
                      value: selected.contains(profile.id),
                      onChanged: (value) => setSheetState(() {
                        if (value) {
                          selected.add(profile.id);
                        } else {
                          selected.remove(profile.id);
                        }
                      }),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
    if (result != null && mounted) {
      _edit((state) => state.copyWith(profileIds: result));
    }
  }

  Future<void> _pickExit(
    List<SmartNode> nodes, [
    SmartCategory? category,
  ]) async {
    final l10n = context.appLocalizations;
    final settings = _settings;
    final eligibleNodes = category == null
        ? nodes
        : smartCategoryNodes(category, nodes);
    final chosen = await _showExitPicker(
      context,
      title: category?.label(l10n) ?? l10n.smartDefaultExit,
      nodes: eligibleNodes,
      selectedId: category == null ? settings.defaultExitId : category.exitId,
      clearLabel: category != null
          ? l10n.smartInherit
          : settings.enabled
          ? null
          : l10n.remove,
      blockedNodeIds: ref.read(smartRoutingProvider).deprioritizedNodeIds,
      onToggleBlocked: _toggleBlockedNode,
    );
    if (chosen == null || !mounted) return;
    _edit((state) {
      if (category == null) return state.copyWith(defaultExitId: chosen.id);
      return state.copyWith(
        categories: [
          for (final item in state.categories)
            item.id == category.id ? item.copyWith(exitId: chosen.id) : item,
        ],
      );
    });
  }

  Future<void> _editCategory(
    List<SmartNode> nodes, [
    SmartCategory? category,
  ]) async {
    final l10n = context.appLocalizations;
    final settings = _settings;
    final profiles = [
      for (final profile in ref.read(profilesProvider))
        if (profile.type == ProfileType.url &&
            settings.profileIds.contains(profile.id))
          profile,
    ];
    final counts = <int, int>{};
    for (final node in nodes) {
      counts.update(node.profileId, (count) => count + 1, ifAbsent: () => 1);
    }
    final result = await showFormSheet<SmartCategory>(
      context: context,
      builder: (_) => _CategoryForm(
        category: category,
        profiles: profiles,
        nodeCounts: counts,
        reservedNames: {
          for (final item in settings.categories)
            if (item.id != category?.id) item.label(l10n).toLowerCase(),
        },
      ),
    );
    if (result == null || !mounted) return;
    final blocked = _settings.deprioritizedNodeIds;
    final eligible = [
      for (final node in smartCategoryNodes(result, nodes))
        if (!blocked.contains(node.id)) node,
    ];
    final available = {
      for (final node in eligible) node.id,
      for (final region in smartNodesByRegion(eligible).keys.nonNulls)
        smartRegionExitId(region),
    };
    final updated = result.exitId != null && !available.contains(result.exitId)
        ? result.copyWith(exitId: null)
        : result;
    _edit(
      (state) => state.copyWith(
        categories: [
          for (final item in state.categories)
            if (category == null) ...[
              if (item.isFallback) updated,
              item,
            ] else if (item.id == updated.id)
              updated
            else
              item,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(smartRoutingProvider);
    final status = ref.watch(smartRoutingStatusProvider);
    final preview = ref.watch(smartRoutingPoolProvider).value;
    final mode = ref.watch(
      patchClashConfigProvider.select((value) => value.mode),
    );
    final l10n = context.appLocalizations;
    final draft = _draftAgainst(saved);
    final nodes = [
      for (final node in preview?.nodes ?? status.nodes)
        if (draft.profileIds.contains(node.profileId)) node,
    ];
    final activeNodes = [
      for (final node in nodes)
        if (!draft.deprioritizedNodeIds.contains(node.id)) node,
    ];
    final activeRegions = smartNodesByRegion(activeNodes);
    final nodeLabels = {
      for (final node in activeNodes) node.id: '${node.name} · ${node.source}',
    };
    final categories = draft.categories
        .where((item) => !item.isFallback)
        .toList();
    final fallback = draft.categories
        .where((item) => item.isFallback)
        .firstOrNull;
    final totalCategories = categories.length + (fallback == null ? 0 : 1);
    final error = _error ?? status.error;
    final defaultRegion = smartRegionCodeOfExit(draft.defaultExitId);
    final defaultExitLabel =
        smartRegionExitLabel(l10n, draft.defaultExitId) ??
        nodeLabels[draft.defaultExitId] ??
        l10n.smartChooseExit;
    final defaultExitInvalid =
        draft.defaultExitId != null &&
        (defaultRegion != null
            ? !activeRegions.containsKey(defaultRegion)
            : !nodeLabels.containsKey(draft.defaultExitId));

    Widget sortableItemAt(int index) {
      final category = categories[index];
      return SortableItem(
        key: ValueKey(category.id),
        index: index,
        child: ItemPositionProvider(
          position: ItemPosition.get(index, totalCategories),
          child: _categoryRow(category, nodes, activeNodes, nodeLabels),
        ),
      );
    }

    return PopGuard(
      onPop: !_sorting
          ? null
          : (_) {
              setState(() => _sorting = false);
              return false;
            },
      child: Scaffold(
        title: l10n.smartRoute,
        menuItems: [
          PopupMenuItem(
            glyph: AppGlyphs.add,
            label: l10n.smartAddRoutingGroup,
            onPressed: _saving ? null : () => _editCategory(nodes),
          ),
          PopupMenuItem(
            glyph: AppGlyphs.importFile,
            label: l10n.importFile,
            onPressed: _saving ? null : () => _importRules(nodes),
          ),
          PopupMenuItem(
            glyph: AppGlyphs.export,
            label: l10n.exportFile,
            onPressed: _saving ? null : _exportRules,
          ),
        ],
        statusActions: [
          AppBarActionButton(
            data: IconButtonData(
              glyph: AppGlyphs.checkCircle,
              tooltip: l10n.smartRouting,
              isSelected: saved.enabled,
              isLoading: _saving,
              onPressed: _saving
                  ? null
                  : () => _edit(
                      (state) => state.copyWith(enabled: !state.enabled),
                    ),
            ),
            icon: GlyphIcon(AppGlyphs.checkCircle, fill: saved.enabled ? 1 : 0),
          ),
        ],
        body: Builder(
          builder: (context) => CustomScrollView(
            slivers: [
              SliverPadding(
                padding: context.listInsets.page(
                  top: context.sectionsTopPadding,
                  bottom: 20 + context.bottomInset,
                ),
                sliver: SliverMainAxisGroup(
                  slivers: [
                    SliverToBoxAdapter(
                      child: ErrorBanner(
                        message: error == null
                            ? null
                            : '${l10n.smartPending} $error',
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: generateSection(
                        footer: saved.enabled && mode != Mode.rule
                            ? l10n.smartModeInactive
                            : null,
                        items: [
                          _overviewRow(
                            context,
                            glyph: AppGlyphs.profiles,
                            title: l10n.smartParticipants,
                            value: draft.profileIds.length.toString(),
                            onTap: _saving
                                ? null
                                : () => _pickProfiles(preview),
                          ),
                          _overviewRow(
                            context,
                            glyph: AppGlyphs.nodeGroup,
                            title: l10n.smartPool,
                            value: '${activeNodes.length} · ${l10n.nodes}',
                          ),
                          _overviewRow(
                            context,
                            glyph: AppGlyphs.target,
                            title: l10n.smartDefaultExit,
                            value: defaultExitLabel,
                            valueColor: defaultExitInvalid
                                ? context.colorScheme.error
                                : draft.defaultExitId != null
                                ? context.colorScheme.tertiary
                                : null,
                            onTap: _saving ? null : () => _pickExit(nodes),
                          ),
                        ],
                      ),
                    ),
                    SortModeScope(
                      sorting: _sorting,
                      child: SliverMainAxisGroup(
                        slivers: [
                          SliverToBoxAdapter(
                            child: TonalButtonTheme(
                              child: ListHeader(
                                title: l10n.rules,
                                actions: [
                                  if (_sorting || categories.length > 1)
                                    sortModeAction(
                                      context,
                                      sorting: _sorting,
                                      onPressed: _saving
                                          ? null
                                          : _toggleSorting,
                                    ),
                                ],
                              ),
                            ),
                          ),
                          SliverIgnorePointer(
                            ignoring: _saving,
                            sliver: SliverPrismReorderableList(
                              itemCount: categories.length,
                              proxyDecorator: (_, index, animation) =>
                                  commonProxyDecorator(
                                    sortableItemAt(index),
                                    index,
                                    animation,
                                  ),
                              onReorderItem: (oldIndex, newIndex) {
                                _edit(
                                  (state) => state.copyWith(
                                    categories: state.categories.copyAndReorder(
                                      oldIndex,
                                      newIndex,
                                    ),
                                  ),
                                );
                              },
                              itemBuilder: (_, index) => sortableItemAt(index),
                            ),
                          ),
                          if (fallback != null)
                            SliverToBoxAdapter(
                              child: ItemPositionProvider(
                                position: ItemPosition.get(
                                  categories.length,
                                  totalCategories,
                                ),
                                child: _categoryRow(
                                  fallback,
                                  nodes,
                                  activeNodes,
                                  nodeLabels,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _overviewRow(
    BuildContext context, {
    required Glyph glyph,
    required String title,
    required String value,
    Color? valueColor,
    VoidCallback? onTap,
  }) {
    final valueText = DefaultTextStyle.merge(
      style: context.listTitleStyle.copyWith(
        color: valueColor ?? context.colorScheme.onSurfaceVariant,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      child: Text(value),
    );
    return ListItem(
      leading: GlyphIcon(glyph),
      title: Text(title),
      padding: onTap == null ? null : ListItem.chevronPaddingOf(context),
      trailing: onTap == null
          ? valueText
          : Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                Flexible(child: valueText),
                const GlyphIcon(AppGlyphs.chevronForward),
              ],
            ),
      onTap: onTap,
    );
  }

  Widget _categoryRow(
    SmartCategory category,
    List<SmartNode> nodes,
    List<SmartNode> activeNodes,
    Map<String, String> labels,
  ) {
    final l10n = context.appLocalizations;
    final colorScheme = context.colorScheme;
    final exitId = category.exitId;
    final categoryNodes = smartCategoryNodes(category, activeNodes);
    final categoryRegions = smartNodesByRegion(categoryNodes);
    final regionCode = smartRegionCodeOfExit(exitId);
    final resolved = exitId == null
        ? null
        : regionCode != null
        ? categoryRegions.containsKey(regionCode)
              ? smartRegionExitLabel(l10n, exitId)
              : null
        : categoryNodes.any((node) => node.id == exitId)
        ? labels[exitId]
        : null;
    final invalid = !category.isDirect && exitId != null && resolved == null;
    final exitLabel = exitId == null
        ? l10n.smartInherit
        : resolved ?? l10n.smartInvalidExit;
    final exitColor = invalid
        ? colorScheme.onErrorContainer
        : exitId == null
        ? colorScheme.onSurfaceVariant
        : colorScheme.tertiary;
    return DecorationListItem(
      invalid: invalid,
      leading: const GlyphIcon(AppGlyphs.rules),
      title: Text(
        category.label(l10n),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        category.isFallback
            ? 'MATCH'
            : '${category.rules.length} · ${l10n.rules}',
      ),
      onPressed: _saving ? null : () => _editCategory(nodes, category),
      trailing: category.isDirect
          ? Text(
              'DIRECT',
              style: AppTextStyle.subheadline
                  .of(context)
                  .toJetBrainsMono
                  .copyWith(color: colorScheme.success),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                MinIconButtonTheme(
                  child: IconButton(
                    tooltip: l10n.smartLockExit,
                    onPressed: _saving
                        ? null
                        : () => _toggleCategoryLock(category),
                    icon: GlyphIcon(
                      category.lockExit ? AppGlyphs.lock : AppGlyphs.lockOpen,
                      fill: category.lockExit ? 1 : 0,
                      color: invalid
                          ? colorScheme.onErrorContainer
                          : category.lockExit
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Flexible(
                  child: TextButton(
                    onPressed: _saving
                        ? null
                        : () => _pickExit(nodes, category),
                    style: ButtonStyle.from(
                      foregroundColor: exitColor,
                      textStyle: context.listTitleStyle,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 4,
                      children: [
                        Flexible(
                          child: Text(
                            exitLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const GlyphIcon(AppGlyphs.chevronForward),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _CategoryForm extends StatefulWidget {
  const _CategoryForm({
    required this.category,
    required this.profiles,
    required this.nodeCounts,
    required this.reservedNames,
  });

  final SmartCategory? category;
  final List<Profile> profiles;
  final Map<int, int> nodeCounts;
  final Set<String> reservedNames;

  @override
  State<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<_CategoryForm> {
  late String _name = widget.category?.label(context.appLocalizations) ?? '';
  late final List<SmartRule> _rules = [...?widget.category?.rules];
  late final Set<int> _excludedProfileIds = {
    ...?widget.category?.excludedProfileIds,
  };
  late bool _lockExit = widget.category?.lockExit ?? false;
  String? _error;

  Future<void> _rule([int? index]) async {
    final next = await showFormSheet<SmartRule>(
      context: context,
      builder: (_) => _RuleForm(rule: index == null ? null : _rules[index]),
    );
    if (next == null || !mounted) return;
    setState(() {
      if (index == null) {
        _rules.add(next);
      } else {
        _rules[index] = next;
      }
    });
  }

  void _save() {
    final name = _name.trim();
    if (name.isEmpty || widget.reservedNames.contains(name.toLowerCase())) {
      setState(() => _error = context.appLocalizations.smartInvalidCategory);
      return;
    }
    final category = widget.category ?? SmartCategory(id: 'user-$uniqueId');
    final participatingIds = {
      for (final profile in widget.profiles) profile.id,
    };
    Navigator.of(context).pop(
      category.copyWith(
        name: name == widget.category?.label(context.appLocalizations)
            ? category.name
            : name,
        rules: _rules.toList(),
        excludedProfileIds: category.isDirect
            ? const {}
            : _excludedProfileIds.intersection(participatingIds),
        lockExit: category.isDirect ? false : _lockExit,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    return FormPage(
      title: widget.category == null ? l10n.smartAddCategory : l10n.edit,
      onSave: _save,
      error: _error,
      children: [
        generateSection(
          footer: widget.category?.isDirect != true
              ? l10n.smartLockExitDesc
              : null,
          items: [
            FormRow(
              title: l10n.name,
              trailing: FormRowTextField(
                initialValue: _name,
                hintText: l10n.required,
                onChanged: (value) => _name = value,
              ),
            ),
            if (widget.category?.isDirect != true)
              ListItem.toggle(
                title: Text(l10n.smartLockExit),
                value: _lockExit,
                onChanged: (value) => setState(() => _lockExit = value),
              ),
          ],
        ),
        if (widget.category?.isDirect != true && widget.profiles.isNotEmpty)
          generateSection(
            title: l10n.smartParticipants,
            items: [
              for (final profile in widget.profiles)
                ListItem.toggle(
                  title: Text(profile.realLabel),
                  subtitle: Text(
                    '${widget.nodeCounts[profile.id] ?? 0} · ${l10n.nodes}',
                  ),
                  value: !_excludedProfileIds.contains(profile.id),
                  onChanged: (included) => setState(() {
                    if (included) {
                      _excludedProfileIds.remove(profile.id);
                    } else {
                      _excludedProfileIds.add(profile.id);
                    }
                  }),
                ),
            ],
          ),
        if (widget.category?.isFallback != true)
          generateSection(
            title: l10n.rules,
            items: [
              for (final (index, rule) in _rules.indexed)
                DecorationListItem(
                  title: Text(rule.value),
                  subtitle: Text(_kindLabel(rule.kind, l10n)),
                  onPressed: () => _rule(index),
                  trailing: EntryButton.remove(
                    onPressed: () => setState(() => _rules.removeAt(index)),
                  ),
                ),
              DecorationListItem(title: Text(l10n.addRule), onPressed: _rule),
            ],
          ),
      ],
    );
  }
}

String _kindLabel(SmartRuleKind kind, AppLocalizations l10n) => switch (kind) {
  SmartRuleKind.domain => l10n.domain,
  SmartRuleKind.suffix => l10n.smartSuffix,
  SmartRuleKind.keyword => l10n.smartKeyword,
  SmartRuleKind.ipv4 || SmartRuleKind.ipv6 => kind.coreName,
};

class _RuleForm extends StatefulWidget {
  const _RuleForm({required this.rule});

  final SmartRule? rule;

  @override
  State<_RuleForm> createState() => _RuleFormState();
}

class _RuleFormState extends State<_RuleForm> {
  late SmartRuleKind _kind = widget.rule?.kind ?? SmartRuleKind.domain;
  late String _value = widget.rule?.value ?? '';
  bool _invalid = false;

  void _save() {
    final rule = SmartRule(_kind, _value.trim());
    if (!isSmartRuleValid(rule)) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.of(context).pop(rule);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    return FormPage(
      title: widget.rule == null ? l10n.addRule : l10n.edit,
      onSave: _save,
      error: _invalid ? l10n.smartInvalidRule : null,
      children: [
        generateSection(
          items: [
            FormRow(
              title: l10n.smartRuleKind,
              trailing: PopupAnchor(
                targetBuilder: (open) => TextButton(
                  onPressed: open,
                  child: Text(_kindLabel(_kind, l10n)),
                ),
                popupBuilder: (_) => PopupMenu(
                  items: [
                    for (final kind in SmartRuleKind.values)
                      PopupMenuItem(
                        label: _kindLabel(kind, l10n),
                        checked: _kind == kind,
                        onPressed: () => setState(() => _kind = kind),
                      ),
                  ],
                ),
              ),
            ),
            FormRow(
              title: l10n.value,
              invalid: _invalid,
              trailing: FormRowTextField(
                initialValue: _value,
                autocorrect: false,
                onChanged: (value) => _value = value,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
