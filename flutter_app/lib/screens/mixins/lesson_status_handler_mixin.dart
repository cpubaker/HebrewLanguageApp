import 'package:material_ui/material_ui.dart';

import '../../models/guide_lesson_status.dart';
import '../../models/learning_bundle.dart';
import '../../services/lesson_status_updates.dart';

mixin LessonStatusHandlerMixin<T extends StatefulWidget> on State<T> {
  late Map<String, GuideLessonStatus> _lessonStatuses;
  late Map<String, GuideLessonStatus> _lastWidgetStatuses;

  Map<String, GuideLessonStatus> get widgetLessonStatuses;
  LessonStatusChangeHandler get widgetOnStatusChanged;

  Map<String, GuideLessonStatus> get lessonStatuses => _lessonStatuses;

  @override
  void initState() {
    super.initState();
    _lastWidgetStatuses = widgetLessonStatuses;
    _lessonStatuses = Map<String, GuideLessonStatus>.from(widgetLessonStatuses);
  }

  @override
  void didUpdateWidget(covariant T oldWidget) {
    super.didUpdateWidget(oldWidget);
    final current = widgetLessonStatuses;
    if (!identical(_lastWidgetStatuses, current)) {
      _lastWidgetStatuses = current;
      _lessonStatuses = Map<String, GuideLessonStatus>.from(current);
    }
  }

  GuideLessonStatus statusFor(LessonEntry lesson) {
    return _lessonStatuses[lesson.progressKey] ?? GuideLessonStatus.unread;
  }

  Future<bool> handleLessonStatusSelected(
    LessonEntry lesson,
    GuideLessonStatus status,
  ) {
    return handleLessonStatusChange(lesson.progressKey, status);
  }

  /// Applies [status] to the list right away, saves it, and rolls the list
  /// back if saving fails. Detail screens report their changes through
  /// this too, so the list is current when the user comes back.
  Future<bool> handleLessonStatusChange(
    String lessonKey,
    GuideLessonStatus status,
  ) async {
    final previousStatus = _lessonStatuses[lessonKey];
    setState(() {
      _lessonStatuses = applyLessonStatus(
        _lessonStatuses,
        lessonKey: lessonKey,
        status: status,
      );
    });

    final saved = await widgetOnStatusChanged(lessonKey, status);
    if (!saved && mounted) {
      setState(() {
        _lessonStatuses = restoreLessonStatus(
          _lessonStatuses,
          lessonKey: lessonKey,
          previousStatus: previousStatus,
        );
      });
    }
    return saved;
  }
}
