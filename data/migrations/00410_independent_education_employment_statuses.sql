-- Gate Wan migration 00410
-- Adds independent education and employment status dictionaries.
-- Existing legacy registration_status rows are intentionally retained.
-- Do not infer employment from the legacy value "student" or "school_student".

PRAGMA foreign_keys = ON;
BEGIN IMMEDIATE;

CREATE TABLE IF NOT EXISTS education_status (
  status_id TEXT PRIMARY KEY CHECK(status_id GLOB 'EDU-*'),
  key TEXT NOT NULL UNIQUE,
  sort_order INTEGER NOT NULL UNIQUE,
  emoji TEXT NOT NULL
) WITHOUT ROWID;

CREATE TABLE IF NOT EXISTS education_status_i18n (
  status_id TEXT NOT NULL REFERENCES education_status(status_id) ON DELETE CASCADE ON UPDATE CASCADE,
  lang TEXT NOT NULL REFERENCES language(code) ON UPDATE CASCADE,
  name TEXT NOT NULL CHECK(length(trim(name)) > 0),
  PRIMARY KEY(status_id, lang)
) WITHOUT ROWID;

CREATE TABLE IF NOT EXISTS employment_status (
  status_id TEXT PRIMARY KEY CHECK(status_id GLOB 'WORK-*'),
  key TEXT NOT NULL UNIQUE,
  sort_order INTEGER NOT NULL UNIQUE,
  emoji TEXT NOT NULL
) WITHOUT ROWID;

CREATE TABLE IF NOT EXISTS employment_status_i18n (
  status_id TEXT NOT NULL REFERENCES employment_status(status_id) ON DELETE CASCADE ON UPDATE CASCADE,
  lang TEXT NOT NULL REFERENCES language(code) ON UPDATE CASCADE,
  name TEXT NOT NULL CHECK(length(trim(name)) > 0),
  PRIMARY KEY(status_id, lang)
) WITHOUT ROWID;

INSERT OR IGNORE INTO education_status(status_id,key,sort_order,emoji) VALUES
 ('EDU-NOT-STUDENT','not_currently_studying',10,'📘'),
 ('EDU-UNIVERSITY-STUDENT','university_student',20,'🎓'),
 ('EDU-SCHOOL-STUDENT','school_student',30,'🎒');

INSERT OR IGNORE INTO education_status_i18n(status_id,lang,name) VALUES
 ('EDU-NOT-STUDENT','en','Not currently studying'),
 ('EDU-NOT-STUDENT','fa','در حال حاضر مشغول تحصیل نیست'),
 ('EDU-UNIVERSITY-STUDENT','en','University Student'),
 ('EDU-UNIVERSITY-STUDENT','fa','دانشجو'),
 ('EDU-SCHOOL-STUDENT','en','School Student'),
 ('EDU-SCHOOL-STUDENT','fa','دانش‌آموز');

INSERT OR IGNORE INTO employment_status(status_id,key,sort_order,emoji) VALUES
 ('WORK-EMPLOYED','employed',10,'💼'),
 ('WORK-UNEMPLOYED','unemployed',20,'🔎');

INSERT OR IGNORE INTO employment_status_i18n(status_id,lang,name) VALUES
 ('WORK-EMPLOYED','en','Employed'),
 ('WORK-EMPLOYED','fa','شاغل'),
 ('WORK-UNEMPLOYED','en','Unemployed'),
 ('WORK-UNEMPLOYED','fa','بیکار');

-- Replace only the form field definition rows; keep legacy status dictionaries.
DELETE FROM registration_form_field_hides;
DELETE FROM registration_form_field;

INSERT INTO registration_form_field(position,field_key,field_type,required,shown_if) VALUES
 (1,'country_iso2','select(country)',1,NULL),
 (2,'education_status_id','select(education_status)',1,NULL),
 (3,'employment_status_id','select(employment_status)',1,NULL),
 (4,'category_id','select(category by country)',1,"employment_status_id = 'WORK-EMPLOYED'"),
 (5,'job_id','select(job by category and country)',1,"employment_status_id = 'WORK-EMPLOYED'"),
 (6,'sub_job_id','select(sub_job by job and country)',0,"employment_status_id = 'WORK-EMPLOYED'"),
 (7,'org_type_id','select(allowed organization type)',1,"employment_status_id = 'WORK-EMPLOYED'"),
 (8,'economic_sector_id','select(allowed economic sector)',1,"employment_status_id = 'WORK-EMPLOYED'"),
 (9,'workplace_name','text',0,"employment_status_id = 'WORK-EMPLOYED'"),
 (10,'organization_id','select(registered organization)',0,"employment_status_id = 'WORK-EMPLOYED'"),
 (11,'employment_type_id','select(allowed employment type)',0,"employment_status_id = 'WORK-EMPLOYED'");

INSERT INTO meta(key,value) VALUES
 ('schema_version','4.1.0'),
 ('registration_status_model','independent_education_and_employment_v2')
ON CONFLICT(key) DO UPDATE SET value=excluded.value;

PRAGMA user_version = 410;
COMMIT;
