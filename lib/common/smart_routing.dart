import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:fl_clash/common/yaml_writer.dart';
import 'package:fl_clash/models/smart_routing.dart';
import 'package:yaml/yaml.dart';

part 'smart_exit_regions.dart';

typedef SmartSource = ({int id, String label, Map<String, dynamic> config});

typedef SmartNode = ({String id, int profileId, String name, String source});

typedef SmartCompilation = ({
  String yaml,
  List<SmartNode> nodes,
  Map<String, String> selections,
  int groups,
  int rules,
});

enum SmartIssue { category, rule, emptyPool, exit, source, dialer, dns }

class SmartRoutingException implements Exception {
  const SmartRoutingException(this.issue, [this.detail = '']);

  final SmartIssue issue;
  final String detail;

  @override
  String toString() => detail.isEmpty ? issue.name : '${issue.name}: $detail';
}

String _nodeId(int profileId, String name) =>
    'SmartNode-$profileId-${sha256.convert(utf8.encode(name))}';

Iterable<({SmartNode node, Map<String, dynamic> definition})> _nodes(
  SmartSource source,
) sync* {
  final raw = source.config['proxies'];
  if (raw is! List) return;
  final seen = <String>{};
  for (final item in raw.whereType<Map>()) {
    final name = item['name'];
    if (name is! String || name.isEmpty || !seen.add(name)) continue;
    yield (
      node: (
        id: _nodeId(source.id, name),
        profileId: source.id,
        name: name,
        source: source.label,
      ),
      definition: Map<String, dynamic>.from(item),
    );
  }
}

List<SmartNode> smartNodes(List<SmartSource> sources) => [
  for (final source in sources)
    for (final entry in _nodes(source)) entry.node,
];

List<SmartNode> smartCategoryNodes(
  SmartCategory category,
  List<SmartNode> nodes,
) {
  if (category.excludedProfileIds.isEmpty) return nodes;
  return [
    for (final node in nodes)
      if (!category.excludedProfileIds.contains(node.profileId)) node,
  ];
}

List<SmartNode> _unblocked(List<SmartNode> nodes, Set<String> blocked) => [
  for (final node in nodes)
    if (!blocked.contains(node.id)) node,
];

final _hostLabel = RegExp(r'^[a-z0-9_](?:[a-z0-9_-]{0,61}[a-z0-9_])?$');
final _keyword = RegExp(r'^[a-z0-9_.-]+$');
final _categoryId = RegExp(r'^[a-z0-9-]+$');

bool isSmartRuleValid(SmartRule rule) {
  final value = rule.value.trim().toLowerCase();
  switch (rule.kind) {
    case SmartRuleKind.domain:
    case SmartRuleKind.suffix:
      return value.length <= 253 && value.split('.').every(_hostLabel.hasMatch);
    case SmartRuleKind.keyword:
      return _keyword.hasMatch(value);
    case SmartRuleKind.ipv4:
    case SmartRuleKind.ipv6:
      final parts = value.split('/');
      if (parts.length != 2 ||
          parts[0].contains('%') ||
          !RegExp(r'^\d{1,3}$').hasMatch(parts[1])) {
        return false;
      }
      final ip = InternetAddress.tryParse(parts[0]);
      final ipv4 = rule.kind == SmartRuleKind.ipv4;
      return ip?.type ==
              (ipv4 ? InternetAddressType.IPv4 : InternetAddressType.IPv6) &&
          int.parse(parts[1]) <= (ipv4 ? 32 : 128);
  }
}

