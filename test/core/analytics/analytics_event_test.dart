import 'package:flutter_test/flutter_test.dart';
import 'package:lampada/core/analytics/analytics_event.dart';

void main() {
  test('значения перечислений уходят в snake_case', () {
    final event = AnalyticsEvent.bibleChapterOpened(
      book: 'Jn',
      chapter: 1,
      source: BibleOpenSource.dailyReading,
    );

    expect(event.name, 'bible_chapter_opened');
    expect(event.params, {
      'book': 'Jn',
      'chapter': 1,
      'source': 'daily_reading',
    });
  });

  test('необязательные параметры без значения не отправляются', () {
    final event = AnalyticsEvent.reminderPromptAnswered(
      choice: ReminderPromptChoice.later,
    );

    expect(event.params, {'choice': 'later'});
  });

  test('уход в фон передаёт экран, вкладку и страницу', () {
    final event = AnalyticsEvent.appBackgrounded(
      screen: AppScreen.courseReader,
      tab: AnalyticsTab.home,
      page: 3,
      pagesTotal: 12,
    );

    expect(event.name, 'app_backgrounded');
    expect(event.params, {
      'screen': 'course_reader',
      'tab': 'home',
      'page': 3,
      'pages_total': 12,
    });
    expect(
      AnalyticsEvent.appBackgrounded(
        screen: AppScreen.profile,
        tab: AnalyticsTab.profile,
      ).params,
      {'screen': 'profile', 'tab': 'profile'},
    );
  });

  test('события планов чтения передают план в snake_case', () {
    final opened = AnalyticsEvent.readingPlanOpened(
      plan: 'zakon-bozhij-2',
      source: OpenSource.tile,
      topic: 3,
      firstTime: true,
    );
    final completed = AnalyticsEvent.readingPlanTopicCompleted(
      plan: 'zakon-bozhij-2',
      topic: 3,
      topicsCompleted: 5,
    );

    expect(opened.name, 'reading_plan_opened');
    expect(opened.params, {
      'plan': 'zakon_bozhij_2',
      'source': 'tile',
      'topic': 3,
      'first_time': true,
    });
    expect(completed.name, 'reading_plan_topic_completed');
    expect(completed.params, {
      'plan': 'zakon_bozhij_2',
      'topic': 3,
      'topics_completed': 5,
    });
    expect(AnalyticsEvent.readingPlanFinished('zakon-bozhij-2').params, {
      'plan': 'zakon_bozhij_2',
    });
  });

  test('имена всех событий в snake_case', () {
    final samples = [
      AnalyticsEvent.onboardingStepViewed(OnboardingStep.reader),
      AnalyticsEvent.onboardingCompleted(),
      AnalyticsEvent.notificationOpened(
        section: AnalyticsSection.story,
        slot: ReminderSlot.afterWisdom,
        coldStart: true,
      ),
      AnalyticsEvent.contentLoadFailed(
        content: LoadedContent.bibleChapter,
        kind: 'network',
      ),
    ];

    for (final event in samples) {
      expect(event.name, matches(RegExp(r'^[a-z]+(_[a-z]+)*$')));
      for (final value in event.params.values.whereType<String>()) {
        expect(value, matches(RegExp(r'^[a-z0-9]+(_[a-z0-9]+)*$')));
      }
    }
  });
}
