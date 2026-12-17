import 'package:daymark/data/database.dart';
import 'package:daymark/domain/track_types.dart';
import 'package:daymark/features/tracks/track_summary.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 16, 12); // a Wednesday
  Track track() => Track(
    id: 't',
    ownerId: 'me',
    name: 'Push-ups',
    description: '',
    valueType: ValueType.number,
    unit: 'reps',
    frequency: Frequency.weekly,
    visibility: TrackVisibility.personal,
    aggregation: Aggregation.sum,
    activityId: null,
    inRankings: true,
    version: 1,
    createdAt: now,
    updatedAt: now,
    deletedAt: null,
    dirty: false,
  );
  Entry entry(String id, double v) => Entry(
    id: id,
    trackId: 't',
    value: v,
    recordedAt: now,
    recordedBy: 'me',
    note: null,
    revision: 1,
    createdAt: now,
    updatedAt: now,
    deletedAt: null,
    dirty: false,
  );

  test('viewAs changes the aggregation of every figure', () {
    final entries = [entry('a', 2), entry('b', 4)];
    expect(TrackSummary(track(), entries, now: now).currentText, '6');
    final avg = TrackSummary(
      track(),
      entries,
      now: now,
      viewAs: Aggregation.average,
    );
    expect(avg.currentText, '3');
    expect(avg.aggregation, Aggregation.average);
  });
}
