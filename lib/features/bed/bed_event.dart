import 'package:flutter/foundation.dart';
import 'package:nukadoko/core/persisted_notifier.dart';

/// Names are persisted: don't rename the values.
enum CareType {
  stir('かき混ぜ', '混ぜる', '🥄'),
  nuka('ぬか', 'ぬかを足す', '🌾'),
  salt('塩', '塩を足す', '🧂'),
  spice('薬味', '薬味を足す', '🌶️');

  new(this.label, this.action, this.emoji);

  final String label;
  final String action;
  final String emoji;
}

@immutable
class BedEvent {
  const new({
    required this.id,
    required this.type,
    required this.at,
    this.grams,
    this.memo = '',
  });

  factory fromJson(Map<String, dynamic> json) => BedEvent(
    id: json['id'] as int,
    type: CareType.values.byName(json['type'] as String),
    at: decodeInstant(json['at']),
    grams: json['grams'] as int?,
    memo: json['memo'] as String? ?? '',
  );

  final int id;
  final CareType type;
  final DateTime at;

  /// Amount added; null when unknown and always null for [CareType.stir].
  final int? grams;
  final String memo;

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'at': encodeInstant(at),
    if (grams != null) 'grams': grams,
    if (memo.isNotEmpty) 'memo': memo,
  };
}