void validateSmartRouting(
  SmartRoutingSettings settings,
  List<SmartNode> nodes,
  Map<String, String> labels,
) {
  final categories = settings.categories;
  if (categories.isEmpty ||
      !categories.last.isFallback ||
      categories.where((category) => category.isDirect).length != 1) {
    throw const SmartRoutingException(SmartIssue.category);
  }
  final ids = <String>{};
  final names = <String>{};
  final blocked = settings.deprioritizedNodeIds;
  final unblocked = _unblocked(nodes, blocked);
  final available = {
    for (final node in unblocked) node.id,
    for (final region in smartNodesByRegion(unblocked).keys.nonNulls)
      smartRegionExitId(region),
  };
  for (final category in categories) {
    final name = category.name ?? labels[category.id] ?? category.id;
    if (!_categoryId.hasMatch(category.id) ||
        !ids.add(category.id) ||
        name.trim().isEmpty ||
        !names.add(name.trim().toLowerCase()) ||
        (category.isDirect && category.exitId != null) ||
        (category.isFallback && category.rules.isNotEmpty)) {
      throw SmartRoutingException(SmartIssue.category, name);
    }
    for (final rule in category.rules) {
      if (!isSmartRuleValid(rule)) {
        throw SmartRoutingException(SmartIssue.rule, rule.value);
      }
    }
  }

  final defaultExit = settings.defaultExitId;
  if (available.isEmpty && settings.enabled) {
    throw const SmartRoutingException(SmartIssue.emptyPool);
  }
  if (defaultExit == null
      ? settings.enabled
      : !available.contains(defaultExit)) {
    throw const SmartRoutingException(SmartIssue.exit);
  }
  for (final category in categories) {
    if (category.isDirect) continue;
    final categoryNodes = _unblocked(
      smartCategoryNodes(category, nodes),
      blocked,
    );
    final categoryAvailable = category.excludedProfileIds.isEmpty
        ? available
        : {
            for (final node in categoryNodes) node.id,
            for (final region in smartNodesByRegion(
              categoryNodes,
            ).keys.nonNulls)
              smartRegionExitId(region),
          };
    final label = category.name ?? labels[category.id] ?? category.id;
    if (settings.enabled &&
        category.excludedProfileIds.isNotEmpty &&
        categoryNodes.isEmpty) {
      throw SmartRoutingException(SmartIssue.exit, label);
    }
    if (category.exitId case final id? when !categoryAvailable.contains(id)) {
      throw SmartRoutingException(SmartIssue.exit, label);
    }
  }
}

