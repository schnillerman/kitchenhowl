import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/helpers/github_issue.dart';

void main() {
  const repository = 'https://github.com/schnillerman/kitchenhowl';
  const release = '$repository/releases/tag/v0.9.1%2Bhowl.1.2';

  test('released builds link the release and the commit', () {
    final url = githubIssueUrl(
      buildNumber: '2006',
      appBuild: '0.9.1+howl.1.2.8da6d00',
      appRelease: 'v0.9.1+howl.1.2',
      serverVersion: 128,
      serverBuild: '0.9.1+howl.1.2.376b219',
      serverRelease: 'v0.9.1+howl.1.2',
    );

    expect(url.toString(), startsWith('$repository/issues/new?body='));
    expect(
      url.queryParameters['body'],
      '- App: [v0.9.1+howl.1.2]($release) · '
      '[8da6d00]($repository/commit/8da6d00) (build 2006)\n'
      '- Server: [v0.9.1+howl.1.2]($release) · '
      '[376b219]($repository/commit/376b219)\n'
      '\n',
    );
  });

  test('unreleased builds link the commit only', () {
    final url = githubIssueUrl(
      buildNumber: '2006',
      appBuild: '0.9.1+howl.1.3.8da6d00',
      appRelease: '',
      serverVersion: 128,
      serverBuild: '0.9.1+howl.1.3.376b219',
    );

    expect(
      url.queryParameters['body'],
      '- App: v0.9.1+howl.1.3 · '
      '[8da6d00]($repository/commit/8da6d00) (build 2006)\n'
      '- Server: v0.9.1+howl.1.3 · '
      '[376b219]($repository/commit/376b219)\n'
      '\n',
    );
  });

  test('plain builds show the versions without links', () {
    final url = githubIssueUrl(
      packageVersion: '0.9.1',
      buildNumber: '128',
      appBuild: '',
      appRelease: '',
      serverVersion: 128,
    );

    expect(
      url.queryParameters['body'],
      '- App: v0.9.1 (build 128)\n- Server: v128\n\n',
    );
  });

  test('without a server only the app is named', () {
    final url = githubIssueUrl(
      packageVersion: '0.9.1',
      buildNumber: '128',
      appBuild: '',
      appRelease: '',
    );

    expect(url.queryParameters['body'], '- App: v0.9.1 (build 128)\n\n');
  });
}
