import {
  type Issue,
  IssueCategory,
  IssueSeverity,
  IssueStatus,
} from '../issues/entities/issue.entity.js';
import { generatedIssues } from './demo-generated.js';
import { demoId, hoursFromNow } from './demo-helpers.js';
import { DEMO_EMPLOYEE_IDS as E, DEMO_MANAGER_ID } from './demo-users.js';

/**
 * 7 hand-written demo issues covering every category, severity and status:
 * - 3 OPEN, 2 ACKNOWLEDGED, 2 RESOLVED
 * - 5 linked to one of the reporter's own tasks, 2 standalone
 * - one where reverse geocoding failed (no address) and one where location
 *   permission was denied (no coordinates, address typed by hand)
 * Times fit the task histories in demo-tasks.ts, e.g. an issue on a task is
 * reported while the employee is on site.
 */
const handwrittenIssues: Issue[] = [
  {
    id: demoId('d', 1),
    title: 'Light pole is leaning',
    description:
      'Pole #14 moves in the wind. The base bolts look rusted through.',
    category: IssueCategory.SAFETY,
    severity: IssueSeverity.HIGH,
    status: IssueStatus.OPEN,
    lat: 51.5137,
    lng: -0.0921,
    address: 'King Street, London EC2V',
    // Task 3: Repair street light (Rahim, IN_PROGRESS)
    taskId: demoId('b', 3),
    reportedById: E.rahim,
    assigneeId: null,
    resolvedById: null,
    resolvedAt: null,
    createdAt: hoursFromNow(-0.5),
    updatedAt: hoursFromNow(-0.5),
  },
  {
    id: demoId('d', 2),
    title: 'Generator fuel gauge broken',
    description:
      'The gauge is stuck at empty, so I measured the level with a dipstick.',
    category: IssueCategory.EQUIPMENT,
    severity: IssueSeverity.MEDIUM,
    status: IssueStatus.ACKNOWLEDGED,
    lat: 51.5194,
    lng: -0.127,
    address: 'Central Depot, London WC1E',
    // Task 4: Check generator fuel (Tom, IN_PROGRESS)
    taskId: demoId('b', 4),
    reportedById: E.tom,
    assigneeId: E.rahim,
    resolvedById: null,
    resolvedAt: null,
    createdAt: hoursFromNow(-2.5),
    updatedAt: hoursFromNow(-1),
  },
  {
    id: demoId('d', 3),
    title: 'Basement door locked',
    description:
      'No one at reception has the basement key. I cannot reach valve B2.',
    category: IssueCategory.ACCESS,
    severity: IssueSeverity.HIGH,
    status: IssueStatus.ACKNOWLEDGED,
    lat: 51.4932,
    lng: -0.1003,
    address: 'Elm Court Apartments, London SE1',
    // Task 5: Fix leaking valve (Sara, overdue). Explains why it is late.
    taskId: demoId('b', 5),
    reportedById: E.sara,
    assigneeId: E.tom,
    resolvedById: null,
    resolvedAt: null,
    createdAt: hoursFromNow(-8),
    updatedAt: hoursFromNow(-7),
  },
  {
    id: demoId('d', 4),
    title: 'Worn pump gasket',
    description:
      'One gasket on the main pump was cracked. Replaced it from van stock.',
    category: IssueCategory.EQUIPMENT,
    severity: IssueSeverity.LOW,
    status: IssueStatus.RESOLVED,
    lat: 51.508,
    lng: -0.0876,
    address: 'North Pump Station, London EC3R',
    // Task 1: Inspect water pump (Rahim, COMPLETED)
    taskId: demoId('b', 1),
    reportedById: E.rahim,
    assigneeId: E.tom,
    resolvedById: DEMO_MANAGER_ID,
    resolvedAt: hoursFromNow(-49),
    createdAt: hoursFromNow(-51),
    updatedAt: hoursFromNow(-49),
  },
  {
    id: demoId('d', 5),
    title: 'Customer not at home',
    description:
      'Rang twice and called the customer. No answer, so I left a card.',
    category: IssueCategory.CUSTOMER,
    severity: IssueSeverity.LOW,
    status: IssueStatus.RESOLVED,
    lat: 51.5102,
    lng: -0.1342,
    address: 'Maple Road 21, London W1D',
    // Task 9: Customer visit (Rahim). The manager then cancelled the task.
    taskId: demoId('b', 9),
    reportedById: E.rahim,
    assigneeId: E.sara,
    resolvedById: DEMO_MANAGER_ID,
    resolvedAt: hoursFromNow(-20),
    createdAt: hoursFromNow(-22),
    updatedAt: hoursFromNow(-20),
  },
  {
    id: demoId('d', 6),
    title: 'Fallen branch on footpath',
    description:
      'A large branch is blocking the footpath next to the depot entrance.',
    category: IssueCategory.SAFETY,
    severity: IssueSeverity.MEDIUM,
    status: IssueStatus.OPEN,
    lat: 51.5007,
    lng: -0.1246,
    // Reverse geocoding failed and the user left the address empty.
    address: null,
    // Standalone: spotted on the way, not part of a task.
    taskId: null,
    reportedById: E.lina,
    assigneeId: null,
    resolvedById: null,
    resolvedAt: null,
    createdAt: hoursFromNow(-3),
    updatedAt: hoursFromNow(-3),
  },
  {
    id: demoId('d', 7),
    title: 'Graffiti on site fence',
    description:
      'Fresh graffiti on the fence by gate 2. No damage to the lock.',
    category: IssueCategory.OTHER,
    severity: IssueSeverity.LOW,
    status: IssueStatus.OPEN,
    // Location permission was denied: no coordinates, address typed by hand.
    lat: null,
    lng: null,
    address: 'Greenfield Business Park, gate 2',
    taskId: null,
    reportedById: E.lina,
    assigneeId: null,
    resolvedById: null,
    resolvedAt: null,
    createdAt: hoursFromNow(-4),
    updatedAt: hoursFromNow(-4),
  },
];

/** The 7 hand-written issues plus the generated ones (see demo-generated.ts). */
export const demoIssues: Issue[] = [...handwrittenIssues, ...generatedIssues];
