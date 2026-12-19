import bcrypt from 'bcrypt';
import { Role, type User } from '../users/entities/user.entity.js';
import { demoId, hoursFromNow } from './demo-helpers.js';

/** Every demo account logs in with this password. Local development only. */
export const DEMO_PASSWORD = 'fieldops123';
const DEMO_PASSWORD_HASH = bcrypt.hashSync(DEMO_PASSWORD, 12);

export const DEMO_MANAGER_ID = demoId('a', 1);
export const DEMO_EMPLOYEE_IDS = {
  rahim: demoId('a', 2),
  sara: demoId('a', 3),
  tom: demoId('a', 4),
  lina: demoId('a', 5),
} as const;

function employee(
  id: string,
  name: string,
  email: string,
  lastLat: number,
  lastLng: number,
): User {
  return {
    id,
    name,
    email,
    passwordHash: DEMO_PASSWORD_HASH,
    role: Role.EMPLOYEE,
    phone: null,
    avatarUrl: null,
    lastLat,
    lastLng,
    lastSeenAt: hoursFromNow(-1),
    isActive: true,
    createdAt: hoursFromNow(-24 * 30),
    updatedAt: hoursFromNow(-1),
  };
}

/** 1 manager and 4 employees. Tasks below are assigned to these ids. */
export const demoUsers: User[] = [
  {
    id: DEMO_MANAGER_ID,
    name: 'Maya Manager',
    email: 'manager@fieldops.test',
    passwordHash: DEMO_PASSWORD_HASH,
    role: Role.MANAGER,
    phone: null,
    avatarUrl: null,
    lastLat: null,
    lastLng: null,
    lastSeenAt: null,
    isActive: true,
    createdAt: hoursFromNow(-24 * 30),
    updatedAt: hoursFromNow(-24 * 30),
  },
  employee(
    DEMO_EMPLOYEE_IDS.rahim,
    'Rahim Uddin',
    'rahim@fieldops.test',
    51.5079,
    -0.0877,
  ),
  employee(
    DEMO_EMPLOYEE_IDS.sara,
    'Sara Khan',
    'sara@fieldops.test',
    51.5033,
    -0.1196,
  ),
  employee(
    DEMO_EMPLOYEE_IDS.tom,
    'Tom Baker',
    'tom@fieldops.test',
    51.5194,
    -0.127,
  ),
  employee(
    DEMO_EMPLOYEE_IDS.lina,
    'Lina Park',
    'lina@fieldops.test',
    51.4934,
    -0.1001,
  ),
];
