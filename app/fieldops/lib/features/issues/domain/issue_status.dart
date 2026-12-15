/// Where an issue is in its lifecycle. Values match the API's `IssueStatus`
/// (`OPEN`, `ACKNOWLEDGED`, `RESOLVED`).
enum IssueStatus {
  open('OPEN', 'Open'),
  acknowledged('ACKNOWLEDGED', 'Acknowledged'),
  resolved('RESOLVED', 'Resolved');

  const IssueStatus(this.json, this.label);

  /// The value the API sends and expects, e.g. `OPEN`.
  final String json;

  /// Text shown in the UI, e.g. `Open`.
  final String label;

  static IssueStatus fromJson(String value) =>
      values.firstWhere((s) => s.json == value);

  String toJson() => json;
}
