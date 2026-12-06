import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Reliably unfocuses any active text input and ensures both normal and numeric
/// soft keyboards close on Android & iOS without flickering during field-to-field switches.
void dismissKeyboard({FocusNode? node}) {
  if (node != null && node.hasFocus) {
    node.unfocus();
  } else {
    FocusManager.instance.primaryFocus?.unfocus();
  }

  // Confirm after the frame settles that no other EditableText gained focus,
  // then explicitly hide the platform IME (critical for numeric keyboards on Android).
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final active = FocusManager.instance.primaryFocus;
    final activeWidget = active?.context?.widget;
    final isStillEditing = active != null &&
        active.hasFocus &&
        (activeWidget is EditableText ||
            active.context?.findAncestorWidgetOfExactType<EditableText>() !=
                null);
    if (!isStillEditing) {
      SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
    }
  });
}
