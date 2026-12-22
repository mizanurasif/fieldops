/// What a user is allowed to do. Values match the API's `Role`
/// (`MANAGER`, `EMPLOYEE`).
enum Role {
  manager('MANAGER'),
  employee('EMPLOYEE');

  const Role(this.json);

  /// The value the API sends and expects, e.g. `MANAGER`.
  final String json;

  static Role fromJson(String value) =>
      values.firstWhere((r) => r.json == value);

  String toJson() => json;
}
