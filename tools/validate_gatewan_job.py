#!/usr/bin/env python3
"""Validate the Gate Wan job dataset and independent registration statuses."""
from __future__ import annotations
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data" / "gatewan_job.json"
EXPECTED_EDU = {"EDU-NOT-STUDENT", "EDU-UNIVERSITY-STUDENT", "EDU-SCHOOL-STUDENT"}
EXPECTED_WORK = {"WORK-EMPLOYED", "WORK-UNEMPLOYED"}
REQUIRED_FIELDS = [
    "country_iso2", "education_status_id", "employment_status_id", "category_id",
    "job_id", "sub_job_id", "org_type_id", "economic_sector_id", "workplace_name",
    "organization_id", "employment_type_id",
]

def fail(message: str) -> None:
    raise SystemExit(f"ERROR: {message}")

def main() -> None:
    try:
        data = json.loads(DATA.read_text(encoding="utf-8"))
    except Exception as exc:
        fail(f"cannot parse {DATA}: {exc}")

    for key in ("meta", "countries", "categories", "jobs", "registration_form_fields", "education_statuses", "employment_statuses", "registration_model"):
        if key not in data:
            fail(f"missing top-level key: {key}")

    countries = data["countries"]
    iso2 = [x.get("iso2") for x in countries]
    if len(countries) != 195:
        fail(f"expected 195 countries, got {len(countries)}")
    if len(set(iso2)) != len(iso2) or any(not isinstance(x, str) or len(x) != 2 or not x.isupper() for x in iso2):
        fail("country ISO-2 codes are invalid or duplicated")

    edu = {x.get("status_id") for x in data["education_statuses"]}
    work = {x.get("status_id") for x in data["employment_statuses"]}
    if edu != EXPECTED_EDU:
        fail(f"education status IDs differ: {sorted(edu)}")
    if work != EXPECTED_WORK:
        fail(f"employment status IDs differ: {sorted(work)}")
    if any(not x.get("emoji") for x in data["education_statuses"] + data["employment_statuses"]):
        fail("every education/employment status must define its display emoji")

    fields = data["registration_form_fields"]
    keys = [x.get("field_key") for x in fields]
    if keys != REQUIRED_FIELDS:
        fail(f"registration form fields/order differ: {keys}")
    for key in ("category_id", "job_id", "sub_job_id", "org_type_id", "economic_sector_id", "workplace_name", "organization_id", "employment_type_id"):
        item = next(x for x in fields if x["field_key"] == key)
        if item.get("shown_if") != "employment_status_id == 'WORK-EMPLOYED'":
            fail(f"{key} must only be shown when employment_status_id is employed")

    model = data["registration_model"]
    if model.get("education_field") != "education_status_id" or model.get("employment_field") != "employment_status_id":
        fail("registration_model does not define independent status fields")
    if model.get("occupation_fields_condition") != "employment_status_id == 'WORK-EMPLOYED'":
        fail("occupation fields must depend only on employment status")
    if not model.get("allowed_combinations"):
        fail("allowed status combinations are missing")
    if data.get("organizations") not in ([], None):
        print("NOTE: organization records exist; verify membership and legal authority separately")

    print(f"OK: {len(countries)} countries, {len(data['categories'])} categories, {len(data['jobs'])} jobs")
    print(f"OK: {len(edu)} independent education statuses, {len(work)} independent employment statuses")
    print(f"OK: {len(fields)} ordered registration fields; employment fields are conditionally shown")
    print(f"Dataset version: {data['meta'].get('data_version')} / schema {data['meta'].get('schema_version')}")

if __name__ == "__main__":
    main()
