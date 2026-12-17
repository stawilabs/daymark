import 'package:daymark/domain/stats.dart';
import 'package:daymark/domain/track_types.dart';
import 'package:daymark/domain/values.dart';
import 'package:flutter_test/flutter_test.dart';

Observation obs(double v, DateTime at, [String by = 'me']) =>
    Observation(value: v, recordedAt: at, recordedBy: by);

void main() {
  final now = DateTime(2026, 12, 9, 18); // a Wednesday

  group('periodStart', () {
    test('weeks start on Monday', () {
      expect(Stats.periodStart(now, Frequency.weekly), DateTime(2026, 12, 7));
    });
    test('months start on the 1st', () {
      expect(Stats.periodStart(now, Frequency.monthly), DateTime(2026, 12));
    });
    test('shift crosses month boundaries', () {
      expect(
        Stats.shift(DateTime(2026, 12, 1), Frequency.daily, -1),
        DateTime(2026, 11, 30),
      );
      expect(
        Stats.shift(DateTime(2026, 1), Frequency.monthly, -1),
        DateTime(2025, 12),
      );
    });
  });

  group('aggregate', () {
    final list = [
      obs(35, DateTime(2026, 12, 9, 7)),
      obs(40, DateTime(2026, 12, 9, 12)),
      obs(25, DateTime(2026, 12, 9, 9)),
    ];
    test('sum, average, min, max', () {
      expect(Stats.aggregate(list, Aggregation.sum), 100);
      expect(Stats.aggregate(list, Aggregation.average), closeTo(33.33, 0.01));
      expect(Stats.aggregate(list, Aggregation.min), 25);
      expect(Stats.aggregate(list, Aggregation.max), 40);
    });
    test('last is by measurement time, not insertion order', () {
      expect(Stats.aggregate(list, Aggregation.last), 40);
    });
    test('count counts yes answers', () {
      expect(
        Stats.aggregate([
          obs(1, now),
          obs(0, now),
          obs(1, now),
        ], Aggregation.count),
        2,
      );
    });
    test('empty is null, not zero', () {
      expect(Stats.aggregate(const [], Aggregation.sum), isNull);
    });
  });

  test('series keeps empty periods so gaps show', () {
    final s = Stats.series(
      [obs(5, DateTime(2026, 12, 9, 6)), obs(3, DateTime(2026, 12, 7, 6))],
      Frequency.daily,
      Aggregation.sum,
      now: now,
      periods: 4,
    );
    expect(s.map((p) => p.start.day), [6, 7, 8, 9]);
    expect(s.map((p) => p.value), [null, 3, null, 5]);
  });

  test('group total and contributions (collaborative tracking)', () {
    final today = [
      obs(35, now, 'peter'),
      obs(40, now, 'john'),
      obs(25, now, 'sarah'),
      obs(50, now, 'james'),
      obs(30, now, 'mary'),
      obs(99, now.subtract(const Duration(days: 1)), 'john'),
    ];
    expect(
      Stats.current(today, Frequency.daily, Aggregation.sum, now: now),
      180,
    );
    final parts = Stats.contributions(
      today,
      Frequency.daily,
      Aggregation.sum,
      now: now,
    );
    expect(parts.first.key, 'james');
    expect(parts.map((e) => e.value).reduce((a, b) => a + b), 180);
  });

  test('streak tolerates the current period being empty', () {
    final list = [
      obs(1, DateTime(2026, 12, 8)),
      obs(1, DateTime(2026, 12, 7)),
      obs(1, DateTime(2026, 12, 5)),
    ];
    expect(Stats.streak(list, Frequency.daily, now: now), 2);
  });

  group('longestStreak', () {
    test('is the longest run of consecutive periods ever', () {
      final list = [
        obs(1, DateTime(2026, 12, 8)),
        obs(1, DateTime(2026, 12, 7)),
        // gap on the 6th
        obs(1, DateTime(2026, 12, 5)),
        obs(2, DateTime(2026, 12, 4, 7)),
        obs(1, DateTime(2026, 12, 4, 21)), // same day counts once
        obs(1, DateTime(2026, 12, 3)),
      ];
      expect(Stats.longestStreak(list, Frequency.daily), 3);
    });

    test('is zero without entries', () {
      expect(Stats.longestStreak(const [], Frequency.daily), 0);
    });

    test('counts weeks across a month boundary', () {
      final list = [
        obs(1, DateTime(2026, 11, 25)), // week of Nov 23
        obs(1, DateTime(2026, 12, 1)), // week of Nov 30
        obs(1, DateTime(2026, 12, 9)), // week of Dec 7
      ];
      expect(Stats.longestStreak(list, Frequency.weekly), 3);
    });

    test('yes/no tracks only count periods with a yes', () {
      final list = [
        obs(1, DateTime(2026, 12, 8)),
        obs(0, DateTime(2026, 12, 7)),
        obs(1, DateTime(2026, 12, 6)),
        obs(1, DateTime(2026, 12, 5)),
      ];
      expect(
        Stats.longestStreak(list, Frequency.daily, requireTruthy: true),
        2,
      );
    });

    test('survives a daylight-saving change', () {
      // Europe/US clocks shift in late March / October; consecutive local
      // days must still count as consecutive.
      final list = [
        for (var d = 20; d <= 31; d++) obs(1, DateTime(2026, 3, d, 9)),
      ];
      expect(Stats.longestStreak(list, Frequency.daily), 12);
    });
  });

  group('formatting', () {
    test('durations', () {
      expect(Values.format(2700, ValueType.duration), '45m');
      expect(Values.format(7200, ValueType.duration), '2h');
      expect(Values.format(5400, ValueType.duration), '1h 30m');
    });
    test('yes/no aggregates', () {
      expect(
        Values.formatAggregate(0.75, ValueType.boolean, Aggregation.average),
        '75%',
      );
      expect(
        Values.formatAggregate(5, ValueType.boolean, Aggregation.count),
        '5',
      );
    });
    test('numbers', () {
      expect(Values.format(5.2, ValueType.number), '5.2');
      expect(Values.format(2.5, ValueType.number), '2.5');
    });
  });
}
