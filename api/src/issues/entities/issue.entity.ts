export enum IssueCategory {
  SAFETY = 'SAFETY',
  EQUIPMENT = 'EQUIPMENT',
  ACCESS = 'ACCESS',
  CUSTOMER = 'CUSTOMER',
  OTHER = 'OTHER',
}

export enum IssueSeverity {
  LOW = 'LOW',
  MEDIUM = 'MEDIUM',
  HIGH = 'HIGH',
}

export enum IssueStatus {
  OPEN = 'OPEN',
  ACKNOWLEDGED = 'ACKNOWLEDGED',
  RESOLVED = 'RESOLVED',
}

/**
 * One row of the Issue table: a problem an employee reports from the field.
 * Can link to a task or stand alone. Photos and files are Attachment rows
 * with this issueId. All ids are UUIDs and all dates are UTC.
 */
export class Issue {
  id: string;
  title: string;
  /** Required; the report form enforces at least 10 characters. */
  description: string;
  category: IssueCategory;
  severity: IssueSeverity;
  /** Starts as OPEN. Only a manager can change it (PATCH /issues/:id/status). */
  status: IssueStatus;

  /** Where the reporter was (GPS, decimal degrees) when reporting. Null if permission was denied. */
  lat: number | null;
  lng: number | null;
  /** Readable address from reverse geocoding; the user can edit it. */
  address: string | null;

  /**
   * Optional link to one of the reporter's own tasks.
   * @see Task
   */
  taskId: string | null;
  /**
   * The User who reported the issue. Employees see only issues they reported
   * or are assigned to.
   * @see User
   */
  reportedById: string;
  /**
   * The User who has to fix the issue. Null until a manager assigns someone.
   * @see User
   */
  assigneeId: string | null;
  /**
   * The manager (User id) who resolved the issue. Null until status is RESOLVED.
   * @see User
   */
  resolvedById: string | null;
  /** Set when status becomes RESOLVED. */
  resolvedAt: Date | null;

  createdAt: Date;
  updatedAt: Date;
}

/**
 * One item of GET /issues (inside `Paginated<IssueListItem>`): the issue
 * without createdAt and updatedAt, plus the names of its
 * reporter, assignee and resolver. `assignee` is null until someone is
 * assigned, and `resolvedBy` until the issue is resolved.
 */
export type IssueListItem = Omit<Issue, 'createdAt' | 'updatedAt'> & {
  reportedBy: { id: string; name: string };
  assignee: { id: string; name: string } | null;
  resolvedBy: { id: string; name: string } | null;
};
