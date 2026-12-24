import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scogger/core/rules.dart';
import 'package:scogger/data/progress.dart';
import 'package:scogger/data/progress_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

String legacyList(List<int> values) => values.map((v) => '$v|').join();

void main() {
  final stars = [3, 2, 1, ...List.filled(97, notPlayed)];

  test('imports a 1.1 save, and only once', () async {
    final repository = await loadRepository(
      legacy: {'keyLevel100s': legacyList(stars), 'voted': 1},
    );
    expect(repository.progress.stars, stars);
    expect(repository.ratingDismissed, isTrue);

    await repository.save(Progress.empty());
    final again = await ProgressRepository.load(
      readLegacy: () async => fail('must not be read again'),
    );
    expect(again.progress, Progress.empty());
  });

  test('converts the 1.0 format', () async {
    final repository = await loadRepository(legacy: {'keyLevel100': 2});
    expect(repository.progress.stars.take(3), [1, 1, notPlayed]);
  });

  test('treats a malformed save as empty', () async {
    for (final bad in ['', 'x|1|', '1|2|', legacyList(List.filled(100, 9))]) {
      final repository = await loadRepository(legacy: {'keyLevel100s': bad});
      expect(repository.progress, Progress.empty(), reason: bad);
    }
  });

  test('tries again later when the old save cannot be read', () async {
    SharedPreferences.setMockInitialValues({});
    await ProgressRepository.load(
      readLegacy: () async => throw PlatformException(code: 'error'),
    );
    final repository = await ProgressRepository.load(
      readLegacy: () async => {'keyLevel100': 1},
    );
    expect(repository.progress.stars.first, 1);
  });

  test('saved stars are still there after a restart', () async {
    final repository = await loadRepository();
    await repository.save(Progress.empty().withStars(0, 3));
    final reloaded = await ProgressRepository.load(
      readLegacy: () async => const {},
    );
    expect(reloaded.progress.stars.take(2), [3, notPlayed]);
  });

  test('unlocks played levels and the first unplayed one', () {
    final progress = Progress.empty().withStars(0, 1);
    expect(
      [for (var i = 0; i < 3; i++) progress.isUnlocked(i)],
      [true, true, false],
    );
    expect(progress.withStars(0, 3).withStars(0, 2).stars.first, 3);
  });
}
