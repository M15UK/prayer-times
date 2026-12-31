import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prayer_times/data/app_update.dart';

void main() {
  test('compares versions as numbers, part by part', () {
    expect(isNewer('v1.1.0', than: '1.0.0'), isTrue);
    expect(isNewer('v1.10.0', than: '1.9.3'), isTrue);
    expect(isNewer('v2.0.0', than: '1.9.9'), isTrue);
    expect(isNewer('v1.0.0', than: '1.0.0'), isFalse);
    expect(isNewer('v1.0.9', than: '1.1.0'), isFalse);
  });

  test('a tag that is not a version is never newer', () {
    for (final tag in ['', 'latest', 'v2', 'v2.0.0-beta', 'v2.0.x']) {
      expect(isNewer(tag, than: '1.0.0'), isFalse, reason: tag);
    }
  });

  group('the daily check', () {
    late SharedPreferences storage;
    late DateTime today;
    late List<Uri> asked;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storage = await SharedPreferences.getInstance();
      today = DateTime(2026, 12, 31, 18);
      asked = [];
    });

    UpdateCheck check({
      String body = '{"tag_name": "v1.1.0"}',
      int status = 200,
      String? installed = '1.0.0',
      Exception? failure,
    }) => UpdateCheck(
      storage,
      installed: () async => installed,
      now: () => today,
      fetch: (url) async {
        asked.add(url);
        if (failure != null) throw failure;
        return (status: status, body: body);
      },
    );

    test('says when a newer version is out, until the user is told', () async {
      expect(await check().isDue(), isTrue);
      expect('${asked.single}', latestReleaseUrl);
      expect(await check().isDue(), isTrue); // not shown yet: still due
    });

    test('once told, stays quiet that day and comes back the next', () async {
      check().told();
      expect(await check().isDue(), isFalse);

      today = DateTime(2027, 1, 1, 6);
      expect(await check().isDue(), isTrue);
    });

    test('up to date: says nothing, and asks only once a day', () async {
      expect(await check(installed: '1.1.0').isDue(), isFalse);
      expect(await check(installed: '1.1.0').isDue(), isFalse);
      expect(asked, hasLength(1));
    });

    test('offline, refused or answered with nonsense: says nothing, and '
        'tries again later the same day', () async {
      for (final failing in [
        check(failure: const SocketException('offline')),
        check(status: 403),
        check(body: '<html>'),
        check(body: '[]'),
        check(body: '{"tag_name": 5}'),
      ]) {
        expect(await failing.isDue(), isFalse);
      }
      expect(await check().isDue(), isTrue);
    });

    test('a phone that cannot tell its own version is left alone', () async {
      expect(await check(installed: null).isDue(), isFalse);
      expect(asked, isEmpty);
    });
  });
}
