import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/components/components.dart';
import '../../app/dependencies.dart';

/// Copies the token that pairs a browser with this app.
class CopyTokenButton extends StatelessWidget {
  const CopyTokenButton({this.kind = HaulButtonKind.secondary, super.key});
  final HaulButtonKind kind;

  @override
  Widget build(BuildContext context) => HaulButton(
    label: 'Copy token',
    icon: HaulIcons.copy,
    kind: kind,
    onPressed: () async {
      final token = await context
          .read<AppDependencies>()
          .settings
          .ensureBridgeToken();
      await Clipboard.setData(ClipboardData(text: token));
    },
  );
}
