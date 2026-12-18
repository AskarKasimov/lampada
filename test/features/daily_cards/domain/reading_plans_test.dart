import 'package:flutter_test/flutter_test.dart';
import 'package:lampada/features/daily_cards/domain/course_calendar.dart';
import 'package:lampada/features/daily_cards/domain/entities/reading_plan.dart';
import 'package:lampada/features/daily_cards/domain/reading_plans.dart';

void main() {
  test('«Основы веры» остаются первым планом из 365 тем', () {
    expect(readingPlans.first, basicsPlan);
    expect(basicsPlan.id, basicsPlanId);
    expect(basicsPlan.topicCount, courseTopicCount);
    expect(basicsPlan.isBook, isFalse);
  });

  test('«Закон Божий» разбит на пять планов по частям книги', () {
    expect(zakonBozhijPlans.map((plan) => plan.title), [
      'Закон Божий. Предварительные понятия',
      'Закон Божий. Молитвы',
      'Закон Божий. Священная история Ветхого и Нового Завета',
      'Закон Божий. О вере и жизни христианской',
      'Закон Божий. О богослужении православной церкви',
    ]);
    expect(zakonBozhijPlans.map((plan) => plan.topicCount), [
      19,
      23,
      174,
      42,
      33,
    ]);
    expect(readingPlans.skip(1), zakonBozhijPlans);
    expect(zakonBozhijPlans.every((plan) => plan.isBook), isTrue);
  });

  test('главы планов идут страницами книги подряд', () {
    final pages = [for (final plan in zakonBozhijPlans) ...plan.bookPages];
    // Азбука картинками (43) и ссылка на таблицу чисел (44) — не текст.
    expect(pages, [
      for (var page = 1; page <= 293; page++)
        if (page != 43 && page != 44) page,
    ]);
    for (final plan in zakonBozhijPlans) {
      expect(plan.bookPages, hasLength(plan.topicCount));
    }
    expect(zakonBozhijPlans[1].topicTitles.first, 'Краткие молитвы');
    expect(zakonBozhijPlans[1].bookPages.first, 20);
  });

  test('id планов стабильны и уникальны: по ним хранится прогресс', () {
    expect(zakonBozhijPlans.map((plan) => plan.id), [
      'zakon-bozhij-1',
      'zakon-bozhij-2',
      'zakon-bozhij-3',
      'zakon-bozhij-4',
      'zakon-bozhij-5',
    ]);
    expect(readingPlans.map((plan) => plan.id).toSet(), hasLength(6));
    expect(readingPlanById('zakon-bozhij-3'), zakonBozhijPlans[2]);
    expect(readingPlanById('нет такого'), isNull);
  });

  test('id карточки темы: у курса прежний, номер читается обратно', () {
    // Закладки курса завязаны на `basics-topic-N`: формат менять нельзя.
    expect(basicsPlan.topicCardId(7), 'basics-topic-7');
    expect(zakonBozhijPlans[1].topicCardId(3), 'zakon-bozhij-2-topic-3');
    expect(planTopicNumberOf('basics-topic-7'), 7);
    expect(planTopicNumberOf('zakon-bozhij-2-topic-3'), 3);
    expect(planTopicNumberOf('мусор'), 1);
  });

  test('номер темы прижимается к границам плана', () {
    final plan = zakonBozhijPlans.first;
    expect(plan.normalizeTopic(0), 1);
    expect(plan.normalizeTopic(5), 5);
    expect(plan.normalizeTopic(100), 19);
  });
}
