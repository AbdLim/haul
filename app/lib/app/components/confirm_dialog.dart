import 'package:flutter/widgets.dart';

import '../theme/haul_theme.dart';
import 'button.dart';
import 'dialog.dart';

/// Asks a yes-or-no question and returns true only if the answer is yes.
/// Escape, clicking outside, or the cancel button all mean no.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Keep',
  bool destructive = false,
}) async {
  final answer = await showHaulDialog<bool>(
    context,
    builder: (ctx) {
      final theme = HaulTheme.of(ctx);
      return HaulDialog(
        title: title,
        width: 400,
        actions: [
          HaulButton(
            label: cancelLabel,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          HaulButton(
            label: confirmLabel,
            kind: destructive ? HaulButtonKind.danger : HaulButtonKind.primary,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
        child: Text(message, style: theme.text.secondary),
      );
    },
  );
  return answer ?? false;
}
