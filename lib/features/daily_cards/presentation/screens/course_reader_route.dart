import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/analytics/analytics_event.dart';
import '../../../../core/analytics/analytics_provider.dart';
import '../../../../core/navigation/bottom_up_modal_route.dart';
import '../../../../core/result/result.dart';
import '../../../shell/presentation/services/after_reading_prompts.dart';
import '../../domain/entities/day_card.dart';
import '../../domain/entities/reading_plan.dart';
import '../../domain/reading_plans.dart';
import '../providers/providers.dart';
import 'course_reader_screen.dart';

/// Вход в читалку курса «Основы веры» из списка планов.
Future<void> openCourseReader(
  BuildContext context,
  WidgetRef ref, {
  OpenSource source = OpenSource.tile,
}) => openPlanReader(context, ref, basicsPlan, source: source);

/// Вход в читалку плана чтения из списка планов. [onReaderOpening]
/// вызывается, когда тема загружена и читалка вот-вот откроется.
Future<void> openPlanReader(
  BuildContext context,
  WidgetRef ref,
  ReadingPlan plan, {
  OpenSource source = OpenSource.tile,
  VoidCallback? onReaderOpening,
}) async {
  final isCourse = plan.id == basicsPlanId;
  DayCard? currentTopic;
  Object? loadError;
  try {
    // Тему курса главная уже загрузила. Главу книги грузим только сейчас:
    // плитке плана хватает оглавления.
    currentTopic = isCourse
        ? await ref.read(courseTopicProvider.future)
        : await ref.read(
            planTopicByNumberProvider((
              planId: plan.id,
              topic: await ref.read(planTopicNumberProvider(plan.id).future),
            )).future,
          );
  } on Object catch (error) {
    currentTopic = null;
    loadError = error;
  }
  if (!context.mounted) return;
  if (currentTopic == null) {
    if (!isCourse) {
      // Без этого события сбой на главной не виден: читалка не открылась.
      ref
          .read(analyticsProvider)
          .log(
            AnalyticsEvent.contentLoadFailed(
              content: LoadedContent.planChapter,
              kind: failureKindOf(loadError),
              plan: plan.id,
            ),
          );
    }
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(
          isCourse
              ? 'Не удалось загрузить место чтения'
              : 'Не удалось загрузить главу. Проверьте интернет',
        ),
      ),
    );
    return;
  }
  final number = planTopicNumberOf(currentTopic.id);
  final pageResult = await ref.read(getPlanPageProvider(plan.id))(number);
  if (!context.mounted) return;
  if (pageResult case Failure()) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(content: Text('Не удалось загрузить место чтения')),
    );
    return;
  }
  final page = (pageResult as Success<int?>).value ?? 0;
  bool firstTime;
  try {
    firstTime = !await ref.read(hasStartedPlanProvider(plan.id).future);
  } on Object {
    firstTime = false;
  }
  ref
      .read(analyticsProvider)
      .log(
        isCourse
            ? AnalyticsEvent.courseOpened(
                source: source,
                topic: number,
                firstTime: firstTime,
              )
            : AnalyticsEvent.readingPlanOpened(
                plan: plan.id,
                source: source,
                topic: number,
                firstTime: firstTime,
              ),
      );
  // Только явный вход в читалку создаёт активный план и первую позицию.
  final started = await ref.read(savePlanTopicProvider(plan.id))(
    number,
    page: page,
  );
  if (!context.mounted) return;
  if (started case Failure()) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(content: Text('Не удалось сохранить место чтения')),
    );
    return;
  }
  if (isCourse) ref.invalidate(hasStartedCourseProvider);
  ref.invalidate(hasStartedPlanProvider(plan.id));
  onReaderOpening?.call();
  // Модальная анимация не убирает навбар: этот Navigator принадлежит вкладке.
  await Navigator.of(context).push(
    BottomUpModalRoute<void>(
      builder: (_) => CourseReaderScreen(
        currentTopic: currentTopic!,
        initialPage: page,
        plan: plan,
      ),
    ),
  );
  if (!context.mounted) return;
  await askAfterReading(context, ReminderPromptTrigger.course);
}
