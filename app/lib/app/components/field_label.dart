import 'package:flutter/widgets.dart';

import '../theme/haul_theme.dart';

/// The name of a field or a value, above it.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: HaulSpace.half),
    child: Text(text, style: HaulTheme.of(context).text.caption),
  );
}
