import 'package:flutter/services.dart';

import 'settings_service.dart';

/// Lightweight tactile feedback wrapper respecting the user's vibration preference.
class HapticsService {
  const HapticsService(this._settings);

  final SettingsController _settings;

  void tap() {
    if (_settings.vibrationEnabled) {
      HapticFeedback.selectionClick();
    }
  }

  void roll() {
    if (_settings.vibrationEnabled) {
      HapticFeedback.lightImpact();
    }
  }

  void hop() {
    if (_settings.vibrationEnabled) {
      HapticFeedback.selectionClick();
    }
  }

  void capture() {
    if (_settings.vibrationEnabled) {
      HapticFeedback.heavyImpact();
    }
  }

  void homeReached() {
    if (_settings.vibrationEnabled) {
      HapticFeedback.mediumImpact();
    }
  }
}
