import 'package:flutter/foundation.dart';
import 'package:typemotion/core/constants/app_constants.dart';
import 'package:typemotion/core/constants/canvas_presets.dart';
import 'package:typemotion/domain/models/animation_preset.dart';
import 'package:typemotion/domain/models/background_config.dart';
import 'package:typemotion/domain/models/composition_layer.dart';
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
  final List<CompositionLayer> nodes;
  final AnimationConfig animation;
  final BackgroundConfig background;
  final TimingConfig timing;
  final String? templateId;
  final bool gridEnabled;
  final bool snapToGrid;

  Project({
    this.schemaVersion = AppConstants.currentProjectSchemaVersion,
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    required this.width,
    required this.height,
    List<CompositionLayer>? nodes,
    List<TextLayer> layers = const [],
    this.animation = const AnimationConfig(),
    this.background = const BackgroundConfig(),
    this.timing = const TimingConfig(),
    this.templateId,
    this.gridEnabled = false,
    this.snapToGrid = true,
  }) : nodes = _resolveInitialNodes(nodes, layers, animation, timing);

  static List<CompositionLayer> _resolveInitialNodes(
    List<CompositionLayer>? nodes,
    List<TextLayer> layers,
    AnimationConfig animation,
    TimingConfig timing,
  ) {
    if (nodes != null && nodes.isNotEmpty) {
      return List<CompositionLayer>.unmodifiable(nodes);
    }
    if (layers.isNotEmpty) {
      return List<CompositionLayer>.unmodifiable([
        for (int i = 0; i < layers.length; i++)
          CompositionLayer.fromTextLayer(
            layers[i],
            zIndex: i,
            animation: animation,
            startTimeSec: 0.0,
            endTimeSec: timing.totalDurationSec,
            entranceDurationSec: timing.entranceDurationSec,
            exitDurationSec: timing.exitDurationSec,
            delaySec: timing.delaySec,
          ),
      ]);
    }
    return const [];
  }

  /// Backward-compatible view of text layers inside [nodes].
  List<TextLayer> get layers => [
        for (final node in nodes)
          if (node.type == LayerType.text && node.textData != null)
            node.textData!,
      ];

  TextLayer get primaryLayer =>
      layers.isNotEmpty ? layers.first : const TextLayer(id: 'layer_1');

  List<CompositionLayer> get sortedNodes {
    final copy = List<CompositionLayer>.from(nodes)
      ..sort((a, b) => a.zIndex.compareTo(b.zIndex));
    return copy;
  }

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
    List<CompositionLayer>? nodes,
    List<TextLayer>? layers,
    AnimationConfig? animation,
    BackgroundConfig? background,
    TimingConfig? timing,
    String? templateId,
    bool? gridEnabled,
    bool? snapToGrid,
  }) {
    List<CompositionLayer> resolvedNodes = nodes ?? this.nodes;

    if (nodes == null && layers != null) {
      // Preserve non-text nodes while updating text nodes from legacy list
      final nonText = this.nodes.where((n) => n.type != LayerType.text).toList();
      final effectiveAnim = animation ?? this.animation;
      final effectiveTiming = timing ?? this.timing;
      final updatedTextNodes = <CompositionLayer>[
        for (int i = 0; i < layers.length; i++)
          CompositionLayer.fromTextLayer(
            layers[i],
            zIndex: i,
            animation: effectiveAnim,
            startTimeSec: 0.0,
            endTimeSec: effectiveTiming.totalDurationSec,
            entranceDurationSec: effectiveTiming.entranceDurationSec,
            exitDurationSec: effectiveTiming.exitDurationSec,
            delaySec: effectiveTiming.delaySec,
          ),
      ];
      resolvedNodes = [...updatedTextNodes, ...nonText];
    } else if (nodes == null && animation != null && this.nodes.isNotEmpty) {
      // Sync global animation shortcut to first layer for v1 callers
      resolvedNodes = [
        this.nodes.first.copyWith(animation: animation),
        ...this.nodes.skip(1),
      ];
    }

    return Project(
      schemaVersion: schemaVersion ?? this.schemaVersion,
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      width: width ?? this.width,
      height: height ?? this.height,
      nodes: resolvedNodes,
      animation: animation ?? this.animation,
      background: background ?? this.background,
      timing: timing ?? this.timing,
      templateId: templateId ?? this.templateId,
      gridEnabled: gridEnabled ?? this.gridEnabled,
      snapToGrid: snapToGrid ?? this.snapToGrid,
    );
  }

  /// Updates the primary text layer cleanly.
  Project withPrimaryLayer(TextLayer updated) {
    final idx = nodes.indexWhere((n) => n.type == LayerType.text);
    if (idx < 0) {
      return copyWith(
        nodes: [
          CompositionLayer.fromTextLayer(
            updated,
            animation: animation,
            endTimeSec: timing.totalDurationSec,
            entranceDurationSec: timing.entranceDurationSec,
            exitDurationSec: timing.exitDurationSec,
            delaySec: timing.delaySec,
          ),
          ...nodes,
        ],
      );
    }
    final nextNodes = List<CompositionLayer>.from(nodes);
    nextNodes[idx] = nextNodes[idx].copyWith(
      textData: updated,
      x: updated.x,
      y: updated.y,
      rotationDeg: updated.rotationDeg,
      opacity: updated.opacity,
    );
    return copyWith(nodes: nextNodes);
  }

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'id': id,
        'name': name,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'width': width,
        'height': height,
        'nodes': nodes.map((e) => e.toJson()).toList(),
        // Keep legacy layers array populated for older diagnostics/readability
        'layers': layers.map((e) => e.toJson()).toList(),
        'animation': animation.toJson(),
        'background': background.toJson(),
        'timing': timing.toJson(),
        'templateId': templateId,
        'gridEnabled': gridEnabled,
        'snapToGrid': snapToGrid,
      };

  /// Migrates v0 and v1 schemas forward to v2 safely.
  static Map<String, dynamic> migrateJson(Map<String, dynamic> raw) {
    final version = (raw['schemaVersion'] as num?)?.toInt() ?? 0;
    final migrated = Map<String, dynamic>.from(raw);
    if (version < 1) {
      migrated['schemaVersion'] = 1;
      if (migrated['layers'] == null && migrated['textLayer'] != null) {
        migrated['layers'] = [migrated['textLayer']];
      }
    }
    if ((migrated['schemaVersion'] as num?)?.toInt() == 1 &&
        migrated['nodes'] == null) {
      migrated['schemaVersion'] = 2;
      final anim = AnimationConfig.fromJson(
        migrated['animation'] is Map
            ? Map<String, dynamic>.from(migrated['animation'] as Map)
            : null,
      );
      final timing = TimingConfig.fromJson(
        migrated['timing'] is Map
            ? Map<String, dynamic>.from(migrated['timing'] as Map)
            : null,
      );
      final rawLayers = migrated['layers'];
      final migratedNodes = <Map<String, dynamic>>[];
      if (rawLayers is List) {
        for (int i = 0; i < rawLayers.length; i++) {
          final item = rawLayers[i];
          if (item is Map) {
            final textLayer =
                TextLayer.fromJson(Map<String, dynamic>.from(item));
            migratedNodes.add(
              CompositionLayer.fromTextLayer(
                textLayer,
                zIndex: i,
                animation: anim,
                startTimeSec: 0.0,
                endTimeSec: timing.totalDurationSec,
                entranceDurationSec: timing.entranceDurationSec,
                exitDurationSec: timing.exitDurationSec,
                delaySec: timing.delaySec,
              ).toJson(),
            );
          }
        }
      }
      migrated['nodes'] = migratedNodes;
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

    final anim = AnimationConfig.fromJson(
      json['animation'] is Map
          ? Map<String, dynamic>.from(json['animation'] as Map)
          : null,
    );
    final timing = TimingConfig.fromJson(
      json['timing'] is Map
          ? Map<String, dynamic>.from(json['timing'] as Map)
          : null,
    );

    final parsedNodes = <CompositionLayer>[];
    final rawNodes = json['nodes'];
    if (rawNodes is List) {
      for (final item in rawNodes) {
        if (item is Map) {
          parsedNodes.add(
            CompositionLayer.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    if (parsedNodes.isEmpty) {
      final rawLayers = json['layers'];
      if (rawLayers is List) {
        for (int i = 0; i < rawLayers.length; i++) {
          final item = rawLayers[i];
          if (item is Map) {
            final tl = TextLayer.fromJson(Map<String, dynamic>.from(item));
            parsedNodes.add(
              CompositionLayer.fromTextLayer(
                tl,
                zIndex: i,
                animation: anim,
                endTimeSec: timing.totalDurationSec,
                entranceDurationSec: timing.entranceDurationSec,
                exitDurationSec: timing.exitDurationSec,
                delaySec: timing.delaySec,
              ),
            );
          }
        }
      }
    }

    if (parsedNodes.isEmpty) {
      parsedNodes.add(
        CompositionLayer.fromTextLayer(
          const TextLayer(id: 'layer_1'),
          animation: anim,
          endTimeSec: timing.totalDurationSec,
          entranceDurationSec: timing.entranceDurationSec,
          exitDurationSec: timing.exitDurationSec,
          delaySec: timing.delaySec,
        ),
      );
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
      nodes: parsedNodes,
      animation: anim,
      background: BackgroundConfig.fromJson(
        json['background'] is Map
            ? Map<String, dynamic>.from(json['background'] as Map)
            : null,
      ),
      timing: timing,
      templateId: json['templateId'] as String?,
      gridEnabled: (json['gridEnabled'] as bool?) ?? false,
      snapToGrid: (json['snapToGrid'] as bool?) ?? true,
    );
  }

  /// Structural equality ignoring updatedAt so undo/redo compares content cleanly.
  bool contentEquals(Project other) {
    return id == other.id &&
        name == other.name &&
        width == other.width &&
        height == other.height &&
        listEquals(nodes, other.nodes) &&
        animation == other.animation &&
        background == other.background &&
        timing == other.timing &&
        gridEnabled == other.gridEnabled &&
        snapToGrid == other.snapToGrid;
  }
}