SmartCompilation compileSmartRouting(
  ({
    SmartRoutingSettings settings,
    List<SmartSource> sources,
    String baseline,
    String testUrl,
    Map<String, String> labels,
    int? tolerance,
    int? timeout,
    List<String> extraRules,
  })
  input,
) {
  final definitions = <Map<String, dynamic>>[];
  final nodes = <SmartNode>[];
  final merged = Map<String, dynamic>.from(loadYaml(input.baseline) as Map);
  final dns = _map(merged['dns']);
  final proxyPolicies = _map(dns['proxy-server-nameserver-policy']);
  final claims = <String, ({List<String> resolvers, String source})>{};
  for (final source in input.sources) {
    final sourceDns = _map(source.config['dns']);
    final entries = _nodes(source).toList();
    final aliases = {
      for (final entry in entries) entry.node.name: entry.node.id,
    };
    for (final (:node, :definition) in entries) {
      final dialer = definition['dialer-proxy'];
      if (dialer is String &&
          dialer.isNotEmpty &&
          !const {
            'DIRECT',
            'REJECT',
            'REJECT-DROP',
            'PASS',
            'COMPATIBLE',
          }.contains(dialer)) {
        final mapped = aliases[dialer];
        if (mapped == null) {
          throw SmartRoutingException(
            SmartIssue.dialer,
            '${node.name} · $dialer',
          );
        }
        definition['dialer-proxy'] = mapped;
      }
      definition['name'] = node.id;
      definitions.add(definition);
      nodes.add(node);
      final server = definition['server'];
      if (server is! String) continue;
      final host = server.toLowerCase().replaceFirst(RegExp(r'\.$'), '');
      if (host.isEmpty || InternetAddress.tryParse(host) != null) continue;
      final sourceResolvers = _nodeResolvers(sourceDns, host);
      if (sourceResolvers.isEmpty) continue;
      final prior = claims[host];
      final baselineResolvers = _matchPolicy(proxyPolicies, host);
      if (prior != null && !_sameResolvers(prior.resolvers, sourceResolvers)) {
        throw SmartRoutingException(
          SmartIssue.dns,
          '$host · ${prior.source} / ${source.label}',
        );
      }
      if (baselineResolvers.isNotEmpty &&
          !_sameResolvers(baselineResolvers, sourceResolvers)) {
        throw SmartRoutingException(SmartIssue.dns, '$host · ${source.label}');
      }
      claims[host] = (resolvers: sourceResolvers, source: source.label);
    }
  }

  final settings = input.settings;
  validateSmartRouting(settings, nodes, input.labels);
  final blocked = settings.deprioritizedNodeIds;
  Map<String, dynamic> urlTest(String name, Iterable<String> ids) => {
    'name': name,
    'type': 'url-test',
    'proxies': [...ids],
    'url': input.testUrl,
    'interval': 300,
    if (input.timeout != null) 'timeout': input.timeout,
    if (input.tolerance != null) 'tolerance': input.tolerance,
    'lazy': true,
    'hidden': true,
    'empty-fallback': 'REJECT',
  };

  final activeNodes = _unblocked(nodes, blocked);
  final nodeIds = [for (final node in activeNodes) node.id];
  final regions = smartNodesByRegion(activeNodes);
  final activeRegions = <String>{
    ?smartRegionCodeOfExit(settings.defaultExitId),
  };
  final scopedRegions = <String, List<SmartNode>>{};
  final selections = <String, String>{
    if (smartRegionCodeOfExit(settings.defaultExitId) == null)
      smartNodePoolGroup: ?settings.defaultExitId,
  };
  final categoryGroups = <Map<String, dynamic>>[];
  final guardGroups = <Map<String, dynamic>>[];
  final fallbackGroups = <Map<String, dynamic>>[];
  final ruleTargets = <String, String>{};
  for (final category in settings.categories) {
    if (category.isDirect) {
      selections[category.group] = 'DIRECT';
      ruleTargets[category.id] = 'DIRECT';
      categoryGroups.add({
        'name': category.group,
        'type': 'select',
        'proxies': ['DIRECT'],
      });
      continue;
    }
    final categoryNodes = _unblocked(
      smartCategoryNodes(category, nodes),
      blocked,
    );
    final categoryNodeIds = [for (final node in categoryNodes) node.id];
    final rawExit = category.exitId ?? settings.defaultExitId;
    String? selectedExit;
    if (category.excludedProfileIds.isEmpty) {
      selectedExit = rawExit;
      if (smartRegionCodeOfExit(rawExit) case final region?) {
        activeRegions.add(region);
      }
    } else if (smartRegionCodeOfExit(rawExit) case final region?) {
      final scoped = smartNodesByRegion(categoryNodes)[region];
      if (scoped != null && scoped.isNotEmpty) {
        selectedExit = smartCategoryRegionExitId(region, category.id);
        scopedRegions[selectedExit] = scoped;
      } else {
        selectedExit = categoryNodeIds.firstOrNull;
      }
    } else {
      selectedExit = rawExit != null && categoryNodeIds.contains(rawExit)
          ? rawExit
          : categoryNodeIds.firstOrNull;
    }
    if (selectedExit == null) continue;
    selections[category.group] = selectedExit;
    categoryGroups.add({
      'name': category.group,
      'type': 'select',
      'proxies': [
        selectedExit,
        ...categoryNodeIds.where((id) => id != selectedExit),
      ],
    });
    if (category.lockExit || categoryNodeIds.length <= 1) {
      ruleTargets[category.id] = category.group;
    } else {
      fallbackGroups.add(urlTest(category.fallbackGroup, categoryNodeIds));
      guardGroups.add({
        'name': category.guardGroup,
        'type': 'fallback',
        'proxies': [category.group, category.fallbackGroup],
        'url': input.testUrl,
        'interval': 300,
        if (input.timeout != null) 'timeout': input.timeout,
        'lazy': true,
        'hidden': true,
        'empty-fallback': 'REJECT',
      });
      ruleTargets[category.id] = category.guardGroup;
    }
  }
  final defaultNode = selections[smartNodePoolGroup];
  final proxyGroups = [
    for (final region in activeRegions)
      urlTest(
        smartRegionExitId(region),
        regions[region]!.map((node) => node.id),
      ),
    for (final MapEntry(:key, :value) in scopedRegions.entries)
      urlTest(key, value.map((node) => node.id)),
    {
      'name': smartNodePoolGroup,
      'type': 'select',
      'proxies': [?defaultNode, ...nodeIds.where((id) => id != defaultNode)],
    },
    ...categoryGroups,
    ...fallbackGroups,
    ...guardGroups,
  ];
  final rules = <String>[...input.extraRules];
  for (final category in settings.categories) {
    final target = ruleTargets[category.id] ?? category.group;
    if (category.isFallback) {
      rules.add('MATCH,$target');
    } else {
      rules.addAll(
        category.rules.map(
          (rule) =>
              '${rule.kind.coreName},${rule.value.trim().toLowerCase()},$target',
        ),
      );
    }
  }

  if (claims.isNotEmpty || proxyPolicies.isNotEmpty) {
    dns['proxy-server-nameserver-policy'] = {
      ...proxyPolicies,
      for (final MapEntry(:key, :value) in claims.entries) key: value.resolvers,
    };
    if (_resolvers(dns['proxy-server-nameserver']).isEmpty) {
      final baseline = _resolvers(dns['nameserver']);
      dns['proxy-server-nameserver'] = baseline.isEmpty
          ? ['system://']
          : baseline;
    }
  }

  merged
    ..remove('sub-rules')
    ..remove('proxy-providers')
    ..addAll({
      'x-flclash-smart-nodes': [
        for (final node in nodes)
          {
            'id': node.id,
            'profile': node.profileId,
            'name': node.name,
            'source': node.source,
          },
      ],
      'dns': dns,
      'proxies': definitions,
      'proxy-groups': proxyGroups,
      'rules': rules,
    });

  return (
    yaml: writeYaml(merged),
    nodes: nodes,
    selections: selections,
    groups: proxyGroups.length,
    rules: rules.length,
  );
}

