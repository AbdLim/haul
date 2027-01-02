import 'package:flutter/widgets.dart';

import '../../app/platform_names.dart';
import '../../data/setting_keys.dart';
import 'settings_widgets.dart';

class GeneralPane extends StatelessWidget {
  const GeneralPane({super.key});

  @override
  Widget build(BuildContext context) {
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
      ],
    );
  }
}
