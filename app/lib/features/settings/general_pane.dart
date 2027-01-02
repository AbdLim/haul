import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/cubits/browser_status_cubit.dart';
import '../../app/dependencies.dart';
import '../../app/platform_names.dart';
import '../../app/theme/haul_theme.dart';
import '../../data/setting_keys.dart';
import '../../services/bridge/bridge_controller.dart';
import 'copy_token_button.dart';
import 'setting_builder.dart';
import 'synced_text_field.dart';
import 'settings_widgets.dart';

class GeneralPane extends StatelessWidget {
  const GeneralPane({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = HaulTheme.of(context);
    final deps = context.read<AppDependencies>();
    final settings = deps.settings;
    final bridge = deps.bridge;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSection(
          title: 'Startup',
          children: [
            SettingsToggleRow(
              settingKey: Keys.launchAtLogin,
              label: 'Open Haul at login',
              help:
                  'Start Haul when you log in to your ${PlatformNames.computer}.',
            ),
            SettingsToggleRow(
              settingKey: Keys.startHidden,
              label: 'Start hidden',
              help:
                  'Open with no window; Haul works from the '
                  '${PlatformNames.trayArea}.',
            ),
            SettingsToggleRow(
              settingKey: Keys.resumeOnLaunch,
              label: 'Resume downloads on launch',
              help: 'Carry on with downloads that were running when Haul quit.',
            ),
            SettingsToggleRow(
              settingKey: Keys.keepAwake,
              label: 'Keep ${PlatformNames.computer} awake while downloading',
              help:
                  'Stops your ${PlatformNames.computer} sleeping until '
                  'downloads finish.',
            ),
          ],
        ),
        SettingsSection(
          title: 'Browser integration',
          children: [
            SettingsToggleRow(
              settingKey: Keys.browserIntegrationEnabled,
              label: 'Take over downloads from browsers',
              help: 'Needs the Haul extension in your browser.',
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
                  'The extension talks to Haul on this port, on this Mac only.',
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
      ],
    );
  }
}
