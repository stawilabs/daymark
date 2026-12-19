import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/database.dart';
import '../../domain/track_types.dart';
import '../../domain/values.dart';
import 'ranking_result.dart';

enum RankingPeriod {
  day('day', 'Day', 'today'),
  week('week', 'Week', 'this week'),
  month('month', 'Month', 'this month'),
  year('year', 'Year', 'this year');

  const RankingPeriod(this.code, this.label, this.phrase);
  final String code;
  final String label;
  final String phrase;

  static RankingPeriod forFrequency(Frequency f) => switch (f) {
    Frequency.daily => day,
    Frequency.weekly => week,
    Frequency.monthly => month,
  };
}

/// Where the user stands among everyone recording the same activity.
/// Cached so the last answer survives going offline.
class RankingCard extends ConsumerStatefulWidget {
  const RankingCard({
    super.key,
    required this.track,
    required this.activity,
    required this.aggregation,
  });

  final Track track;
  final Activity activity;
  final Aggregation aggregation;

  @override
  ConsumerState<RankingCard> createState() => _RankingCardState();
}

class _RankingCardState extends ConsumerState<RankingCard> {
  late RankingPeriod _period = RankingPeriod.forFrequency(
    widget.track.frequency,
  );
  RankingResult? _result;
  DateTime? _asOf; // set only when showing cached figures
  bool _loading = true;

  String get _key =>
      'ranking:${widget.activity.id}:${_period.code}:${widget.aggregation.code}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(RankingCard old) {
    super.didUpdateWidget(old);
    if (old.aggregation != widget.aggregation ||
        old.activity.id != widget.activity.id) {
      _load();
    }
  }

  Future<void> _load() async {
    final key = _key;
    final db = ref.read(databaseProvider);
    setState(() {
      _loading = true;
      _result = null;
      _asOf = null;
    });
    RankingResult? result;
    DateTime? asOf;
    try {
      final json = await ref
          .read(remoteApiProvider)
          .activityRanking(
            activityId: widget.activity.id,
            period: _period.code,
            anchor: DateTime.now().toUtc(),
            aggregation: widget.aggregation,
          );
      result = RankingResult.fromJson(json);
      try {
        await db.writeValue(
          key,
          jsonEncode({
            'fetched_at': DateTime.now().toIso8601String(),
            'data': json,
          }),
        );
      } catch (_) {}
    } catch (_) {
      try {
        final raw = await db.readValue(key);
        if (raw != null) {
          final m = jsonDecode(raw) as Map<String, dynamic>;
          result = RankingResult.fromJson(m['data'] as Map<String, dynamic>);
          asOf = DateTime.tryParse(m['fetched_at'] as String? ?? '');
        }
      } catch (_) {}
    }
    if (!mounted || key != _key) return;
    setState(() {
      _result = result;
      _asOf = asOf;
      _loading = false;
    });
  }

  String _num(double v) =>
      Values.formatAggregate(v, widget.track.valueType, widget.aggregation);

  String _row(RankingScope s) {
    if (s.hidden) {
      return s.name == null
          ? 'Not enough people yet'
          : 'Not enough people in ${s.name} yet';
    }
    final none = _result?.better == 'none';
    return [
      s.myValue != null
          ? 'You ${_num(s.myValue!)}'
          : 'No entries ${_period.phrase}',
      if (s.myRank != null) '#${s.myRank} of ${s.participants}',
      if (s.topValue != null) 'top ${_num(s.topValue!)}',
      if (s.median != null) 'median ${_num(s.median!)}',
      if (none && s.myValue != null && s.belowShare != null)
        '${(s.belowShare! * 100).round()}% are below you',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: c.onSurfaceVariant,
    );
    final result = _result;

    Widget body;
    if (result == null) {
      body = _loading
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: LinearProgressIndicator(),
            )
          : Text('Rankings need a connection', style: muted);
    } else if (result.scopes.isEmpty) {
      body = Text('No rankings yet', style: muted);
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final s in result.scopes)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.name ?? 'World', style: theme.textTheme.labelLarge),
                  Text(_row(s), style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          if (_asOf != null)
            Text(
              'As of ${DateFormat.Hm().format(_asOf!.toLocal())}',
              style: muted,
            ),
        ],
      );
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Rankings', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final p in RankingPeriod.values)
                  ChoiceChip(
                    label: Text(p.label),
                    selected: p == _period,
                    onSelected: (_) {
                      if (p == _period) return;
                      setState(() => _period = p);
                      _load();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            body,
            const SizedBox(height: 4),
            Text(
              'Rankings are anonymous. Turn off in track settings.',
              style: muted,
            ),
          ],
        ),
      ),
    );
  }
}
