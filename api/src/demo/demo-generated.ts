/**
 * Bulk demo data on top of the hand-written examples in demo-tasks.ts and
 * demo-issues.ts, so lists are long enough to need paging and search.
 *
 * - 90 tasks (ids b…011 – b…100). Rahim gets 2 of every 5, so his account
 *   alone has more than two pages at the default limit of 20.
 * - A full status history for each task (activity ids from c…100).
 * - An issue on every third task that is not cancelled, plus a few standalone
 *   issues (ids from d…100).
 *
 * Everything is built from the loop index, never from Math.random(), so every
 * run of `npm run db:seed` gives the same ids, titles and statuses. Times are
 * hours relative to now (see hoursFromNow): negative = past, positive = future.
 */
import type { Issue } from '../issues/entities/issue.entity.js';
import {
  IssueCategory,
  IssueSeverity,
  IssueStatus,
} from '../issues/entities/issue.entity.js';
import type { TaskActivity } from '../tasks/entities/task-activity.entity.js';
import {
  Priority,
  type Task,
  TaskStatus,
} from '../tasks/entities/task.entity.js';
import { demoId, hoursFromNow } from './demo-helpers.js';
import { DEMO_EMPLOYEE_IDS as E, DEMO_MANAGER_ID } from './demo-users.js';

// ─── Building blocks ────────────────────────────────────────────────

interface Place {
  name: string;
  lat: number | null;
  lng: number | null;
}

/** Places around London. Some have a name only (coordinates are optional). */
const places: Place[] = [
  { name: 'North Pump Station', lat: 51.508, lng: -0.0876 },
  { name: 'Riverside Office', lat: 51.5034, lng: -0.1195 },
  { name: 'Central Depot', lat: 51.5195, lng: -0.1269 },
  { name: 'Elm Court Apartments', lat: 51.4932, lng: -0.1003 },
  { name: 'Oak Lane 7', lat: 51.5221, lng: -0.1305 },
  { name: 'City Library', lat: 51.4936, lng: -0.0998 },
  { name: 'Greenfield Business Park', lat: null, lng: null },
  { name: 'Tower Bridge Substation', lat: 51.5055, lng: -0.0754 },
  { name: 'Camden Market, unit 12', lat: 51.5416, lng: -0.1462 },
  { name: 'St Thomas Clinic', lat: 51.4988, lng: -0.1182 },
  { name: 'Hyde Park Kiosk', lat: 51.5073, lng: -0.1657 },
  { name: 'Canary Wharf Tower B', lat: 51.5054, lng: -0.0235 },
  { name: 'Brixton Water Tank', lat: 51.4613, lng: -0.1156 },
  { name: 'Wembley Car Park', lat: null, lng: null },
  { name: 'Shoreditch Data Hall', lat: 51.5265, lng: -0.0786 },
];

/** Task title and description pairs. */
const jobs: [title: string, description: string][] = [
  [
    'Inspect fire extinguishers',
    'Check the pressure gauge and seal on every extinguisher.',
  ],
  [
    'Service air conditioning',
    'Clean the filters and check the refrigerant level.',
  ],
  ['Replace broken window', 'A ground floor window was cracked overnight.'],
  ['Read water meter', 'Monthly meter reading for the billing team.'],
  [
    'Repair door lock',
    'The staff entrance lock sticks and needs a new cylinder.',
  ],
  ['Check emergency lights', 'Test each emergency light for its full 3 hours.'],
  [
    'Paint safety markings',
    'Repaint the faded yellow lines in the loading bay.',
  ],
  ['Fix lift alarm', 'The lift alarm button does not ring at reception.'],
  ['Unblock drain', 'Rain water collects at the side entrance after storms.'],
  ['Replace lamp posts bulbs', 'Swap the old bulbs on the path for LED units.'],
  ['Inspect roof gutters', 'Clear leaves and check for leaks before winter.'],
  ['Install CCTV camera', 'Mount and connect a camera over the back gate.'],
  ['Test backup battery', 'Run the UPS on battery and log how long it lasts.'],
  [
    'Calibrate pressure sensor',
    'Readings drift by 5 percent. Recalibrate on site.',
  ],
  [
    'Deliver spare parts',
    'Take the box of spare valves from the depot to site.',
  ],
  ['Check gas boiler', 'Annual safety check of the boiler and flue.'],
  ['Repair fence panel', 'Two fence panels blew down in the wind.'],
  [
    'Clean ventilation ducts',
    'Dust build-up in the ducts is setting off sensors.',
  ],
];

const completedNotes = [
  'Done. Everything working as expected.',
  'Finished. Left a note for the site manager.',
  'Completed and tested twice.',
  'Done, but the part will need replacing next year.',
  null,
];

const startedNotes = [
  'On site now.',
  null,
  'Waiting for the building manager to let me in.',
  null,
  'Collected parts from the depot first.',
];

const cancelNotes = [
  'Customer cancelled the visit.',
  'Duplicate of another task.',
  'Moved to next month by the client.',
];

