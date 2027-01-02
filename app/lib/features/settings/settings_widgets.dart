import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/components/components.dart';
import '../../app/dependencies.dart';
import '../../app/theme/haul_theme.dart';
import '../../data/setting_key.dart';
import 'setting_builder.dart';

/// A heading over a group of rows in a pane.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    required this.title,
    required this.children,
    super.key,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = HaulTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: HaulSpace.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: HaulSpace.s),
            child: Text(title, style: theme.text.heading),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.colors.bgSurface,
              borderRadius: BorderRadius.circular(HaulRadii.row),
              border: Border.all(color: theme.colors.borderSubtle),
            ),
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0)
                    Container(height: 1, color: theme.colors.borderSubtle),
                  children[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One setting: a label, a line of help under it, and the control on the
/// right.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    required this.label,
    required this.control,
    this.help,
    super.key,
  });

  final String label;
  final String? help;
  final Widget control;

  @override
  Widget build(BuildContext context) {
    final theme = HaulTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: HaulSpace.m,
        vertical: 12,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.text.body),
                if (help != null) ...[
                  const SizedBox(height: 2),
                  Text(help!, style: theme.text.caption),
                ],
              ],
            ),
          ),
          const SizedBox(width: HaulSpace.m),
          control,
        ],
      ),
    );
  }
}

/// A toggle bound to a boolean setting.
class SettingToggle extends StatelessWidget {
  const SettingToggle({
    required this.settingKey,
    required this.label,
    super.key,
  });

  final SettingKey<bool> settingKey;
  final String label;

  @override
  Widget build(BuildContext context) => SettingBuilder<bool>(
    settingKey: settingKey,
    builder: (context, on) => HaulToggle(
      value: on,
      semanticLabel: label,
      onChanged: (v) =>
          context.read<AppDependencies>().settings.set(settingKey, v),
    ),
  );
}

/// A [SettingsRow] that switches one setting on or off.
class SettingsToggleRow extends StatelessWidget {
  const SettingsToggleRow({
    required this.settingKey,
    required this.label,
    this.help,
    super.key,
  });

  final SettingKey<bool> settingKey;
  final String label;
  final String? help;

  @override
  Widget build(BuildContext context) => SettingsRow(
    label: label,
    help: help,
    control: SettingToggle(settingKey: settingKey, label: label),
  );
}

/// A dropdown of numbers bound to a setting. A value that is not one of
/// [choices] is offered too, so what is set always shows.
class SettingNumberDropdown extends StatelessWidget {
  const SettingNumberDropdown({
    required this.settingKey,
    required this.choices,
    this.format = _plain,
    this.width = 120,
    super.key,
  });

  final SettingKey<int> settingKey;
  final List<int> choices;
  final String Function(int) format;
  final double width;

  static String _plain(int n) => '$n';

  @override
  Widget build(BuildContext context) => SettingBuilder<int>(
    settingKey: settingKey,
    builder: (context, n) => HaulDropdown<int>(
      width: width,
      value: n,
      items: [
        for (final v in {...choices, n}.toList()..sort())
          HaulDropdownItem(v, format(v)),
      ],
      onChanged: (v) =>
          context.read<AppDependencies>().settings.set(settingKey, v),
    ),
  );
}
