import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scogger/core/rules.dart';
import 'package:scogger/data/progress.dart';
import 'package:scogger/data/progress_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

String legacyList(List<int> values) => values.map((v) => '$v|').join();

void main() {
  final hundred = [3, 2, 1, ...List.filled(97, notPlayed)];

  test('imports a 1.1 save, and only once', () async {
    final repository = await loadRepository(
      legacy: {
        'keyLevel10': legacyList([5, 7, ...List.filled(8, notPlayed)]),
        'keyLevel100s': legacyList(hundred),
        'voted': 1,
      },
    );
    expect(repository.progress.ten.take(3), [5, 7, notPlayed]);
    expect(repository.progress.hundred, hundred);
    expect(repository.ratingDismissed, isTrue);

    await repository.save(Progress.empty());
    final again = await ProgressRepository.load(
      readLegacy: () async => fail('must not be read again'),
    );
    expect(again.progress, Progress.empty());
  });

  test('converts the 1.0 format', () async {
    final repository = await loadRepository(legacy: {'keyLevel100': 2});
    expect(repository.progress.hundred.take(3), [1, 1, notPlayed]);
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
    expect(repository.progress.hundred.first, 1);
  });

  test('erasing one mode keeps the other (defect 1)', () async {
    final repository = await loadRepository();
    await repository.save(Progress.empty().withTen(0, 4).withHundred(0, 3));
    await repository.save(repository.progress.erased(GameMode.ten));

    final reloaded = await ProgressRepository.load(
      readLegacy: () async => const {},
    );
    expect(reloaded.progress.ten.first, notPlayed);
    expect(reloaded.progress.hundred.first, 3);
  });

  test('unlocks played levels and the first unplayed one', () {
    final progress = Progress.empty().withHundred(0, 1);
    expect(
      [for (var i = 0; i < 3; i++) progress.isUnlocked(i)],
      [true, true, false],
    );
    expect(progress.withHundred(0, 3).withHundred(0, 2).hundred.first, 3);
  });
}
