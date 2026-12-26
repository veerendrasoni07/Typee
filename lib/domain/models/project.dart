import 'package:flutter/foundation.dart';
import 'package:typemotion/core/constants/app_constants.dart';
import 'package:typemotion/core/constants/canvas_presets.dart';
import 'package:typemotion/domain/models/animation_preset.dart';
import 'package:typemotion/domain/models/background_config.dart';
import 'package:typemotion/domain/models/text_layer.dart';
import 'package:typemotion/domain/models/timing_config.dart';

class Project {
  final int schemaVersion;
  final String id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int width;
  final int height;
  final List<TextLayer> layers;
  final AnimationConfig animation;
  final BackgroundConfig background;
  final TimingConfig timing;
  final String? templateId;

  const Project({
    this.schemaVersion = AppConstants.currentProjectSchemaVersion,
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    required this.width,
    required this.height,
    required this.layers,
    required this.animation,
    required this.background,
    required this.timing,
    this.templateId,
  });

  TextLayer get primaryLayer =>
      layers.isNotEmpty ? layers.first : const TextLayer(id: 'layer_1');

  double get aspectRatio => width / height;

  String get dimensionsLabel => '$width × $height';

  Project copyWith({
    int? schemaVersion,
    String? id,
    String? name,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? width,
    int? height,
    List<TextLayer>? layers,
    AnimationConfig? animation,
    BackgroundConfig? background,
    TimingConfig? timing,
    String? templateId,
  }) {
    return Project(
      schemaVersion: schemaVersion ?? this.schemaVersion,
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      width: width ?? this.width,
      height: height ?? this.height,
      layers: layers ?? this.layers,
      animation: animation ?? this.animation,
      background: background ?? this.background,
      timing: timing ?? this.timing,
      templateId: templateId ?? this.templateId,
    );
  }

  /// Updates the primary text layer cleanly.
  Project withPrimaryLayer(TextLayer updated) {
    final nextLayers = layers.isEmpty
        ? [updated]
        : [updated, ...layers.skip(1)];
    return copyWith(layers: nextLayers);
  }

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'id': id,
        'name': name,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'width': width,
        'height': height,
        'layers': layers.map((e) => e.toJson()).toList(),
        'animation': animation.toJson(),
        'background': background.toJson(),
        'timing': timing.toJson(),
        'templateId': templateId,
      };

  /// Migrates older schema versions forward safely.
  static Map<String, dynamic> migrateJson(Map<String, dynamic> raw) {
    final version = (raw['schemaVersion'] as num?)?.toInt() ?? 0;
    final migrated = Map<String, dynamic>.from(raw);
    if (version < 1) {
      migrated['schemaVersion'] = 1;
      if (migrated['layers'] == null && migrated['textLayer'] != null) {
        migrated['layers'] = [migrated['textLayer']];
      }
    }
    return migrated;
  }

  factory Project.fromJson(Map<String, dynamic> rawJson) {
    final json = migrateJson(rawJson);
    final now = DateTime.now();

    final rawW = (json['width'] as num?)?.toInt() ?? 1080;
    final rawH = (json['height'] as num?)?.toInt() ?? 1920;
    final validDimError = CanvasPresets.validateDimensions(rawW, rawH);
    final safeW = validDimError == null ? rawW : 1080;
    final safeH = validDimError == null ? rawH : 1920;

    final rawLayers = json['layers'];
    final parsedLayers = <TextLayer>[];
    if (rawLayers is List) {
      for (final item in rawLayers) {
        if (item is Map<String, dynamic>) {
          parsedLayers.add(TextLayer.fromJson(item));
        } else if (item is Map) {
          parsedLayers.add(
            TextLayer.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }
    if (parsedLayers.isEmpty) {
      parsedLayers.add(const TextLayer(id: 'layer_1'));
    }

    DateTime parseDate(dynamic v) {
      if (v is String) {
        return DateTime.tryParse(v) ?? now;
      }
      return now;
    }

    return Project(
      schemaVersion: (json['schemaVersion'] as num?)?.toInt() ??
          AppConstants.currentProjectSchemaVersion,
      id: (json['id'] as String?)?.trim().isNotEmpty == true
          ? json['id'] as String
          : 'recovered_${now.millisecondsSinceEpoch}',
      name: (json['name'] as String?)?.trim().isNotEmpty == true
          ? json['name'] as String
          : 'Untitled Composition',
      createdAt: parseDate(json['createdAt']),
      updatedAt: parseDate(json['updatedAt']),
      width: safeW,
      height: safeH,
      layers: parsedLayers,
      animation: AnimationConfig.fromJson(
        json['animation'] is Map
            ? Map<String, dynamic>.from(json['animation'] as Map)
            : null,
      ),
      background: BackgroundConfig.fromJson(
        json['background'] is Map
            ? Map<String, dynamic>.from(json['background'] as Map)
            : null,
      ),
      timing: TimingConfig.fromJson(
        json['timing'] is Map
            ? Map<String, dynamic>.from(json['timing'] as Map)
            : null,
      ),
      templateId: json['templateId'] as String?,
    );
  }

  /// Structural equality ignoring updatedAt so undo/redo compares content cleanly.
  bool contentEquals(Project other) {
    return id == other.id &&
        name == other.name &&
        width == other.width &&
        height == other.height &&
        listEquals(layers, other.layers) &&
        animation == other.animation &&
        background == other.background &&
        timing == other.timing;
  }
}
