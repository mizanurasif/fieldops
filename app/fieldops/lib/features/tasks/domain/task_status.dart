/// Where a task is in its lifecycle. Values match the API's `TaskStatus`
/// (`PENDING`, `IN_PROGRESS`, `COMPLETED`, `CANCELLED`).
enum TaskStatus {
  pending('PENDING', 'Pending'),
  inProgress('IN_PROGRESS', 'In progress'),
  completed('COMPLETED', 'Completed'),
  cancelled('CANCELLED', 'Cancelled');

  const TaskStatus(this.json, this.label);

  /// The value the API sends and expects, e.g. `IN_PROGRESS`.
  final String json;

  /// Text shown in the UI, e.g. `In progress`.
  final String label;

  static TaskStatus fromJson(String value) =>
      values.firstWhere((s) => s.json == value);

  String toJson() => json;
}
