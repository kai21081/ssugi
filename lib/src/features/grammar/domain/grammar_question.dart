enum GrammarCategory {
  spelling('헷갈리는 맞춤법', '되/돼, 안/않, 맞히다/맞추다'),
  particle('조사', '을/를, 이/가, 로/으로'),
  honorific('높임말', '드리다, 주무시다, 께서'),
  tense('시제', '지난 일, 앞으로 할 일');

  const GrammarCategory(this.label, this.description);

  final String label;
  final String description;
}

/// A fill-in-the-blank question. [prompt] marks the blank with `___`.
class GrammarQuestion {
  const GrammarQuestion({
    required this.category,
    required this.prompt,
    required this.answer,
    required this.wrongChoices,
    required this.explanation,
  });

  final GrammarCategory category;
  final String prompt;
  final String answer;
  final List<String> wrongChoices;
  final String explanation;

  String get completed => prompt.replaceFirst('___', answer);
}
