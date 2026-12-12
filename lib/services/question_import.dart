/// Belgeden (PPTX) Soraglar'a alınacak soruların inceleme listesi. Henüz hiçbir şey kaydedilmedi.
library;

enum QuestionImportProblem { notPptx, unreadable, noQuestions }

class QuestionImportItem {
  const QuestionImportItem({required this.section, required this.text, required this.exists});

  /// Slayt başlığı (etiket olur); boş olabilir.
  final String section;
  final String text;

  /// Kütüphanede aynı metinli soru var: önizlemede seçilmemiş gelir.
  final bool exists;
}

class QuestionImport {
  const QuestionImport({required this.groupName, this.items = const [], this.problem});

  /// Önerilen grup adı: sunumun başlığı, yoksa dosya adı.
  final String groupName;
  final List<QuestionImportItem> items;
  final QuestionImportProblem? problem;
}
