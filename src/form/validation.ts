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
  orgTypeId: string | null;
  sectorId: string | null;
  employmentTypeId: string | null;
}

export const EMPTY_PAGE1: Page1Form = {
  country: null,
  status: null,
  studentWork: null,
  categoryId: null,
  jobId: null,
  subJobId: null,
  orgTypeId: null,
  sectorId: null,
  employmentTypeId: null,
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
