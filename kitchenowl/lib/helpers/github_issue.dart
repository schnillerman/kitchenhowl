import 'package:kitchenowl/helpers/version_line.dart';

/// Release tag the app's build name was taken from
/// (`--dart-define=BUILD_RELEASE=...`), empty for unreleased and plain builds.
const String buildRelease = String.fromEnvironment('BUILD_RELEASE');

const String _repository = 'https://github.com/schnillerman/kitchenhowl';

/// A build name is the release name followed by the commit,
/// e.g. `0.9.1+howl.1.2.8da6d00`.
final RegExp _buildName = RegExp(r'^(.+)\.([0-9a-f]{7,40})$');

/// The page for a new GitHub issue with the app and server versions filled in.
Uri githubIssueUrl({
  String? packageVersion,
  String? buildNumber,
  String appBuild = buildVersion,
  String appRelease = buildRelease,
  int? serverVersion,
  String? serverBuild,
  String? serverRelease,
}) {
  final app = _version(appBuild, appRelease, '$packageVersion');
  final body = StringBuffer('- App: $app (build $buildNumber)\n');
  if (serverVersion != null) {
    final server =
        _version(serverBuild ?? '', serverRelease ?? '', '$serverVersion');
    body.write('- Server: $server\n');
  }
  // Empty line, the description goes below it
  body.write('\n');

  return Uri.parse('$_repository/issues/new')
      .replace(queryParameters: {'body': body.toString()});
}

/// Markdown for one version: links to the release (if [release] names one) and
/// the commit of [build], or plain text without a build name.
String _version(String build, String release, String fallback) {
  if (build.isEmpty) return 'v$fallback';
  final match = _buildName.firstMatch(build);
  if (match == null) return 'v$build';
  final name = 'v${match[1]}';
  final commit = match[2]!;
  final version = release.isEmpty
      ? name
      : '[$name]($_repository/releases/tag/${Uri.encodeComponent(release)})';

  return '$version · [$commit]($_repository/commit/$commit)';
}
