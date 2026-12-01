import 'package:freezed_annotation/freezed_annotation.dart';

part 'generated/smart_routing.freezed.dart';
part 'generated/smart_routing.g.dart';

enum SmartRuleKind {
  domain('DOMAIN'),
  suffix('DOMAIN-SUFFIX'),
  keyword('DOMAIN-KEYWORD'),
  ipv4('IP-CIDR'),
  ipv6('IP-CIDR6');

  final String coreName;
  const SmartRuleKind(this.coreName);
}

@freezed
abstract class SmartRule with _$SmartRule {
  const factory SmartRule(SmartRuleKind kind, String value) = _SmartRule;

  factory SmartRule.fromJson(Map<String, dynamic> json) =>
      _$SmartRuleFromJson(json);
}

@freezed
abstract class SmartCategory with _$SmartCategory {
  const SmartCategory._();

  const factory SmartCategory({
    required String id,
    String? name,
    String? exitId,
    @Default([]) List<SmartRule> rules,
    @Default({}) Set<int> excludedProfileIds,
    @Default(false) bool lockExit,
  }) = _SmartCategory;

  factory SmartCategory.fromJson(Map<String, dynamic> json) =>
      _$SmartCategoryFromJson(json);

  bool get isDirect => id == 'direct';
  bool get isFallback => id == 'other';
  String get group => 'SmartRoute-$id';
  String get guardGroup => 'SmartGuard-$id';
  String get fallbackGroup => 'SmartFallback-$id';
}

@freezed
abstract class SmartRoutingSettings with _$SmartRoutingSettings {
  const factory SmartRoutingSettings({
    @Default(false) bool enabled,
    @Default({}) Set<int> profileIds,
    String? defaultExitId,
    @Default(defaultSmartCategories) List<SmartCategory> categories,
    @Default({}) Set<String> deprioritizedNodeIds,
  }) = _SmartRoutingSettings;

  factory SmartRoutingSettings.fromJson(Map<String, dynamic> json) =>
      _$SmartRoutingSettingsFromJson(json);
}

const smartNodePoolGroup = 'SmartRoute-Pool';

const _smartRegionPrefix = 'SmartRegion-';
const _smartGuardPrefix = 'SmartGuard-';
const _smartFallbackPrefix = 'SmartFallback-';
final _smartRegionCode = RegExp(r'^[A-Z]{2}$');

bool isSmartInternalGroup(String name) =>
    smartRegionCodeOfExit(name) != null ||
    name.startsWith(_smartGuardPrefix) ||
    name.startsWith(_smartFallbackPrefix);

String smartRegionExitId(String region) => '$_smartRegionPrefix$region';

String smartCategoryRegionExitId(String region, String categoryId) =>
    '$_smartRegionPrefix$region-$categoryId';

String? smartRegionCodeOfExit(String? id) {
  if (id == null || !id.startsWith(_smartRegionPrefix)) return null;
  final rest = id.substring(_smartRegionPrefix.length);
  final region = rest.length == 2
      ? rest
      : rest.length > 3 && rest[2] == '-'
      ? rest.substring(0, 2)
      : '';
  return _smartRegionCode.hasMatch(region) ? region : null;
}

extension SmartRoutingSelections on SmartRoutingSettings {
  Map<String, String> get selections => {
    if (smartRegionCodeOfExit(defaultExitId) == null)
      smartNodePoolGroup: ?defaultExitId,
    for (final category in categories)
      category.group: ?(category.isDirect
          ? 'DIRECT'
          : category.exitId ?? defaultExitId),
  };
}

