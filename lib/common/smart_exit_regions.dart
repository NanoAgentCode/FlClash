part of 'smart_routing.dart';

const _regionAliases = {
  'JP': ['Japan', 'Tokyo', 'Osaka', '日本', '东京', '東京', '大阪'],
  'US': [
    'United States',
    'USA',
    'America',
    'Los Angeles',
    '美国',
    '美國',
    '美西',
    '美东',
    '美東',
    '洛杉矶',
    '洛杉磯',
    '纽约',
    '紐約',
  ],
  'SG': ['Singapore', '新加坡', '狮城', '獅城'],
  'HK': ['Hong Kong', '香港'],
  'TW': ['Taiwan', '台湾', '臺灣', '台灣', '台北', '臺北'],
  'CN': ['China', '中国', '中國', '大陆', '大陸', '回国', '回國'],
  'KR': ['Korea', 'Seoul', '韩国', '韓國', '首尔', '首爾'],
  'GB': ['United Kingdom', 'Britain', 'London', '英国', '英國', '伦敦', '倫敦'],
  'DE': ['Germany', 'Frankfurt', '德国', '德國', '法兰克福', '法蘭克福'],
  'FR': ['France', 'Paris', '法国', '法國', '巴黎'],
  'CA': ['Canada', '加拿大'],
  'AU': ['Australia', 'Sydney', '澳大利亚', '澳大利亞', '澳洲', '悉尼', '雪梨'],
  'NL': ['Netherlands', 'Amsterdam', '荷兰', '荷蘭'],
  'IN': ['India', 'Mumbai', '印度', '孟买', '孟買'],
  'MY': ['Malaysia', '马来西亚', '馬來西亞', '吉隆坡'],
  'TH': ['Thailand', 'Bangkok', '泰国', '泰國', '曼谷'],
  'VN': ['Vietnam', '越南'],
  'ID': ['Indonesia', 'Jakarta', '印度尼西亚', '印度尼西亞', '印尼', '雅加达', '雅加達'],
  'PH': ['Philippines', '菲律宾', '菲律賓'],
  'RU': ['Russia', 'Moscow', '俄罗斯', '俄羅斯', '莫斯科'],
  'CH': ['Switzerland', '瑞士'],
  'TR': ['Turkey', 'Türkiye', '土耳其'],
  'AE': ['United Arab Emirates', 'Dubai', '阿联酋', '阿聯酋', '迪拜', '杜拜'],
  'BR': ['Brazil', '巴西'],
  'MO': ['Macao', 'Macau', '澳门', '澳門'],
};

final _flag = RegExp(r'[\u{1f1e6}-\u{1f1ff}]{2}', unicode: true);
final _regionNames = {
  for (final MapEntry(:key, :value) in _regionAliases.entries)
    key: RegExp(
      '(?<![A-Za-z])(?:${value.map(RegExp.escape).join('|')})(?![A-Za-z])',
      caseSensitive: false,
    ),
};
final _regionCode = RegExp(
  '(?<![A-Za-z0-9])(?:${_regionAliases.keys.join('|')}|UK)(?![A-Za-z])',
);

String? _exitRegion(String name) {
  final flag = _flag.firstMatch(name)?.group(0);
  if (flag != null) {
    return String.fromCharCodes(
      flag.runes.map((rune) => rune - 0x1F1E6 + 0x41),
    );
  }
  final code = _regionCode.firstMatch(name);
  final value = code?.group(0);
  var region = value == 'UK' ? 'GB' : value;
  var start = code?.start ?? name.length;
  for (final MapEntry(:key, :value) in _regionNames.entries) {
    final match = value.firstMatch(name);
    if (match != null && match.start < start) {
      start = match.start;
      region = key;
    }
  }
  return region;
}

Map<String?, List<SmartNode>> smartNodesByRegion(Iterable<SmartNode> nodes) {
  final groups = <String?, List<SmartNode>>{};
  for (final node in nodes) {
    (groups[_exitRegion(node.name)] ??= []).add(node);
  }
  return groups;
}
