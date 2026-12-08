import 'package:shared_preferences/shared_preferences.dart';

/// Keys used for app-installation tracking.
abstract final class _AppInstallationKeys {
  const _AppInstallationKeys._();

  /// Written on first launch after a fresh install. Missing value means the
  /// app was just installed/reinstalled and any secure-storage data left
  /// over from a previous install must be treated as stale.
  static const String installId = 'app_install_id';
}

/// Tracks the current app installation identity.
///
/// Unlike [FlutterSecureStorage], data written to [SharedPreferences] is
/// reliably cleared on both Android and iOS when the app is uninstalled.
/// We use that property to detect a fresh install and, when detected, wipe
/// any stale secure-storage tokens that may have survived the uninstall.
class AppInstallationStorage {
  const AppInstallationStorage(this._prefs);

  final SharedPreferences _prefs;

  /// Returns `true` when no install id has been written yet.
  bool get isFreshInstall {
    return !_prefs.containsKey(_AppInstallationKeys.installId);
  }

  /// Persists a new install id, marking this installation as initialized.
  Future<void> markInstalled() async {
    await _prefs.setInt(
      _AppInstallationKeys.installId,
      DateTime.now().millisecondsSinceEpoch,
    );
  }
}
