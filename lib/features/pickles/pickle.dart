import 'package:flutter/foundation.dart';
import 'package:nukadoko/core/persisted_notifier.dart';

enum PickleStage { pickling, ready, over }

const minPickleHours = 1;
const int maxPickleHours = 24 * 30;

/// Saved by the first version, but missing from the fonts of older devices.
const _replacedEmoji = {'🫛': '🌿', '🪵': '🥢', '🫑': '🌶️'};

@immutable
class Pickle {
  const new({
    required this.id,
    required this.name,
    required this.emoji,
    required this.startedAt,
    required this.targetHours,
    required this.limitHours,
    this.finishedAt,
  });

  factory fromJson(Map<String, dynamic> json) => Pickle(
    id: json['id'] as int,
    name: json['name'] as String,
    emoji: _replacedEmoji[json['emoji']] ?? json['emoji'] as String,
    startedAt: decodeInstant(json['startedAt']),
    targetHours: json['targetHours'] as int,
    limitHours: json['limitHours'] as int,
    finishedAt: json['finishedAt'] == null
        ? null
        : decodeInstant(json['finishedAt']),
  );

  final int id;
  final String name;
  final String emoji;
  final DateTime startedAt;

  /// Ready to eat after this long.
  final int targetHours;

  /// Too sour after this long; at least [targetHours].
  final int limitHours;

  /// When it was taken out; null while still in the bed.
  final DateTime? finishedAt;

  DateTime get readyAt => startedAt.add(Duration(hours: targetHours));
  DateTime get limitAt => startedAt.add(Duration(hours: limitHours));

  PickleStage stageAt(DateTime now) {
    if (now.isBefore(readyAt)) return PickleStage.pickling;
    return now.isAfter(limitAt) ? PickleStage.over : PickleStage.ready;
  }

  /// 0 when just started, 1 once ready.
  double progressAt(DateTime now) =>
      (now.difference(startedAt).inMinutes / (targetHours * 60)).clamp(0, 1);

  Pickle withFinishedAt(DateTime? finishedAt) => Pickle(
    id: id,
    name: name,
    emoji: emoji,
    startedAt: startedAt,
    targetHours: targetHours,
    limitHours: limitHours,
    finishedAt: finishedAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'emoji': emoji,
    'startedAt': encodeInstant(startedAt),
    'targetHours': targetHours,
    'limitHours': limitHours,
    if (finishedAt case final t?) 'finishedAt': encodeInstant(t),
  };
}

/// The next value of the hours stepper: finer for short pickling, coarser
/// for long, so both 6 hours and 2 weeks are a few taps away.
int stepPickleHours(int hours, {required bool up}) {
  final base = up ? hours : hours - 1;
  final step = base < 24
      ? 1
      : base < 72
      ? 6
      : 24;
  final next = up ? hours + step : hours - step;
  return next.clamp(minPickleHours, maxPickleHours);
}
