part of '../action.dart';

typedef SmartPoolPreview = ({List<SmartNode> nodes, Set<int> unavailable});

Future<SmartSource> _smartSource(
  CoreController core,
  Profile profile,
  List<Script> scripts,
) async {
  try {
    var config = await core.readConfig(profile.id);
    final script = scripts
        .where((item) => item.id == profile.scriptId)
        .firstOrNull;
    final content = await script?.content;
    if (content != null && content.isNotEmpty) {
      config = await handleEvaluate(content, config);
    }
    return (id: profile.id, label: profile.realLabel, config: config);
  } catch (_) {
    throw SmartRoutingException(SmartIssue.source, profile.realLabel);
  }
}

Future<List<SmartSource>> _smartSources(Ref ref, Set<int> ids) async {
  if (ids.isEmpty) return [];
  final profiles = ref.read(profilesProvider);
  final core = ref.read(coreHandlerProvider);
  final selected = [
    for (final id in ids)
      if (profiles.getProfile(id) case final profile?
          when profile.type == ProfileType.url)
        profile,
  ];
  final scripts = selected.any((profile) => profile.scriptId != null)
      ? await ref.read(scriptsProvider.future)
      : const <Script>[];
  return [
    for (final profile in selected) await _smartSource(core, profile, scripts),
  ];
}

@riverpod
Future<SmartPoolPreview> smartRoutingPool(Ref ref) async {
  final profiles = ref
      .watch(profilesProvider)
      .where((profile) => profile.type == ProfileType.url);
  final core = ref.watch(coreHandlerProvider);
  final scripts = profiles.any((profile) => profile.scriptId != null)
      ? await ref.watch(scriptsProvider.future)
      : const <Script>[];
  final sources = <SmartSource>[];
  final unavailable = <int>{};
  for (final profile in profiles) {
    try {
      sources.add(await _smartSource(core, profile, scripts));
    } on SmartRoutingException {
      unavailable.add(profile.id);
    }
  }
  return (nodes: await compute(smartNodes, sources), unavailable: unavailable);
}
