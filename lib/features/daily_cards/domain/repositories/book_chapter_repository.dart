import '../../../../core/result/result.dart';

/// Текст глав книги, по которой идёт план чтения.
abstract interface class BookChapterRepository {
  /// Текст главы со страницы [page] книги, абзацы разделены пустой строкой.
  Future<Result<String>> chapterText(int page, {bool forceRefresh = false});
}
