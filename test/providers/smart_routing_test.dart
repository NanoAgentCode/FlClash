import 'dart:io';

import 'package:fl_clash/core/controller.dart';
import 'package:fl_clash/core/interface.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:riverpod/riverpod.dart';

import '../helpers/app_paths.dart';
import '../helpers/test_profiles.dart';

class _Core extends Mock implements CoreHandlerInterface {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'URL participation uses the settings provider without applying while off',
    () async {
      final root = await Directory.systemTemp.createTemp('smart-routing-test');
      await useAppPaths(root);
      addTearDown(() => root.delete(recursive: true));
      final core = _Core();
      when(() => core.readConfig(any())).thenAnswer(
        (_) async => {
          'proxies': [
            {
              'name': 'Node',
              'type': 'socks5',
              'server': 'localhost',
              'port': 1080,
            },
          ],
        },
      );
      final container = ProviderContainer(
        overrides: [
          coreHandlerProvider.overrideWithValue(CoreController.scoped(core)),
          profilesProvider.overrideWith(
            () => TestProfiles(const [
              Profile(
                id: 1,
                type: ProfileType.url,
                label: 'URL',
                autoUpdateDuration: Duration(),
              ),
              Profile(
                id: 2,
                type: ProfileType.file,
                label: 'Local',
                autoUpdateDuration: Duration(),
              ),
            ]),
          ),
        ],
      );
      addTearDown(container.dispose);
      final pool = await container.read(smartRoutingPoolProvider.future);
      expect(pool.nodes.map((node) => node.profileId), [1]);
      final action = container.read(setupActionProvider.notifier);
      await action.saveSmartRouting(
        (settings) => settings.copyWith(profileIds: {1}),
      );
      expect(container.read(smartRoutingProvider).profileIds, {1});
      expect(container.read(configProvider).smartRouting.profileIds, {1});
      expect(container.read(smartRoutingStatusProvider).applied, isNull);
      await action.saveSmartRouting(
        (settings) => settings.copyWith(profileIds: {}),
      );
      expect(container.read(smartRoutingProvider).profileIds, isEmpty);
    },
  );
}