/** Issue titles and descriptions (at least 10 characters) by category. */
const issueTemplates: [IssueCategory, title: string, description: string][] = [
  [
    IssueCategory.SAFETY,
    'Exposed wiring',
    'Loose cables hanging from the ceiling near the stairs.',
  ],
  [
    IssueCategory.EQUIPMENT,
    'Ladder is damaged',
    'One rung on the van ladder is bent. Not safe to use.',
  ],
  [
    IssueCategory.ACCESS,
    'No access to plant room',
    'The plant room key is missing from the key box.',
  ],
  [
    IssueCategory.CUSTOMER,
    'Customer asked for extra work',
    'Customer wants the second unit checked as well.',
  ],
  [
    IssueCategory.OTHER,
    'Parking not available',
    'No space to park the van within 300 m of the site.',
  ],
  [
    IssueCategory.EQUIPMENT,
    'Multimeter not working',
    'The multimeter shows random values. Battery is new.',
  ],
  [
    IssueCategory.SAFETY,
    'Wet floor without sign',
    'Floor by the entrance is wet and there is no warning sign.',
  ],
  [
    IssueCategory.ACCESS,
    'Wrong address on task',
    'The building number on the task does not exist.',
  ],
  [
    IssueCategory.CUSTOMER,
    'Customer complaint',
    'Customer says the last repair did not fix the problem.',
  ],
  [
    IssueCategory.EQUIPMENT,
    'Spare part out of stock',
    'The depot has no replacement valves of this size.',
  ],
];

/** Employees in the order tasks are handed out: Rahim gets 2 of every 5. */
const assigneeCycle = [E.rahim, E.sara, E.rahim, E.tom, E.lina];

/** Status by index. Repeats every 8, mixing all four statuses. */
const statusCycle = [
  TaskStatus.PENDING,
  TaskStatus.IN_PROGRESS,
  TaskStatus.COMPLETED,
  TaskStatus.PENDING,
  TaskStatus.COMPLETED,
  TaskStatus.IN_PROGRESS,
  TaskStatus.CANCELLED,
  TaskStatus.COMPLETED,
];

const priorities = [
  Priority.LOW,
  Priority.MEDIUM,
  Priority.HIGH,
  Priority.URGENT,
];
const severities = [
  IssueSeverity.LOW,
  IssueSeverity.MEDIUM,
  IssueSeverity.HIGH,
];
const issueStatuses = [
  IssueStatus.OPEN,
  IssueStatus.ACKNOWLEDGED,
  IssueStatus.RESOLVED,
];

/**
 * When the deadline cron would have sent a reminder `before` hours ahead of
 * the deadline, or null if it never would have. The cron only reminds while
 * the task is open (before `endH`) and before the deadline itself.
 */
function reminderAt(
  createdH: number,
  dueH: number,
  endH: number,
  before: number,
): Date | null {
  const at = Math.max(dueH - before, createdH);
  return at < endH && at < dueH ? hoursFromNow(at) : null;
}

// ─── Tasks and their history ────────────────────────────────────────

export const generatedTasks: Task[] = [];
export const generatedTaskActivities: TaskActivity[] = [];
export const generatedIssues: Issue[] = [];

/** Per generated task: when the assignee was on site, used for its issue. */
const onSiteAt = new Map<string, number>();

let activityNo = 100;
function addActivity(
  taskId: string,
  userId: string,
  fromStatus: TaskStatus | null,
  toStatus: TaskStatus,
  atH: number,
  note: string | null,
  place: Place | null,
) {
  generatedTaskActivities.push({
    id: demoId('c', activityNo++),
    taskId,
    userId,
    fromStatus,
    toStatus,
    note,
    // Only the employee on site records a GPS position.
    lat: userId === DEMO_MANAGER_ID ? null : (place?.lat ?? null),
    lng: userId === DEMO_MANAGER_ID ? null : (place?.lng ?? null),
    createdAt: hoursFromNow(atH),
  });
}

