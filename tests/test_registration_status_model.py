from __future__ import annotations

import json
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATA = json.loads((ROOT / "data" / "gatewan_job.json").read_text(encoding="utf-8"))

EDUCATION = {
    "EDU-NOT-STUDENT",
    "EDU-UNIVERSITY-STUDENT",
    "EDU-SCHOOL-STUDENT",
}
EMPLOYMENT = {"WORK-EMPLOYED", "WORK-UNEMPLOYED"}
JOB_FIELDS = {
    "category_id",
    "job_id",
    "sub_job_id",
    "org_type_id",
    "economic_sector_id",
    "workplace_name",
    "organization_id",
    "employment_type_id",
}


def validate_profile(profile: dict) -> bool:
    if profile.get("education_status_id") not in EDUCATION:
        return False
    if profile.get("employment_status_id") not in EMPLOYMENT:
        return False
    if profile.get("employment_status_id") == "WORK-EMPLOYED":
        return bool(profile.get("category_id") and profile.get("job_id"))
    return not any(key in profile for key in JOB_FIELDS)


class RegistrationStatusModelTests(unittest.TestCase):
    def test_all_education_employment_combinations_are_valid(self):
        for education in EDUCATION:
            for employment in EMPLOYMENT:
                profile = {
                    "country_iso2": "DE",
                    "education_status_id": education,
                    "employment_status_id": employment,
                }
                if employment == "WORK-EMPLOYED":
                    profile.update(category_id="CAT-01", job_id="JOB-01")
                self.assertTrue(validate_profile(profile), profile)

    def test_student_can_be_employed(self):
        self.assertTrue(validate_profile({
            "country_iso2": "DE",
            "education_status_id": "EDU-UNIVERSITY-STUDENT",
            "employment_status_id": "WORK-EMPLOYED",
            "category_id": "CAT-01",
            "job_id": "JOB-01",
        }))

    def test_student_can_be_unemployed(self):
        self.assertTrue(validate_profile({
            "country_iso2": "DE",
            "education_status_id": "EDU-UNIVERSITY-STUDENT",
            "employment_status_id": "WORK-UNEMPLOYED",
        }))

    def test_school_student_can_be_employed(self):
        self.assertTrue(validate_profile({
            "country_iso2": "DE",
            "education_status_id": "EDU-SCHOOL-STUDENT",
            "employment_status_id": "WORK-EMPLOYED",
            "category_id": "CAT-01",
            "job_id": "JOB-01",
        }))

    def test_employed_profile_requires_job_and_category(self):
        self.assertFalse(validate_profile({
            "country_iso2": "DE",
            "education_status_id": "EDU-NOT-STUDENT",
            "employment_status_id": "WORK-EMPLOYED",
        }))

    def test_unemployed_profile_cannot_contain_job_fields(self):
        self.assertFalse(validate_profile({
            "country_iso2": "DE",
            "education_status_id": "EDU-UNIVERSITY-STUDENT",
            "employment_status_id": "WORK-UNEMPLOYED",
            "job_id": "JOB-01",
        }))

    def test_registration_form_uses_two_independent_fields(self):
        fields = DATA["registration_form_fields"]
        keys = [field["field_key"] for field in fields]
        self.assertIn("education_status_id", keys)
        self.assertIn("employment_status_id", keys)
        education_condition = next(
            f["shown_if"] for f in fields
            if f["field_key"] == "education_status_id"
        )
        employment_condition = next(
            f["shown_if"] for f in fields
            if f["field_key"] == "employment_status_id"
        )
        self.assertIsNone(education_condition)
        self.assertIsNone(employment_condition)

    def test_only_employment_status_controls_job_field_visibility(self):
        for field in DATA["registration_form_fields"]:
            if field["field_key"] in JOB_FIELDS:
                self.assertEqual(
                    field["shown_if"],
                    "employment_status_id == 'WORK-EMPLOYED'",
                    field["field_key"],
                )

    def test_legacy_student_status_is_not_an_employment_value(self):
        legacy_ids = {
            entry["status_id"]
            for entry in DATA.get("registration_statuses", [])
        }
        self.assertIn("STATUS-STUDENT", legacy_ids)
        self.assertIn("STATUS-SCHOOL-STUDENT", legacy_ids)
        self.assertTrue(EDUCATION.isdisjoint(legacy_ids))
        self.assertTrue(EMPLOYMENT.isdisjoint(legacy_ids))


if __name__ == "__main__":
    unittest.main()
