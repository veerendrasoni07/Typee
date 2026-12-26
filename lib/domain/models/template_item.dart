import 'package:typemotion/domain/models/animation_preset.dart';
import 'package:typemotion/domain/models/background_config.dart';
import 'package:typemotion/domain/models/composition_layer.dart';
import 'package:typemotion/domain/models/text_layer.dart';
import 'package:typemotion/domain/models/timing_config.dart';

enum TemplateCategory {
  minimal('Minimal'),
  cinematic('Cinematic'),
  business('Business'),
  motivational('Motivational'),
  socialMedia('Social Media'),
  luxury('Luxury'),
  typographyArt('Typography Art');

  final String label;
  const TemplateCategory(this.label);
}

class TemplateItem {
  final String id;
  final String name;
  final String subtitle;
  final TemplateCategory category;
  final int width;
  final int height;
  final TextLayer textLayer;
  final AnimationConfig animation;
  final BackgroundConfig background;
  final TimingConfig timing;
  final List<CompositionLayer> extraNodes;

  const TemplateItem({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.category,
    required this.width,
    required this.height,
    required this.textLayer,
    required this.animation,
    required this.background,
    required this.timing,
    this.extraNodes = const [],
  });
}
