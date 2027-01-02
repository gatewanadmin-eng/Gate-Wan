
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

export type RecoveryMethod = 'id_face' | 'phrase' | 'private_key' | 'social';

export interface Page7Form {
  privateKey: string;
  mnemonic: string;
  x25519Public: string;
  ed25519Public: string;
  mldsa65Public: string;
  mlkem768Public: string;
  recoveryMethod: RecoveryMethod | null;
}

export const EMPTY_PAGE7: Page7Form = {
  privateKey: '',
  mnemonic: '',
  x25519Public: '',
  ed25519Public: '',
  mldsa65Public: '',
  mlkem768Public: '',
  recoveryMethod: null,
};

export type Page7ErrorKey = 'mnemonic' | 'recoveryMethod';

export function validatePage7(form: Page7Form): Page7ErrorKey[] {
  const errors: Page7ErrorKey[] = [];
  if (!form.mnemonic.trim()) errors.push('mnemonic');
  if (!form.recoveryMethod) errors.push('recoveryMethod');
  return errors;
}

export interface Page8Form {
  indices: number[];
  answers: string[];
}

export const EMPTY_PAGE8: Page8Form = {
  indices: [],
  answers: [],
};

export type Page8ErrorKey = 'words' | 'mismatch';

export function validatePage8(form: Page8Form, phrase: string): Page8ErrorKey[] {
  const errors: Page8ErrorKey[] = [];
  if (form.indices.length === 0 || form.answers.length !== form.indices.length) {
    errors.push('words');
    return errors;
  }
  const list = phrase.trim().split(/\s+/);
  const ok = form.indices.every((idx, i) => {
    const entered = (form.answers[i] ?? '').trim().toLowerCase();
    return entered === (list[idx - 1] ?? '').toLowerCase();
  });
  if (!ok) errors.push('mismatch');
  return errors;
}

export interface Page9Form {
  photoDataUrl: string | null;
  photoName: string | null;
  photoSize: number;
}

export const EMPTY_PAGE9: Page9Form = {
  photoDataUrl: null,
  photoName: null,
  photoSize: 0,
};

export type Page9ErrorKey = 'photo';

export function validatePage9(form: Page9Form): Page9ErrorKey[] {
  const errors: Page9ErrorKey[] = [];
  if (!form.photoDataUrl) errors.push('photo');
  return errors;
}

export interface GeoPoint {
  lat: number;
  lon: number;
}

export interface Page5Form {
  postalCode: string;
  noPostalCode: boolean;
  address: string;
  home: GeoPoint | null;
  work: GeoPoint | null;
}

export const EMPTY_PAGE5: Page5Form = {
  postalCode: '',
  noPostalCode: false,
  address: '',
  home: null,
  work: null,
};

export type Page5ErrorKey = 'postalCode' | 'address' | 'home' | 'work';

export function isValidGeoPoint(value: unknown): value is GeoPoint {
  if (!value || typeof value !== 'object') return false;
  const point = value as { lat?: unknown; lon?: unknown };
  return (
    typeof point.lat === 'number' &&
    typeof point.lon === 'number' &&
    Number.isFinite(point.lat) &&
    Number.isFinite(point.lon) &&
    point.lat >= -90 &&
    point.lat <= 90 &&
    point.lon >= -180 &&
    point.lon <= 180
  );
}

export function validatePage5(form: Page5Form, employed: boolean): Page5ErrorKey[] {
  const errors: Page5ErrorKey[] = [];
  if (!form.noPostalCode && !form.postalCode.trim()) errors.push('postalCode');
  if (!form.address.trim()) errors.push('address');
  if (!isValidGeoPoint(form.home)) errors.push('home');
  if (employed && !isValidGeoPoint(form.work)) errors.push('work');
  return errors;
}

export interface Page6Form {
  cardNumber: string;
}

export const EMPTY_PAGE6: Page6Form = {
  cardNumber: '',
};

export type Page6ErrorKey = 'cardNumber';

export function validatePage6(form: Page6Form): Page6ErrorKey[] {
  const errors: Page6ErrorKey[] = [];
  const value = form.cardNumber.trim();
  if (value !== '') {
    if (!/^[0-9]+$/.test(value) || value.length > 19) errors.push('cardNumber');
  }
  return errors;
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
