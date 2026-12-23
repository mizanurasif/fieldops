/// The three options above the issue list: whose issues to show.
enum IssueScope {
  all('All'),
  reportedByMe('Reported by me'),
  assignedToMe('Assigned to me');

  const IssueScope(this.label);

  /// Text shown in the UI.
  final String label;
}
