import 'course_topic_titles.dart';
import 'entities/reading_plan.dart';
import 'zakon_bozhij_contents.dart';

const basicsPlanId = 'basics';

/// Личный курс «Основы веры»: 365 тем со страниц дня Азбуки.
const basicsPlan = ReadingPlan(
  id: basicsPlanId,
  title: 'Основы веры',
  shortTitle: 'Основы веры',
  unit: 'Тема',
  topicTitles: courseTopicTitles,
);

/// «Закон Божий» прот. Серафима Слободского: по плану на каждую часть
/// книги. Книга целиком — почти три сотни глав, а часть читается за
/// обозримое время и сама по себе законченна. Глава книги — тема плана.
final zakonBozhijPlans = List<ReadingPlan>.unmodifiable([
  for (final (index, part) in zakonBozhijParts.indexed)
    ReadingPlan(
      id: 'zakon-bozhij-${index + 1}',
      title: 'Закон Божий. ${part.title}',
      shortTitle: 'Закон Божий',
      tileTitle: part.title,
      unit: 'Глава',
      topicTitles: List.unmodifiable([
        for (final chapter in part.chapters) chapter.title,
      ]),
      bookPages: List.unmodifiable([
        for (final chapter in part.chapters) chapter.page,
      ]),
    ),
]);

/// Планы в порядке раздела «Планы» на главной.
final readingPlans = List<ReadingPlan>.unmodifiable([
  basicsPlan,
  ...zakonBozhijPlans,
]);

ReadingPlan? readingPlanById(String id) {
  for (final plan in readingPlans) {
    if (plan.id == id) return plan;
  }
  return null;
}
