/// What kind of problem an issue is. Values match the API's `IssueCategory`
/// (`SAFETY`, `EQUIPMENT`, `ACCESS`, `CUSTOMER`, `OTHER`).
enum IssueCategory {
  safety('SAFETY', 'Safety'),
  equipment('EQUIPMENT', 'Equipment'),
  access('ACCESS', 'Access'),
  customer('CUSTOMER', 'Customer'),
  other('OTHER', 'Other');

  const IssueCategory(this.json, this.label);

  /// The value the API sends and expects, e.g. `EQUIPMENT`.
  final String json;

  /// Text shown in the UI, e.g. `Equipment`.
  final String label;

  static IssueCategory fromJson(String value) =>
      values.firstWhere((c) => c.json == value);

  String toJson() => json;
}
