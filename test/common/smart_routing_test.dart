import 'dart:convert';

import 'package:fl_clash/common/smart_routing.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

SmartSource source(
  int id,
  String label, {
  String? dns,
  String name = 'Twin',
  String host = 'node.kunlun05dns.com',
}) => (
  id: id,
  label: label,
  config: {
    'proxies': [
      {'name': name, 'type': 'socks5', 'server': host, 'port': 1080},
    ],
    'proxy-providers': {
      'external': {
        'type': 'inline',
        'payload': [
          {'name': 'External'},
        ],
      },
    },
    if (dns != null)
      'dns': {
        'enable': true,
        'proxy-server-nameserver': ['1.1.1.1'],
        'proxy-server-nameserver-policy': {'+.kunlun05dns.com': dns},
      },
  },
);

void main() {
  const baseline = '''
mode: rule
mixed-port: 9091
tun:
  enable: false
dns:
  enable: true
  nameserver: [9.9.9.9]
  nameserver-policy:
    '+.example.test': [9.9.9.9]
rules:
  - MATCH,DIRECT
''';

  test('reuses current settings and replaces only routing definitions', () {
    final sources = [
      source(1, 'First', dns: '8.8.8.8'),
      source(2, 'Second', host: 'second.example.test'),
    ];
    final nodes = smartNodes(sources);
    expect(nodes.map((node) => node.name), ['Twin', 'Twin']);
    expect(nodes.map((node) => node.id).toSet(), hasLength(2));
    expect(smartNodes([source(2, 'Renamed')]).single.id, nodes.last.id);

    final settings = SmartRoutingSettings(
      enabled: true,
      profileIds: {1, 2},
      defaultExitId: nodes.first.id,
      categories: [
        for (final category in defaultSmartCategories)
          if (category.id == 'ai')
            category.copyWith(exitId: nodes.last.id)
          else
            category,
      ],
    );
    final compiled = compileSmartRouting((
      settings: settings,
      sources: sources,
      baseline: baseline,
      testUrl: 'https://probe.example.test/204',
      labels: const {},
      tolerance: 80,
      timeout: 3000,
      extraRules: const ['DOMAIN,custom.example.test,DIRECT'],
    ));
    final config = loadYaml(compiled.yaml) as Map;
    final rules = config['rules'] as List;
    expect(config['mixed-port'], 9091);
    expect(config['tun'], {'enable': false});
    expect(config['proxies'], hasLength(2));
    expect(config['proxy-providers'], isNull);
    expect(rules.first, 'DOMAIN,custom.example.test,DIRECT');
    expect(rules, contains('DOMAIN,github.com,SmartGuard-developer-network'));
    expect(rules, contains('DOMAIN,ghcr.io,SmartGuard-development'));
    expect(rules, contains('DOMAIN-SUFFIX,chatgpt.com,SmartGuard-ai'));
    expect(rules, contains('DOMAIN-SUFFIX,meta.ai,SmartGuard-ai'));
    expect(rules, contains('DOMAIN-SUFFIX,muse.ai,SmartGuard-ai'));
    expect(rules, contains('DOMAIN-SUFFIX,taobao.com,DIRECT'));
    expect(
      rules.indexOf('DOMAIN,github.com,SmartGuard-developer-network'),
      lessThan(rules.indexOf('DOMAIN,ghcr.io,SmartGuard-development')),
    );
    expect(rules.last, 'MATCH,SmartGuard-other');
    expect(compiled.selections['SmartRoute-ai'], nodes.last.id);
    expect(compiled.selections['SmartRoute-streaming'], nodes.first.id);
    expect(compiled.selections['SmartRoute-direct'], 'DIRECT');
    expect(config['dns']['nameserver-policy'], {
      '+.example.test': ['9.9.9.9'],
    });
    expect(config['dns']['proxy-server-nameserver'], ['9.9.9.9']);
    expect(config['dns']['proxy-server-nameserver-policy'], {
      'node.kunlun05dns.com': ['8.8.8.8'],
    });
    expect(readSmartRoutingSnapshot(compiled.yaml), nodes);

    final persisted = Config(
      themeProps: defaultThemeProps,
      smartRouting: settings,
    );
    final decoded = Config.fromJson(
      jsonDecode(jsonEncode(persisted)) as Map<String, dynamic>,
    );
    expect(decoded.smartRouting, settings);
    expect(Config.realFromJson(null).smartRouting.enabled, isFalse);
  });

  test('region exits resolve to URL-test groups with current members', () {
    final sources = [
      source(1, 'A', name: 'JP-01'),
      source(2, 'B', name: '日本02'),
      source(3, 'C', name: 'US-01'),
    ];
    final nodes = smartNodes(sources);
    final japan = smartRegionExitId('JP');
    final us = smartRegionExitId('US');
    final settings = SmartRoutingSettings(
      enabled: true,
      defaultExitId: japan,
      categories: [
        for (final category in defaultSmartCategories)
          category.id == 'ai' ? category.copyWith(exitId: us) : category,
      ],
    );
    const testUrl = 'https://probe.example.test/204';
    final compiled = compileSmartRouting((
      settings: settings,
      sources: sources,
      baseline: baseline,
      testUrl: testUrl,
      labels: const {},
      tolerance: 120,
      timeout: 4000,
      extraRules: const [],
    ));
    final groups = (loadYaml(compiled.yaml)['proxy-groups'] as List)
        .whereType<Map>();
    final byName = {for (final group in groups) group['name']: group};
    expect(byName[japan]?['type'], 'url-test');
    expect(byName[japan]?['proxies'], [nodes[0].id, nodes[1].id]);
    expect(byName[japan]?['url'], testUrl);
    expect(byName[japan]?['tolerance'], 120);
    expect(byName[japan]?['timeout'], 4000);
    expect(byName[us]?['proxies'], [nodes[2].id]);
    expect(byName[smartNodePoolGroup]?['proxies'], [
      for (final node in nodes) node.id,
    ]);
    expect(compiled.selections['SmartRoute-streaming'], japan);
    expect(compiled.selections['SmartRoute-ai'], us);
    expect(
      () => validateSmartRouting(settings, nodes.take(2).toList(), {}),
      throwsA(
        isA<SmartRoutingException>().having(
          (error) => error.issue,
          'issue',
          SmartIssue.exit,
        ),
      ),
    );
  });

  test('reports the shared hostname and both conflicting subscriptions', () {
    final sources = [
      source(1, 'First', dns: '8.8.8.8'),
      source(2, 'Second', dns: '9.9.9.9'),
    ];
    expect(
      () => compileSmartRouting((
        settings: SmartRoutingSettings(
          enabled: true,
          defaultExitId: smartNodes(sources).first.id,
        ),
        sources: sources,
        baseline: baseline,
        testUrl: 'https://probe.example.test/204',
        labels: const {},
        tolerance: null,
        timeout: null,
        extraRules: const [],
      )),
      throwsA(
        isA<SmartRoutingException>()
            .having((error) => error.issue, 'issue', SmartIssue.dns)
            .having(
              (error) => error.detail,
              'detail',
              contains('node.kunlun05dns.com · First / Second'),
            ),
      ),
    );
  });

  test('rejects stale exits, duplicate names and invalid match values', () {
    final nodes = smartNodes([source(1, 'First')]);
    final settings = SmartRoutingSettings(
      enabled: true,
      defaultExitId: nodes.first.id,
    );
    expect(
      () => validateSmartRouting(
        settings.copyWith(defaultExitId: 'stale'),
        nodes,
        {},
      ),
      throwsA(
        isA<SmartRoutingException>().having(
          (error) => error.issue,
          'issue',
          SmartIssue.exit,
        ),
      ),
    );
    expect(
      () => validateSmartRouting(settings, nodes, {
        'ai': 'same',
        'development': 'same',
      }),
      throwsA(
        isA<SmartRoutingException>().having(
          (error) => error.issue,
          'issue',
          SmartIssue.category,
        ),
      ),
    );
    expect(
      isSmartRuleValid(const SmartRule(SmartRuleKind.ipv4, '1.2.3.4/33')),
      isFalse,
    );
    expect(
      isSmartRuleValid(
        const SmartRule(SmartRuleKind.domain, 'https://example.com'),
      ),
      isFalse,
    );
    expect(
      isSmartRuleValid(const SmartRule(SmartRuleKind.ipv6, 'fd00::/8')),
      isTrue,
    );
  });

  test(
    'category excludedProfileIds filters its proxy group and region exit',
    () {
      final sources = [
        source(1, 'Sub A', name: 'JP-A'),
        source(2, 'Sub B', name: 'JP-B'),
      ];
      final nodes = smartNodes(sources);
      final japan = smartRegionExitId('JP');
      final settings = SmartRoutingSettings(
        enabled: true,
        profileIds: {1, 2},
        defaultExitId: japan,
        categories: [
          for (final category in defaultSmartCategories)
            if (category.id == 'ai')
              category.copyWith(excludedProfileIds: {1})
            else
              category,
        ],
      );
      final compiled = compileSmartRouting((
        settings: settings,
        sources: sources,
        baseline: baseline,
        testUrl: 'https://probe.example.test/204',
        labels: const {},
        tolerance: null,
        timeout: null,
        extraRules: const [],
      ));
      final groups = (loadYaml(compiled.yaml)['proxy-groups'] as List)
          .whereType<Map>();
      final byName = {for (final group in groups) group['name']: group};
      final scopedJp = smartCategoryRegionExitId('JP', 'ai');
      expect(compiled.selections['SmartRoute-ai'], scopedJp);
      expect(byName[scopedJp]?['proxies'], [nodes[1].id]);
      expect(byName['SmartRoute-ai']?['proxies'], [scopedJp, nodes[1].id]);
      expect(byName['SmartRoute-streaming']?['proxies'], [
        japan,
        nodes[0].id,
        nodes[1].id,
      ]);
      expect(
        () => validateSmartRouting(
          settings.copyWith(
            categories: [
              for (final category in settings.categories)
                if (category.id == 'ai')
                  category.copyWith(exitId: nodes[0].id)
                else
                  category,
            ],
          ),
          nodes,
          {},
        ),
        throwsA(
          isA<SmartRoutingException>().having(
            (error) => error.issue,
            'issue',
            SmartIssue.exit,
          ),
        ),
      );
    },
  );

  test(
    'lockExit routes directly without fallback while unlocked falls back by latency',
    () {
      final sources = [
        source(1, 'Sub A', name: 'JP-01'),
        source(2, 'Sub B', name: 'US-01'),
      ];
      final nodes = smartNodes(sources);
      final settings = SmartRoutingSettings(
        enabled: true,
        profileIds: {1, 2},
        defaultExitId: nodes[0].id,
        categories: [
          for (final category in defaultSmartCategories)
            if (category.id == 'ai')
              category.copyWith(exitId: nodes[0].id, lockExit: true)
            else if (category.id == 'streaming')
              category.copyWith(exitId: nodes[0].id, lockExit: false)
            else
              category,
        ],
      );
      final compiled = compileSmartRouting((
        settings: settings,
        sources: sources,
        baseline: baseline,
        testUrl: 'https://probe.example.test/204',
        labels: const {},
        tolerance: 75,
        timeout: 3500,
        extraRules: const [],
      ));
      final config = loadYaml(compiled.yaml) as Map;
      final rules = config['rules'] as List;
      final groups = (config['proxy-groups'] as List).whereType<Map>();
      final byName = {for (final group in groups) group['name']: group};
      expect(rules, contains('DOMAIN-SUFFIX,chatgpt.com,SmartRoute-ai'));
      expect(byName['SmartGuard-ai'], isNull);
      expect(byName['SmartFallback-ai'], isNull);

      expect(rules, contains('DOMAIN-SUFFIX,youtube.com,SmartGuard-streaming'));
      expect(byName['SmartGuard-streaming']?['type'], 'fallback');
      expect(byName['SmartGuard-streaming']?['proxies'], [
        'SmartRoute-streaming',
        'SmartFallback-streaming',
      ]);
      expect(byName['SmartGuard-streaming']?['timeout'], 3500);
      expect(byName['SmartFallback-streaming']?['type'], 'url-test');
      expect(byName['SmartFallback-streaming']?['tolerance'], 75);
      expect(byName['SmartFallback-streaming']?['proxies'], [
        nodes[0].id,
        nodes[1].id,
      ]);
    },
  );

  test('a blocked node is excluded from all compiled routing groups', () {
    final sources = [
      source(1, 'Sub A', name: 'JP-01'),
      source(2, 'Sub B', name: 'JP-02'),
    ];
    final nodes = smartNodes(sources);
    final japan = smartRegionExitId('JP');
    final settings = SmartRoutingSettings(
      enabled: true,
      profileIds: {1, 2},
      defaultExitId: japan,
      deprioritizedNodeIds: {nodes[0].id},
    );
    final compiled = compileSmartRouting((
      settings: settings,
      sources: sources,
      baseline: baseline,
      testUrl: 'https://probe.example.test/204',
      labels: const {},
      tolerance: 50,
      timeout: null,
      extraRules: const [],
    ));
    final groups = (loadYaml(compiled.yaml)['proxy-groups'] as List)
        .whereType<Map>();
    final byName = {for (final group in groups) group['name']: group};
    expect(byName[japan]?['type'], 'url-test');
    expect(byName[japan]?['proxies'], [nodes[1].id]);
    expect(byName['SmartRoute-other']?['proxies'], [japan, nodes[1].id]);
    expect(byName['SmartGuard-other'], isNull);
    expect(byName[smartNodePoolGroup]?['proxies'], [nodes[1].id]);
  });

  test('blocking a node selected as defaultExitId is rejected', () {
    final sources = [
      source(1, 'Sub A', name: 'JP-01'),
      source(2, 'Sub B', name: 'JP-02'),
    ];
    final nodes = smartNodes(sources);
    expect(
      () => validateSmartRouting(
        SmartRoutingSettings(
          enabled: true,
          profileIds: {1, 2},
          defaultExitId: nodes[0].id,
          deprioritizedNodeIds: {nodes[0].id},
        ),
        nodes,
        const {},
      ),
      throwsA(
        isA<SmartRoutingException>().having(
          (error) => error.issue,
          'issue',
          SmartIssue.exit,
        ),
      ),
    );
  });

  test('blocking every node of a chosen region is rejected', () {
    final sources = [
      source(1, 'Sub A', name: 'JP-01'),
      source(2, 'Sub B', name: 'US-01'),
    ];
    final nodes = smartNodes(sources);
    expect(
      () => validateSmartRouting(
        SmartRoutingSettings(
          enabled: true,
          profileIds: {1, 2},
          defaultExitId: smartRegionExitId('JP'),
          deprioritizedNodeIds: {nodes[0].id},
        ),
        nodes,
        const {},
      ),
      throwsA(
        isA<SmartRoutingException>().having(
          (error) => error.issue,
          'issue',
          SmartIssue.exit,
        ),
      ),
    );
  });
}
