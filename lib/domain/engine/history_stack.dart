class HistoryStack<T> {
  final List<T> _undoStack;
  final List<T> _redoStack;
  final T _current;
  final int maxDepth;
  final bool Function(T a, T b)? equals;

  HistoryStack._({
    required this._undoStack,
    required this._redoStack,
    required this._current,
    required this.maxDepth,
    this.equals,
  });

  factory HistoryStack.initial(
    T initialState, {
    int maxDepth = 40,
    bool Function(T a, T b)? equals,
  }) {
    return HistoryStack._(
      undoStack: const [],
      redoStack: const [],
      current: initialState,
      maxDepth: maxDepth,
      equals: equals,
    );
  }

  T get current => _current;
  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;
  int get undoCount => _undoStack.length;
  int get redoCount => _redoStack.length;

  bool _isSame(T a, T b) => equals != null ? equals!(a, b) : a == b;

  HistoryStack<T> push(T nextState) {
    if (_isSame(_current, nextState)) return this;
    final nextUndo = List<T>.from(_undoStack)..add(_current);
    if (nextUndo.length > maxDepth) {
      nextUndo.removeAt(0);
    }
    return HistoryStack._(
      undoStack: nextUndo,
      redoStack: const [],
      current: nextState,
      maxDepth: maxDepth,
      equals: equals,
    );
  }

  /// Replaces current state without adding an undo entry (used during live slider drags).
  HistoryStack<T> replaceCurrent(T nextState) {
    return HistoryStack._(
      undoStack: _undoStack,
      redoStack: _redoStack,
      current: nextState,
      maxDepth: maxDepth,
      equals: equals,
    );
  }

  /// Commits a change from a pre-drag baseline onto the undo stack.
  HistoryStack<T> commitFromBaseline(T baseline, T finalState) {
    if (_isSame(baseline, finalState)) return this;
    final nextUndo = List<T>.from(_undoStack)..add(baseline);
    if (nextUndo.length > maxDepth) {
      nextUndo.removeAt(0);
    }
    return HistoryStack._(
      undoStack: nextUndo,
      redoStack: const [],
      current: finalState,
      maxDepth: maxDepth,
      equals: equals,
    );
  }

  HistoryStack<T> undo() {
    if (!canUndo) return this;
    final nextUndo = List<T>.from(_undoStack);
    final previous = nextUndo.removeLast();
    final nextRedo = List<T>.from(_redoStack)..add(_current);
    return HistoryStack._(
      undoStack: nextUndo,
      redoStack: nextRedo,
      current: previous,
      maxDepth: maxDepth,
      equals: equals,
    );
  }

  HistoryStack<T> redo() {
    if (!canRedo) return this;
    final nextRedo = List<T>.from(_redoStack);
    final restored = nextRedo.removeLast();
    final nextUndo = List<T>.from(_undoStack)..add(_current);
    return HistoryStack._(
      undoStack: nextUndo,
      redoStack: nextRedo,
      current: restored,
      maxDepth: maxDepth,
      equals: equals,
    );
  }
}
