import 'package:kk_thotix_m3aak/features/splash/domain/models/config_model.dart';
import 'package:kk_thotix_m3aak/utill/app_constants.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Resolves the actual runtime installed version from the Android/iOS bundle
/// (versionName / CFBundleShortVersionString) and evaluates dashboard force-update rules.
class AppVersionHelper {
  AppVersionHelper._();

  static String? _cachedInstalledVersion;

  /// Returns the semantic version of the running Android or iOS binary
  /// (e.g. `2.0.3` on iOS or `1.0.5` on Android), falling back to
  /// [AppConstants.appVersion] only when platform channels are unavailable.
  static Future<String> getInstalledVersion() async {
    if (_cachedInstalledVersion != null && _cachedInstalledVersion!.isNotEmpty) {
      return _cachedInstalledVersion!;
    }
    try {
      final PackageInfo info = await PackageInfo.fromPlatform();
      final String normalized = normalizeVersion(info.version);
      if (normalized.isNotEmpty) {
        _cachedInstalledVersion = normalized;
        return normalized;
      }
    } catch (_) {}
    return normalizeVersion(AppConstants.appVersion);
  }

  /// Strips build metadata (`+5`) and surrounding whitespace.
  static String normalizeVersion(String? raw) {
    if (raw == null) return '';
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    return trimmed.split('+').first.trim();
  }

  /// Returns `true` ONLY when the platform's force-update toggle is enabled (`status == 1`)
  /// AND the configured minimum version is strictly greater than [installedVersion].
  static bool shouldForceUpdate({
    required UserAppVersionControl? versionControl,
    required bool isAndroid,
    required bool isIOS,
    required String installedVersion,
  }) {
    if (versionControl == null) return false;
    final ForAndroid? platformControl =
        isAndroid ? versionControl.forAndroid : (isIOS ? versionControl.forIos : null);
    if (platformControl == null) return false;
    if ((platformControl.status ?? 0) != 1) return false;

    final String minVersion = normalizeVersion(platformControl.version);
    final String currentVersion = normalizeVersion(installedVersion);
    if (minVersion.isEmpty || currentVersion.isEmpty) return false;

    return compareVersions(minVersion, currentVersion) == 1;
  }

  /// Compares two dot-separated version strings.
  /// Returns `1` if [version1] > [version2], `-1` if [version1] < [version2], `0` if equal.
  static int compareVersions(String version1, String version2) {
    final List<String> v1Components = normalizeVersion(version1).split('.');
    final List<String> v2Components = normalizeVersion(version2).split('.');

    final int maxLength = v1Components.length > v2Components.length
        ? v1Components.length
        : v2Components.length;

    for (int i = 0; i < maxLength; i++) {
      final int v1Part =
          i < v1Components.length ? int.tryParse(v1Components[i].trim()) ?? 0 : 0;
      final int v2Part =
          i < v2Components.length ? int.tryParse(v2Components[i].trim()) ?? 0 : 0;

      if (v1Part > v2Part) return 1;
      if (v1Part < v2Part) return -1;
    }

    return 0;
  }
}
