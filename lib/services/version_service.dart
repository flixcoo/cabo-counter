import 'package:cabo_counter/core/constants.dart';
import 'package:package_info_plus/package_info_plus.dart';

class VersionService {
  static String _version = '-.-.-';
  static String _buildNumber = '-';

  static Future<void> init() async {
    var packageInfo = await PackageInfo.fromPlatform();
    _version = packageInfo.version;
    _buildNumber = packageInfo.buildNumber;
  }

  static String getVersionNumber() => _version;

  static String getVersion() {
    if (_version == '-.-.-') {
      return getVersionNumber();
    }
    return '${Constants.appDevPhase} $_version';
  }

  static String getBuildNumber() => _buildNumber;

  static String getVersionWithBuild() => '$_version ($_buildNumber)';
}
