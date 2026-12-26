import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typemotion/domain/models/timing_config.dart';

class PlaybackState {
  final bool isPlaying;
  final double currentTimeSec;
  final bool loop;

  const PlaybackState({
    this.isPlaying = false,
    this.currentTimeSec = 1.2,
    this.loop = true,
  });

  PlaybackState copyWith({
    bool? isPlaying,
    double? currentTimeSec,
    bool? loop,
  }) {
    return PlaybackState(
      isPlaying: isPlaying ?? this.isPlaying,
      currentTimeSec: currentTimeSec ?? this.currentTimeSec,
      loop: loop ?? this.loop,
    );
  }
}

final playbackProvider = NotifierProvider<PlaybackNotifier, PlaybackState>(
  PlaybackNotifier.new,
);

class PlaybackNotifier extends Notifier<PlaybackState> {
  @override
  PlaybackState build() => const PlaybackState();

  void resetForProject(TimingConfig timing) {
    final peakHold = (timing.delaySec +
            timing.entranceDurationSec +
            timing.holdDurationSec * 0.35)
        .clamp(0.0, timing.totalDurationSec);
    state = PlaybackState(
      isPlaying: false,
      currentTimeSec: peakHold,
      loop: state.loop,
    );
  }

  void play() {
    state = state.copyWith(isPlaying: true);
  }

  void pause() {
    state = state.copyWith(isPlaying: false);
  }

  void togglePlayPause(double totalDurationSec) {
    if (state.isPlaying) {
      pause();
    } else {
      if (state.currentTimeSec >= totalDurationSec - 0.02) {
        state = state.copyWith(currentTimeSec: 0.0, isPlaying: true);
      } else {
        play();
      }
    }
  }

  void restart() {
    state = state.copyWith(currentTimeSec: 0.0, isPlaying: true);
  }

  void seek(double timeSec, double totalDurationSec) {
    state = state.copyWith(
      currentTimeSec: timeSec.clamp(0.0, totalDurationSec),
    );
  }

  void stepFrames(int deltaFrames, int fps, double totalDurationSec) {
    final step = deltaFrames / fps.clamp(1, 120);
    state = state.copyWith(
      isPlaying: false,
      currentTimeSec: (state.currentTimeSec + step).clamp(0.0, totalDurationSec),
    );
  }

  void tick(double dtSec, double totalDurationSec) {
    if (!state.isPlaying) return;
    double next = state.currentTimeSec + dtSec;
    if (next >= totalDurationSec) {
      if (state.loop) {
        next = 0.0;
      } else {
        state = state.copyWith(
          currentTimeSec: totalDurationSec,
          isPlaying: false,
        );
        return;
      }
    }
    state = state.copyWith(currentTimeSec: next);
  }

  void toggleLoop() {
    state = state.copyWith(loop: !state.loop);
  }
}