List<SmartNode> readSmartRoutingSnapshot(String yaml) {
  final config = loadYaml(yaml);
  final entries = config is Map ? config['x-flclash-smart-nodes'] : null;
  if (entries is! List) return const [];
  return [
    for (final entry in entries.whereType<Map>())
      if (entry case {
        'id': final String id,
        'profile': final int profileId,
        'name': final String name,
        'source': final String source,
      })
        (id: id, profileId: profileId, name: name, source: source),
  ];
}

Map<String, dynamic> _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : {};

List<String> _resolvers(Object? value) => switch (value) {
  final String text when text.trim().isNotEmpty => [text.trim()],
  final List values => [
    for (final text in values.whereType<String>())
      if (text.trim().isNotEmpty) text.trim(),
  ],
  _ => [],
};

bool _sameResolvers(List<String> a, List<String> b) =>
    a.length == b.length &&
    !Iterable<int>.generate(a.length).any((i) => a[i] != b[i]);

List<String> _nodeResolvers(Map<String, dynamic> dns, String host) {
  if (dns['enable'] != true) return const [];
  final dedicated = _resolvers(dns['proxy-server-nameserver']);
  if (dedicated.isNotEmpty) {
    final policy = _matchPolicy(
      _map(dns['proxy-server-nameserver-policy']),
      host,
    );
    return policy.isEmpty ? dedicated : policy;
  }
  return _matchPolicy(_map(dns['nameserver-policy']), host);
}

List<String> _matchPolicy(Map<String, dynamic> policy, String host) {
  final labels = host.split('.').reversed.toList();
  final matches = <({List<int> rank, List<String> resolvers})>[];
  for (final MapEntry(key: keys, :value) in policy.entries) {
    for (final pattern
        in keys.toLowerCase().split(',').map((key) => key.trim())) {
      final parts = pattern.split('.').reversed.toList();
      final suffix = parts.last == '' || parts.last == '+';
      final includesRoot = parts.last == '+';
      if (suffix) parts.removeLast();
      if (parts.length > labels.length ||
          (parts.length != labels.length && !suffix) ||
          (parts.length == labels.length && suffix && !includesRoot)) {
        continue;
      }
      if (Iterable<int>.generate(
        parts.length,
      ).any((i) => parts[i] != '*' && parts[i] != labels[i])) {
        continue;
      }
      matches.add((
        rank: [for (final part in parts) part == '*' ? 1 : 2, if (!suffix) 3],
        resolvers: _resolvers(value),
      ));
    }
  }
  matches.sort((a, b) {
    final minLength = a.rank.length < b.rank.length
        ? a.rank.length
        : b.rank.length;
    for (var i = 0; i < minLength; i++) {
      final order = b.rank[i].compareTo(a.rank[i]);
      if (order != 0) return order;
    }
    return b.rank.length.compareTo(a.rank.length);
  });
  return matches.firstOrNull?.resolvers ?? const [];
}
