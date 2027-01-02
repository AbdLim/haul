import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/dependencies.dart';
import '../../data/categories_repository.dart';
import '../../data/setting_keys.dart';
import '../../data/site_rules_repository.dart';
import 'chip_list_editor.dart';
import 'setting_builder.dart';
import 'settings_widgets.dart';

const _kib = 1024;
const _mib = 1024 * _kib;

class FileTypesPane extends StatelessWidget {
  const FileTypesPane({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = context.read<AppDependencies>();
    final settings = deps.settings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSection(
          title: 'Files Haul takes over',
          children: [
            SettingBuilder<List<String>>(
              settingKey: Keys.interceptExtensions,
              builder: (context, list) => Padding(
                padding: const EdgeInsets.all(16),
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
                  padding: const EdgeInsets.all(16),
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
