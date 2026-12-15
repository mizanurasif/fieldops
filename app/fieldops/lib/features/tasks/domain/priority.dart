/// How urgent a task is. Values match the API's `Priority`
/// (`LOW`, `MEDIUM`, `HIGH`, `URGENT`).
enum Priority {
  low('LOW', 'Low'),
  medium('MEDIUM', 'Medium'),
  high('HIGH', 'High'),
  urgent('URGENT', 'Urgent');

  const Priority(this.json, this.label);

  /// The value the API sends and expects, e.g. `URGENT`.
  final String json;

  /// Text shown in the UI, e.g. `Urgent`.
  final String label;

  static Priority fromJson(String value) =>
      values.firstWhere((p) => p.json == value);

  String toJson() => json;
}
