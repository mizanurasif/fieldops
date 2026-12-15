/// How serious a reported issue is. Values match the API's `IssueSeverity`
/// (`LOW`, `MEDIUM`, `HIGH`).
enum IssueSeverity {
  low('LOW', 'Low'),
  medium('MEDIUM', 'Medium'),
  high('HIGH', 'High');

  const IssueSeverity(this.json, this.label);

  /// The value the API sends and expects, e.g. `HIGH`.
  final String json;

  /// Text shown in the UI, e.g. `High`.
  final String label;

  static IssueSeverity fromJson(String value) =>
      values.firstWhere((s) => s.json == value);

  String toJson() => json;
}
