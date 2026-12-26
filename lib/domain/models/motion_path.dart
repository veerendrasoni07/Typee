import 'package:flutter/foundation.dart';
import 'package:typemotion/domain/models/animation_preset.dart';

class MotionPathPoint {
  final double x; // Normalized 0..1
  final double y; // Normalized 0..1
  final double handleInDx;
  final double handleInDy;
  final double handleOutDx;
  final double handleOutDy;

  const MotionPathPoint({
    required this.x,
    required this.y,
    this.handleInDx = 0.0,
    this.handleInDy = 0.0,
    this.handleOutDx = 0.0,
    this.handleOutDy = 0.0,
  });

  MotionPathPoint copyWith({
    double? x,
    double? y,
    double? handleInDx,
    double? handleInDy,
    double? handleOutDx,
    double? handleOutDy,
  }) {
    return MotionPathPoint(
      x: (x ?? this.x).clamp(-0.5, 1.5),
      y: (y ?? this.y).clamp(-0.5, 1.5),
      handleInDx: handleInDx ?? this.handleInDx,
      handleInDy: handleInDy ?? this.handleInDy,
      handleOutDx: handleOutDx ?? this.handleOutDx,
      handleOutDy: handleOutDy ?? this.handleOutDy,
    );
  }

  Map<String, dynamic> toJson() => {
        'x': x,
        'y': y,
        'handleInDx': handleInDx,
        'handleInDy': handleInDy,
        'handleOutDx': handleOutDx,
        'handleOutDy': handleOutDy,
      };

  factory MotionPathPoint.fromJson(Map<String, dynamic> json) {
    return MotionPathPoint(
      x: (json['x'] as num?)?.toDouble() ?? 0.5,
      y: (json['y'] as num?)?.toDouble() ?? 0.5,
      handleInDx: (json['handleInDx'] as num?)?.toDouble() ?? 0.0,
      handleInDy: (json['handleInDy'] as num?)?.toDouble() ?? 0.0,
      handleOutDx: (json['handleOutDx'] as num?)?.toDouble() ?? 0.0,
      handleOutDy: (json['handleOutDy'] as num?)?.toDouble() ?? 0.0,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is MotionPathPoint &&
        other.x == x &&
        other.y == y &&
        other.handleInDx == handleInDx &&
        other.handleInDy == handleInDy &&
        other.handleOutDx == handleOutDx &&
        other.handleOutDy == handleOutDy;
  }

  @override
  int get hashCode =>
      Object.hash(x, y, handleInDx, handleInDy, handleOutDx, handleOutDy);
}

class MotionPathConfig {
  final bool enabled;
  final List<MotionPathPoint> points;
  final bool closed;
  final bool orientToPath;
  final double startTimeSec;
  final double endTimeSec;
  final EasingType easing;

  const MotionPathConfig({
    this.enabled = false,
    this.points = const [
      MotionPathPoint(x: 0.2, y: 0.65, handleOutDx: 0.12, handleOutDy: -0.25),
      MotionPathPoint(x: 0.8, y: 0.35, handleInDx: -0.12, handleInDy: -0.25),
    ],
    this.closed = false,
    this.orientToPath = false,
    this.startTimeSec = 0.0,
    this.endTimeSec = 3.0,
    this.easing = EasingType.easeInOut,
  });

  MotionPathConfig copyWith({
    bool? enabled,
    List<MotionPathPoint>? points,
    bool? closed,
    bool? orientToPath,
    double? startTimeSec,
    double? endTimeSec,
    EasingType? easing,
  }) {
    return MotionPathConfig(
      enabled: enabled ?? this.enabled,
      points: points ?? this.points,
      closed: closed ?? this.closed,
      orientToPath: orientToPath ?? this.orientToPath,
      startTimeSec: (startTimeSec ?? this.startTimeSec).clamp(0.0, 60.0),
      endTimeSec: (endTimeSec ?? this.endTimeSec).clamp(0.1, 60.0),
      easing: easing ?? this.easing,
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'points': points.map((e) => e.toJson()).toList(),
        'closed': closed,
        'orientToPath': orientToPath,
        'startTimeSec': startTimeSec,
        'endTimeSec': endTimeSec,
        'easing': easing.name,
      };

  factory MotionPathConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const MotionPathConfig();
    final rawPts = json['points'];
    final pts = <MotionPathPoint>[];
    if (rawPts is List) {
      for (final p in rawPts) {
        if (p is Map) {
          pts.add(MotionPathPoint.fromJson(Map<String, dynamic>.from(p)));
        }
      }
    }
    return MotionPathConfig(
      enabled: (json['enabled'] as bool?) ?? false,
      points: pts.length >= 2 ? pts : const MotionPathConfig().points,
      closed: (json['closed'] as bool?) ?? false,
      orientToPath: (json['orientToPath'] as bool?) ?? false,
      startTimeSec: (json['startTimeSec'] as num?)?.toDouble() ?? 0.0,
      endTimeSec: (json['endTimeSec'] as num?)?.toDouble() ?? 3.0,
      easing: EasingType.fromName(json['easing'] as String?),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is MotionPathConfig &&
        other.enabled == enabled &&
        listEquals(other.points, points) &&
        other.closed == closed &&
        other.orientToPath == orientToPath &&
        other.startTimeSec == startTimeSec &&
        other.endTimeSec == endTimeSec &&
        other.easing == easing;
  }

  @override
  int get hashCode => Object.hash(
        enabled,
        Object.hashAll(points),
        closed,
        orientToPath,
        startTimeSec,
        endTimeSec,
        easing,
      );
}
