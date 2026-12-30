import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _androidHaptics = MethodChannel('al_furqan/haptics');

Future<void> _impact() async {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      await _androidHaptics.invokeMethod<void>('click');
      return;
    } on MissingPluginException {
      // Flutter hosts without the Android channel still support platform feedback.
    } on PlatformException {
      // A device can deny access to its vibration service.
    }
  }
  await HapticFeedback.lightImpact();
}

/// Wrap the actual action, so disabled controls and cancelled taps stay silent.
VoidCallback? hapticTap(VoidCallback? action) => action == null
    ? null
    : () {
        unawaited(_impact());
        action();
      };

ValueChanged<T>? hapticChoice<T>(ValueChanged<T>? action) => action == null
    ? null
    : (value) {
        unawaited(_impact());
        action(value);
      };

/// CupertinoSwitch already emits a light impact on iOS.
ValueChanged<bool> hapticSwitch(ValueChanged<bool> action) =>
    defaultTargetPlatform == TargetPlatform.iOS
    ? action
    : hapticChoice(action)!;
