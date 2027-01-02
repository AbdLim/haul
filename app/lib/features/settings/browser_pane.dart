import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/cubits/browser_status_cubit.dart';
import '../../app/dependencies.dart';
import '../../app/theme/haul_theme.dart';
import '../../data/categories_repository.dart';
import '../../data/setting_keys.dart';
import '../../data/site_rules_repository.dart';
import '../../services/bridge/bridge_controller.dart';
import 'chip_list_editor.dart';
import 'copy_token_button.dart';
import 'setting_builder.dart';
import 'settings_widgets.dart';
import 'synced_text_field.dart';

const _kib = 1024;
const _mib = 1024 * _kib;

class BrowserPane extends StatelessWidget {
  const BrowserPane({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = context.read<AppDependencies>();
    final settings = deps.settings;
    final bridge = deps.bridge;
    final theme = HaulTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSection(
          title: 'Connection to the browser',
          children: [
            SettingsToggleRow(
              settingKey: Keys.browserIntegrationEnabled,
              label: 'Take over downloads from browsers',
              help: 'Needs the Haul extension in your browser.',
            ),
            SettingsToggleRow(
              settingKey: Keys.autoStartBrowserDownloads,
              label: 'Start browser downloads at once',
              help: 'When off, Haul shows the Add download dialog first.',
            ),
            SettingsRow(
              label: 'Status',
              control: BlocBuilder<BrowserStatusCubit, BrowserStatus>(
                builder: (context, s) => Text(
                  s == BrowserStatus.connected ? 'Connected' : 'Not paired',
                  style: theme.text.secondary,
                ),
              ),
            ),
            SettingsRow(
              label: 'Port',
              help:
                  'The extension talks to Haul on this port. It is not open '
                  'to other computers.',
              control: SettingBuilder<int>(
                settingKey: Keys.bridgePort,
                builder: (context, port) => SizedBox(
                  width: 100,
                  child: SyncedTextField(
                    label: 'Bridge port',
                    digitsOnly: true,
                    value: '$port',
                    // Only a port that is allowed is saved, so typing never
                    // restarts the bridge on a port that cannot work.
                    onChanged: (v) {
                      final n = int.tryParse(v);
                      if (n != null && n >= 1024 && n <= 65535) {
                        settings.set(Keys.bridgePort, n);
                      }
                    },
                  ),
                ),
              ),
            ),
            if (bridge != null)
              BlocBuilder<BridgeController, BridgeState>(
                bloc: bridge,
                builder: (context, s) => s.error == null
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(top: HaulSpace.half),
                        child: Text(
                          s.error!,
                          style: theme.text.caption.copyWith(
                            color: theme.colors.danger,
                          ),
                        ),
                      ),
              ),
            SettingsRow(
              label: 'Pairing token',
              help: 'Paste it into the extension once to pair it.',
              control: const CopyTokenButton(),
            ),
          ],
        ),
        SettingsSection(
          title: 'Files Haul takes over',
          children: [
            SettingBuilder<List<String>>(
              settingKey: Keys.interceptExtensions,
              builder: (context, list) => Padding(
                padding: const EdgeInsets.all(HaulSpace.m),
                child: ChipListEditor(
                  values: list,
                  hint: 'Add an extension, such as iso',
                  semanticLabel: 'Add an extension',
                  onAdd: (text) {
                    final ext = CategoriesRepository.cleanExtension(text);
                    if (ext.isEmpty || list.contains(ext)) return;
                    settings.set(Keys.interceptExtensions, [...list, ext]);
                  },
                  onRemove: (ext) => settings.set(Keys.interceptExtensions, [
                    for (final e in list)
                      if (e != ext) e,
                  ]),
                ),
              ),
            ),
            SettingsRow(
              label: 'Smallest file to take over',
              help: 'Smaller downloads stay with the browser.',
              control: SettingNumberDropdown(
                settingKey: Keys.interceptMinBytes,
                choices: const [
                  0,
                  100 * _kib,
                  _mib,
                  5 * _mib,
                  10 * _mib,
                  50 * _mib,
                ],
                format: _size,
              ),
            ),
          ],
        ),
        SettingsSection(
          title: 'Sites Haul never takes downloads from',
          children: [
            StreamBuilder<List<SiteRule>>(
              stream: deps.siteRules.watchAll(),
              builder: (context, snap) {
                final rules = snap.data ?? const <SiteRule>[];
                final hosts = [
                  for (final r in rules)
                    if (r.neverIntercept) r.host,
                ];
                return Padding(
                  padding: const EdgeInsets.all(HaulSpace.m),
                  child: ChipListEditor(
                    values: hosts,
                    hint: 'Add a site, such as example.com',
                    semanticLabel: 'Add a site',
                    emptyText: 'No sites',
                    onAdd: (text) => _setExcluded(deps, text, true),
                    onRemove: (host) => _setExcluded(deps, host, false),
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  static String _size(int bytes) {
    if (bytes == 0) return 'Any size';
    if (bytes < _mib) return '${(bytes / _kib).round()} KB';
    final mib = bytes / _mib;
    return '${mib.toStringAsFixed(mib == mib.roundToDouble() ? 0 : 1)} MB';
  }

  /// Turns "never take over" on or off for a host, keeping any connection cap
  /// it already has.
  static Future<void> _setExcluded(
    AppDependencies deps,
    String text,
    bool excluded,
  ) async {
    final host = SiteRulesRepository.hostFrom(text);
    if (host.isEmpty) return;
    // Read now, not from what is on screen, which may be a moment behind.
    final existing = (await deps.siteRules.all())
        .where((r) => r.host == host)
        .firstOrNull;
    await deps.siteRules.save(
      SiteRule(
        host: host,
        maxConnections: existing?.maxConnections,
        neverIntercept: excluded,
      ),
    );
  }
}
