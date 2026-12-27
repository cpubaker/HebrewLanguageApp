import '../models/lesson_exercise.dart';

/// Goes through the tasks in order. A task answered wrong comes back once,
/// after all the others.
class LessonExerciseSession {
  LessonExerciseSession(this.tasks)
    : assert(tasks.isNotEmpty),
      _queue = List<LessonExercise>.of(tasks);

  final List<LessonExercise> tasks;
  final List<LessonExercise> _queue;

  int _index = 0;
  bool _answered = false;
  int _firstTryCorrect = 0;

  int get total => tasks.length;

  int get position => _index;

  int get queueLength => _queue.length;

  int get firstTryCorrect => _firstTryCorrect;

  bool get isAnswered => _answered;

  bool get isFinished => _index >= _queue.length;

  bool get isRetry => _index >= tasks.length;

  LessonExercise get current => _queue[_index];

  void submit({required bool isCorrect}) {
    if (_answered || isFinished) {
      return;
    }

    _answered = true;
    if (isRetry) {
      return;
    }
    if (isCorrect) {
      _firstTryCorrect += 1;
    } else {
      _queue.add(current);
    }
  }

  void next() {
    if (!_answered) {
      return;
    }

    _answered = false;
    _index += 1;
  }
}
