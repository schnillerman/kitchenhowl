import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/helpers/version_line.dart';

void main() {
  test('plain builds show the package and API versions', () {
    expect(
      versionLine(
        packageVersion: '0.9.1',
        buildNumber: '128',
        appBuild: '',
        serverVersion: 128,
      ),
      'v0.9.1 (128) | Server v128',
    );
  });

  test('build versions of app and server replace them', () {
    expect(
      versionLine(
        packageVersion: '0.9.1',
        buildNumber: '2004',
        appBuild: '0.9.1-x.1+abc1234',
        serverVersion: 128,
        serverBuild: '0.9.1-x.1+abc1234',
      ),
      'v0.9.1-x.1+abc1234 (2004) | Server v0.9.1-x.1+abc1234',
    );
  });

  test('without a server only the app is named', () {
    expect(
      versionLine(packageVersion: '0.9.1', buildNumber: '128', appBuild: ''),
      'v0.9.1 (128)',
    );
  });
}