const defaultSmartCategories = [
  SmartCategory(
    id: 'developer-network',
    rules: [
      SmartRule(SmartRuleKind.domain, 'github.com'),
      SmartRule(SmartRuleKind.domain, 'api.github.com'),
      SmartRule(SmartRuleKind.domain, 'codeload.github.com'),
      SmartRule(SmartRuleKind.domain, 'raw.githubusercontent.com'),
      SmartRule(SmartRuleKind.domain, 'objects.githubusercontent.com'),
      SmartRule(SmartRuleKind.domain, 'github.githubassets.com'),
      SmartRule(SmartRuleKind.suffix, 'gitlab.com'),
      SmartRule(SmartRuleKind.suffix, 'bitbucket.org'),
      SmartRule(SmartRuleKind.suffix, 'stackoverflow.com'),
    ],
  ),
  SmartCategory(
    id: 'ai',
    rules: [
      SmartRule(SmartRuleKind.suffix, 'chatgpt.com'),
      SmartRule(SmartRuleKind.suffix, 'openai.com'),
      SmartRule(SmartRuleKind.suffix, 'oaistatic.com'),
      SmartRule(SmartRuleKind.suffix, 'oaiusercontent.com'),
      SmartRule(SmartRuleKind.domain, 'gemini.google.com'),
      SmartRule(SmartRuleKind.domain, 'aistudio.google.com'),
      SmartRule(SmartRuleKind.domain, 'generativelanguage.googleapis.com'),
      SmartRule(SmartRuleKind.suffix, 'antigravity.google'),
      SmartRule(SmartRuleKind.domain, 'antigravity.google.com'),
      SmartRule(SmartRuleKind.suffix, 'claude.ai'),
      SmartRule(SmartRuleKind.suffix, 'anthropic.com'),
      SmartRule(SmartRuleKind.suffix, 'perplexity.ai'),
      SmartRule(SmartRuleKind.domain, 'copilot.microsoft.com'),
      SmartRule(SmartRuleKind.suffix, 'midjourney.com'),
      SmartRule(SmartRuleKind.suffix, 'huggingface.co'),
      SmartRule(SmartRuleKind.suffix, 'hf.co'),
      SmartRule(SmartRuleKind.suffix, 'meta.ai'),
      SmartRule(SmartRuleKind.suffix, 'llama.com'),
      SmartRule(SmartRuleKind.domain, 'ai.meta.com'),
      SmartRule(SmartRuleKind.domain, 'imagine.meta.com'),
      SmartRule(SmartRuleKind.suffix, 'muse.ai'),
      SmartRule(SmartRuleKind.suffix, 'museai.cc'),
    ],
  ),
  SmartCategory(
    id: 'streaming',
    rules: [
      SmartRule(SmartRuleKind.suffix, 'youtube.com'),
      SmartRule(SmartRuleKind.suffix, 'youtu.be'),
      SmartRule(SmartRuleKind.suffix, 'googlevideo.com'),
      SmartRule(SmartRuleKind.suffix, 'ytimg.com'),
      SmartRule(SmartRuleKind.suffix, 'netflix.com'),
      SmartRule(SmartRuleKind.suffix, 'nflxvideo.net'),
      SmartRule(SmartRuleKind.suffix, 'disneyplus.com'),
      SmartRule(SmartRuleKind.suffix, 'bamgrid.com'),
      SmartRule(SmartRuleKind.suffix, 'primevideo.com'),
      SmartRule(SmartRuleKind.suffix, 'spotify.com'),
      SmartRule(SmartRuleKind.suffix, 'scdn.co'),
      SmartRule(SmartRuleKind.domain, 'music.apple.com'),
      SmartRule(SmartRuleKind.suffix, 'twitch.tv'),
      SmartRule(SmartRuleKind.suffix, 'ttvnw.net'),
    ],
  ),
  SmartCategory(
    id: 'development',
    rules: [
      SmartRule(SmartRuleKind.suffix, 'npmjs.org'),
      SmartRule(SmartRuleKind.suffix, 'npmjs.com'),
      SmartRule(SmartRuleKind.suffix, 'pypi.org'),
      SmartRule(SmartRuleKind.suffix, 'pythonhosted.org'),
      SmartRule(SmartRuleKind.domain, 'repo.maven.apache.org'),
      SmartRule(SmartRuleKind.domain, 'repo1.maven.org'),
      SmartRule(SmartRuleKind.suffix, 'nuget.org'),
      SmartRule(SmartRuleKind.suffix, 'crates.io'),
      SmartRule(SmartRuleKind.suffix, 'pub.dev'),
      SmartRule(SmartRuleKind.suffix, 'docker.io'),
      SmartRule(SmartRuleKind.domain, 'production.cloudflare.docker.com'),
      SmartRule(SmartRuleKind.domain, 'ghcr.io'),
      SmartRule(SmartRuleKind.domain, 'pkg-containers.githubusercontent.com'),
      SmartRule(
        SmartRuleKind.domain,
        'github-registry-files.githubusercontent.com',
      ),
      SmartRule(SmartRuleKind.suffix, 'gradle.org'),
      SmartRule(SmartRuleKind.domain, 'proxy.golang.org'),
      SmartRule(SmartRuleKind.domain, 'sum.golang.org'),
    ],
  ),
  SmartCategory(
    id: 'direct',
    rules: [
      SmartRule(SmartRuleKind.suffix, 'baidu.com'),
      SmartRule(SmartRuleKind.suffix, 'taobao.com'),
      SmartRule(SmartRuleKind.suffix, 'tmall.com'),
      SmartRule(SmartRuleKind.suffix, 'jd.com'),
      SmartRule(SmartRuleKind.suffix, 'weixin.qq.com'),
      SmartRule(SmartRuleKind.suffix, 'wechat.com'),
      SmartRule(SmartRuleKind.suffix, 'alipay.com'),
      SmartRule(SmartRuleKind.suffix, 'localhost'),
      SmartRule(SmartRuleKind.suffix, 'local'),
      SmartRule(SmartRuleKind.suffix, 'lan'),
      SmartRule(SmartRuleKind.ipv4, '10.0.0.0/8'),
      SmartRule(SmartRuleKind.ipv4, '172.16.0.0/12'),
      SmartRule(SmartRuleKind.ipv4, '192.168.0.0/16'),
      SmartRule(SmartRuleKind.ipv4, '127.0.0.0/8'),
      SmartRule(SmartRuleKind.ipv6, 'fc00::/7'),
      SmartRule(SmartRuleKind.ipv6, 'fe80::/10'),
      SmartRule(SmartRuleKind.ipv6, '::1/128'),
    ],
  ),
  SmartCategory(id: 'other'),
];
