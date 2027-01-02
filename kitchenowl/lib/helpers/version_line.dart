/// Version the app was built as (`--dart-define=BUILD_VERSION=...`), empty for
/// a plain build.
const String buildVersion = String.fromEnvironment('BUILD_VERSION');

/// The line in the settings that names the app and server versions.
String versionLine({
  String? packageVersion,
  String? buildNumber,
  String appBuild = buildVersion,
  int? serverVersion,
  String? serverBuild,
}) {
  final app =
      'v${appBuild.isEmpty ? packageVersion : appBuild} ($buildNumber)';
  if (serverVersion == null) return app;
  final server = serverBuild == null || serverBuild.isEmpty
      ? '$serverVersion'
      : serverBuild;
  return '$app | Server v$server';
}
