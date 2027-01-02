import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/dependencies.dart';
import '../../app/theme/haul_theme.dart';
import '../../data/categories_repository.dart';
import '../../data/setting_keys.dart';
import 'chip_list_editor.dart';
import 'folder_row.dart';
import 'settings_widgets.dart';

class SaveToPane extends StatelessWidget {
  const SaveToPane({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = context.read<AppDependencies>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StreamBuilder<List<DownloadCategory>>(
          stream: deps.categories.watchAll(),
          builder: (context, snap) {
            final categories = snap.data ?? const <DownloadCategory>[];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SettingsSection(
                  title: 'Folders',
                  children: [
                    for (final c in categories)
                      SettingsRow(
                        label: c.name,
                        help: c.name == otherCategoryName
                            ? 'For downloads that match no other category.'
                            : null,
                        control: FolderControl(
                          path: c.saveDir,
                          onChosen: (dir) =>
                              deps.categories.setSaveDir(c.id, dir),
                        ),
                      ),
                    SettingsToggleRow(
                      settingKey: Keys.rememberLastFolderPerCategory,
                      label: 'Remember the last folder for each category',
                      help:
                          'A folder you pick in the Add download dialog is '
                          'used next time.',
                    ),
                  ],
                ),
                SettingsSection(
                  title: 'File types in each category',
                  children: [
                    for (final c in categories)
                      if (c.name != otherCategoryName)
                        _CategoryTypes(category: c),
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _CategoryTypes extends StatelessWidget {
  const _CategoryTypes({required this.category});
  final DownloadCategory category;

  @override
  Widget build(BuildContext context) {
    final c = category;
    final categories = context.read<AppDependencies>().categories;
    return Padding(
      padding: const EdgeInsets.all(HaulSpace.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(c.name, style: HaulTheme.of(context).text.body),
          const SizedBox(height: HaulSpace.s),
          ChipListEditor(
            values: c.extensions,
            hint: 'Add an extension to ${c.name}',
            semanticLabel: 'Add an extension to ${c.name}',
            onAdd: (text) {
              final ext = CategoriesRepository.cleanExtension(text);
              if (ext.isEmpty || c.extensions.contains(ext)) return;
              categories.setExtensions(c.id, [...c.extensions, ext]);
            },
            onRemove: (ext) => categories.setExtensions(c.id, [
              for (final e in c.extensions)
                if (e != ext) e,
            ]),
          ),
        ],
      ),
    );
  }
}
