import 'package:fieldops/features/issues/domain/issue.dart';
import 'package:fieldops/features/issues/domain/issue_category.dart';
import 'package:fieldops/features/issues/domain/issue_severity.dart';
import 'package:fieldops/features/issues/domain/issue_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Issue.fromJson', () {
    test('reads a resolved issue linked to a task', () {
      // Shaped like demo issue 4 from the API.
      final issue = Issue.fromJson({
        'id': 'd0000000-0000-4000-8000-000000000004',
        'title': 'Worn pump gasket',
        'description': 'One gasket on the main pump was cracked.',
        'category': 'EQUIPMENT',
        'severity': 'LOW',
        'status': 'RESOLVED',
        'lat': 51.508,
        'lng': -0.0876,
        'address': 'North Pump Station, London EC3R',
        'taskId': 'b0000000-0000-4000-8000-000000000001',
        'reportedById': 'a0000000-0000-4000-8000-000000000002',
        'resolvedById': 'a0000000-0000-4000-8000-000000000001',
        'resolvedAt': '2026-12-12T09:00:00.000Z',
        'createdAt': '2026-12-12T07:00:00.000Z',
        'updatedAt': '2026-12-12T09:00:00.000Z',
      });

      expect(issue.category, IssueCategory.equipment);
      expect(issue.severity, IssueSeverity.low);
      expect(issue.status, IssueStatus.resolved);
      expect(issue.lat, 51.508);
      expect(issue.hasLocation, isTrue);
      expect(issue.taskId, 'b0000000-0000-4000-8000-000000000001');
      expect(issue.resolvedAt, DateTime.utc(2026, 12, 12, 9));
    });

    test('reads a standalone issue without GPS', () {
      // Shaped like demo issue 7: location permission denied.
      final issue = Issue.fromJson({
        'id': 'd0000000-0000-4000-8000-000000000007',
        'title': 'Graffiti on site fence',
        'description': 'Fresh graffiti on the fence by gate 2.',
        'category': 'OTHER',
        'severity': 'LOW',
        'status': 'OPEN',
        'lat': null,
        'lng': null,
        'address': 'Greenfield Business Park, gate 2',
        'taskId': null,
        'reportedById': 'a0000000-0000-4000-8000-000000000005',
        'resolvedById': null,
        'resolvedAt': null,
        'createdAt': '2026-12-14T06:00:00.000Z',
        'updatedAt': '2026-12-14T06:00:00.000Z',
      });

      expect(issue.status, IssueStatus.open);
      expect(issue.hasLocation, isFalse);
      expect(issue.taskId, isNull);
      expect(issue.resolvedById, isNull);
      expect(issue.resolvedAt, isNull);
    });

    test('reads the API answer: a reporter name, no created/updated dates', () {
      final json = _minimalJson()
        ..remove('createdAt')
        ..remove('updatedAt')
        ..['reportedBy'] = {'id': 'a2', 'name': 'Rahim'}
        ..['assigneeId'] = 'a3'
        ..['assignee'] = {'id': 'a3', 'name': 'Sara'};
      final issue = Issue.fromJson(json);

      expect(issue.reportedByName, 'Rahim');
      expect(issue.assigneeName, 'Sara');
      expect(issue.createdAt, isNull);
    });

    test('accepts whole-number coordinates', () {
      final json = _minimalJson()..['lat'] = 51;
      expect(Issue.fromJson(json).lat, 51.0);
    });

    test('toJson gives back the same JSON', () {
      final json = _minimalJson();
      expect(Issue.fromJson(json).toJson(), json);
    });
  });
}

Map<String, dynamic> _minimalJson() => {
  'id': 'd1',
  'title': 'Test issue',
  'description': 'At least ten characters.',
  'category': 'SAFETY',
  'severity': 'HIGH',
  'status': 'ACKNOWLEDGED',
  'lat': 1.5,
  'lng': 2.5,
  'address': null,
  'taskId': null,
  'reportedById': 'a2',
  'assigneeId': null,
  'resolvedById': null,
  'resolvedAt': null,
  'createdAt': '2026-12-14T06:00:00.000Z',
  'updatedAt': '2026-12-14T06:00:00.000Z',
};
