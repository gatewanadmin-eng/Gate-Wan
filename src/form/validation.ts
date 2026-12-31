
import { isValidPhoneNumber } from 'libphonenumber-js';

export type StatusKey = 'student' | 'school_student' | 'unemployed' | 'employed';
export type StudentWork = 'employed' | 'unemployed';

/** Values kept on registration form page 1. Nothing is saved to disk yet (draft comes in step 3). */
export interface Page1Form {
  country: string | null;
  status: StatusKey | null;
  studentWork: StudentWork | null;
  categoryId: string | null;
  jobId: string | null;
  subJobId: string | null;
}

export const EMPTY_PAGE1: Page1Form = {
  country: null,
  status: null,
  studentWork: null,
  categoryId: null,
  jobId: null,
  subJobId: null,
};

export type FieldErrorKey = 'country' | 'status' | 'studentWork' | 'category' | 'job';

export function isStudentStatus(status: StatusKey | null): boolean {
  return status === 'student' || status === 'school_student';
}

/** Status "employed" or a student/school student who also works. Only then job fields are shown. */
export function isEmployed(form: Pick<Page1Form, 'status' | 'studentWork'>): boolean {
  return form.status === 'employed' || (isStudentStatus(form.status) && form.studentWork === 'employed');
}

export function validatePage1(
  form: Pick<Page1Form, 'country' | 'status' | 'studentWork' | 'categoryId' | 'jobId'>,
): FieldErrorKey[] {
  const errors: FieldErrorKey[] = [];
  if (!form.country) errors.push('country');
  if (!form.status) {
    errors.push('status');
  } else if (isStudentStatus(form.status) && !form.studentWork) {
    errors.push('studentWork');
  }
  if (isEmployed(form)) {
    if (!form.categoryId) errors.push('category');
    if (!form.jobId) errors.push('job');
  }
  return errors;
}

export type Page2DocumentKind = 'id' | 'passport' | 'car' | 'property' | 'other';

export interface Page2Document {
  id: string;
  kind: Page2DocumentKind;
  label: string;
  fileName: string;
  size: number;
  previewUrl: string;
  isReferenceFace: boolean;
}

export interface Page2Form {
  firstName: string;
  lastName: string;
  fatherName: string;
  birthDate: string;
  documents: Page2Document[];
  guardianConsent: boolean;
}

export const EMPTY_PAGE2: Page2Form = {
  firstName: '',
  lastName: '',
  fatherName: '',
  birthDate: '',
  documents: [],
  guardianConsent: false,
};

export type Page2ErrorKey =
  | 'firstName'
  | 'lastName'
  | 'fatherName'
  | 'birthDate'
  | 'document'
  | 'referenceFace'
  | 'guardianConsent';

export function ageFromBirthDate(value: string): number | null {
  if (!value) return null;
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return null;
  const now = new Date();
  let age = now.getFullYear() - date.getFullYear();
  const monthDiff = now.getMonth() - date.getMonth();
  if (monthDiff < 0 || (monthDiff === 0 && now.getDate() < date.getDate())) age -= 1;
  return age;
}

export function isUnder18(value: string): boolean {
  const age = ageFromBirthDate(value);
  return age !== null && age < 18;
}

export function validatePage2(form: Page2Form): Page2ErrorKey[] {
  const errors: Page2ErrorKey[] = [];
  if (!form.firstName.trim()) errors.push('firstName');
  if (!form.lastName.trim()) errors.push('lastName');
  if (!form.fatherName.trim()) errors.push('fatherName');
  if (!form.birthDate || Number.isNaN(new Date(form.birthDate).getTime())) {
    errors.push('birthDate');
  } else if (new Date(form.birthDate) > new Date()) {
    errors.push('birthDate');
  }
  const hasIdentity = form.documents.some((doc) => doc.kind === 'id' || doc.kind === 'passport');
  if (!hasIdentity) errors.push('document');
  if (!form.documents.some((doc) => doc.isReferenceFace)) errors.push('referenceFace');
  if (isUnder18(form.birthDate) && !form.guardianConsent) errors.push('guardianConsent');
  return errors;
}

export interface MobileEntry {
  id: string;
  number: string;
  operator: string;
}

export interface Page4Form {
  entries: MobileEntry[];
  sameOperator: boolean;
  sharedOperator: string;
}

export const EMPTY_PAGE4: Page4Form = {
  entries: [{ id: 'm1', number: '', operator: '' }],
  sameOperator: false,
  sharedOperator: '',
};

export type Page4ErrorKey = 'count' | 'number' | 'operator';

export function normalizeMobile(value: string): string {
  const trimmed = value.trim();
  return trimmed.startsWith('0') ? trimmed.slice(1) : trimmed;
}

export function isValidMobile(value: string, countryIso2: string | null): boolean {
  const raw = value.trim();
  if (!raw || !countryIso2) return false;
  try {
    if (isValidPhoneNumber(raw, countryIso2 as never)) return true;
  } catch {
    // Fall through to the stripped form below.
  }
  const stripped = normalizeMobile(raw);
  if (stripped === raw) return false;
  try {
    return isValidPhoneNumber(stripped, countryIso2 as never);
  } catch {
    return false;
  }
}

export function validatePage4(form: Page4Form, countryIso2: string | null): Page4ErrorKey[] {
  const errors: Page4ErrorKey[] = [];
  if (form.entries.length < 1 || form.entries.length > 5) errors.push('count');
  if (form.entries.some((entry) => !isValidMobile(entry.number, countryIso2))) errors.push('number');
  if (form.sameOperator) {
    if (!form.sharedOperator.trim()) errors.push('operator');
  } else if (form.entries.some((entry) => !entry.operator.trim())) {
    errors.push('operator');
  }
  return errors;
}