for (let i = 0; i < 90; i++) {
  const id = demoId('b', 11 + i);
  const [title, description] = jobs[i % jobs.length];
  const status = statusCycle[i % statusCycle.length];
  const assigneeId = assigneeCycle[i % assigneeCycle.length];
  // Every 11th task has no location at all.
  const place = i % 11 === 10 ? null : places[i % places.length];

  // Times in hours from now. `endH` is when the task closed (0 = still open).
  let createdH: number;
  let dueH: number;
  let endH = 0;
  let completedAt: Date | null = null;

  if (status === TaskStatus.COMPLETED) {
    createdH = -(72 + ((i * 13) % 600));
    const startH = createdH + 24;
    endH = startH + 2 + (i % 5);
    // Every third one was finished after its deadline.
    dueH = i % 3 === 0 ? endH - 4 : endH + 6;
    completedAt = hoursFromNow(endH);
    addActivity(
      id,
      DEMO_MANAGER_ID,
      null,
      TaskStatus.PENDING,
      createdH,
      null,
      null,
    );
    addActivity(
      id,
      assigneeId,
      TaskStatus.PENDING,
      TaskStatus.IN_PROGRESS,
      startH,
      startedNotes[i % startedNotes.length],
      place,
    );
    addActivity(
      id,
      assigneeId,
      TaskStatus.IN_PROGRESS,
      TaskStatus.COMPLETED,
      endH,
      completedNotes[i % completedNotes.length],
      place,
    );
    onSiteAt.set(id, startH + 1);
  } else if (status === TaskStatus.IN_PROGRESS) {
    createdH = -(24 + ((i * 11) % 120));
    const startH = -(1 + (i % 10));
    // Every fourth one is already overdue.
    dueH = i % 4 === 0 ? -(2 + (i % 6)) : 4 + ((i * 5) % 96);
    addActivity(
      id,
      DEMO_MANAGER_ID,
      null,
      TaskStatus.PENDING,
      createdH,
      null,
      null,
    );
    addActivity(
      id,
      assigneeId,
      TaskStatus.PENDING,
      TaskStatus.IN_PROGRESS,
      startH,
      startedNotes[i % startedNotes.length],
      place,
    );
    onSiteAt.set(id, startH + 0.5);
  } else if (status === TaskStatus.PENDING) {
    createdH = -(2 + ((i * 7) % 100));
    // Every fifth one is overdue: the deadline passed and nobody started it.
    dueH = i % 5 === 0 ? -(1 + (i % 12)) : 6 + ((i * 17) % 240);
    // Make sure the deadline is after creation.
    if (dueH <= createdH) dueH = createdH + 12;
    addActivity(
      id,
      DEMO_MANAGER_ID,
      null,
      TaskStatus.PENDING,
      createdH,
      null,
      null,
    );
    onSiteAt.set(id, createdH + 1);
  } else {
    // CANCELLED by the manager before anyone started it.
    createdH = -(48 + ((i * 5) % 200));
    endH = createdH + 12;
    dueH = endH + 24;
    addActivity(
      id,
      DEMO_MANAGER_ID,
      null,
      TaskStatus.PENDING,
      createdH,
      null,
      null,
    );
    addActivity(
      id,
      DEMO_MANAGER_ID,
      TaskStatus.PENDING,
      TaskStatus.CANCELLED,
      endH,
      cancelNotes[i % cancelNotes.length],
      null,
    );
  }

  const lastActivity =
    generatedTaskActivities[generatedTaskActivities.length - 1];

  generatedTasks.push({
    id,
    title,
    // Every 9th task has no description.
    description: i % 9 === 8 ? null : description,
    status,
    priority: priorities[(i + Math.floor(i / 4)) % priorities.length],
    dueAt: hoursFromNow(dueH),
    locationName: place?.name ?? null,
    lat: place?.lat ?? null,
    lng: place?.lng ?? null,
    assigneeId,
    createdById: DEMO_MANAGER_ID,
    completedAt,
    reminded24hAt: reminderAt(createdH, dueH, endH, 24),
    reminded1hAt: reminderAt(createdH, dueH, endH, 1),
    createdAt: hoursFromNow(createdH),
    updatedAt: lastActivity.createdAt,
  });
}

// ─── Issues ─────────────────────────────────────────────────────────

let issueNo = 100;
const issueAssignees = [E.rahim, E.tom, E.sara, E.lina];

/**
 * Adds one issue. ACKNOWLEDGED and RESOLVED issues were handled by the
 * manager halfway between when they were reported and now.
 */
function addIssue(
  n: number,
  reportedById: string,
  taskId: string | null,
  createdH: number,
  place: Place | null,
) {
  const [category, title, description] =
    issueTemplates[n % issueTemplates.length];
  const status = issueStatuses[n % issueStatuses.length];
  const handledAt = hoursFromNow(createdH / 2);
  const createdAt = hoursFromNow(createdH);

  generatedIssues.push({
    id: demoId('d', issueNo++),
    title,
    description,
    category,
    severity: severities[(n + Math.floor(n / 3)) % severities.length],
    status,
    lat: place?.lat ?? null,
    lng: place?.lng ?? null,
    address: place ? `${place.name}, London` : null,
    taskId,
    reportedById,
    // Open issues are still waiting for a manager to assign someone.
    assigneeId:
      status === IssueStatus.OPEN
        ? null
        : issueAssignees[n % issueAssignees.length],
    resolvedById: status === IssueStatus.RESOLVED ? DEMO_MANAGER_ID : null,
    resolvedAt: status === IssueStatus.RESOLVED ? handledAt : null,
    createdAt,
    updatedAt: status === IssueStatus.OPEN ? createdAt : handledAt,
  });
}

// An issue on every third task that is not cancelled, reported while on site.
let n = 0;
generatedTasks.forEach((task, i) => {
  const at = onSiteAt.get(task.id);
  if (i % 3 !== 0 || at === undefined) return;
  const place =
    task.locationName === null
      ? null
      : { name: task.locationName, lat: task.lat, lng: task.lng };
  addIssue(n++, task.assigneeId, task.id, at, place);
});

// A few standalone issues, spotted on the way between jobs.
const standaloneReporters = [E.rahim, E.sara, E.rahim, E.tom, E.lina, E.rahim];
standaloneReporters.forEach((reporter, k) => {
  addIssue(n++, reporter, null, -(3 + k * 9), places[(k * 4) % places.length]);
});
