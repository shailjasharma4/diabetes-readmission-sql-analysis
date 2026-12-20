-- =====================================================================
-- cleaning.sql
-- Project : Hospital Readmission Analysis - Diabetic Patients
-- Dataset : UCI Diabetes 130-US Hospitals (1999-2008)
-- Database: PostgreSQL
-- Run order: 1) create raw table  2) import diabetic_data.csv
--            3) run the cleaning steps below
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. Raw table (all 50 columns, same order as diabetic_data.csv)
--    Import the CSV with pgAdmin: Import/Export Data (Header ON, Delimiter ,)
-- ---------------------------------------------------------------------
CREATE TABLE diabetic_data (
  encounter_id BIGINT,
  patient_nbr BIGINT,
  race TEXT,
  gender TEXT,
  age TEXT,
  weight TEXT,
  admission_type_id INT,
  discharge_disposition_id INT,
  admission_source_id INT,
  time_in_hospital INT,
  payer_code TEXT,
  medical_specialty TEXT,
  num_lab_procedures INT,
  num_procedures INT,
  num_medications INT,
  number_outpatient INT,
  number_emergency INT,
  number_inpatient INT,
  diag_1 TEXT,
  diag_2 TEXT,
  diag_3 TEXT,
  number_diagnoses INT,
  max_glu_serum TEXT,
  a1cresult TEXT,
  metformin TEXT,
  repaglinide TEXT,
  nateglinide TEXT,
  chlorpropamide TEXT,
  glimepiride TEXT,
  acetohexamide TEXT,
  glipizide TEXT,
  glyburide TEXT,
  tolbutamide TEXT,
  pioglitazone TEXT,
  rosiglitazone TEXT,
  acarbose TEXT,
  miglitol TEXT,
  troglitazone TEXT,
  tolazamide TEXT,
  examide TEXT,
  citoglipton TEXT,
  insulin TEXT,
  glyburide_metformin TEXT,
  glipizide_metformin TEXT,
  glimepiride_pioglitazone TEXT,
  metformin_rosiglitazone TEXT,
  metformin_pioglitazone TEXT,
  change TEXT,
  diabetesmed TEXT,
  readmitted TEXT
);


-- ---------------------------------------------------------------------
-- 2. Sanity check after import (expected: 101766 rows)
-- ---------------------------------------------------------------------
SELECT COUNT(*) FROM diabetic_data;


-- ---------------------------------------------------------------------
-- 3. Missing values: '?' is used as the placeholder in this dataset
-- ---------------------------------------------------------------------
SELECT
  COUNT(*) FILTER (WHERE race = '?')              AS race_missing,
  COUNT(*) FILTER (WHERE weight = '?')            AS weight_missing,
  COUNT(*) FILTER (WHERE payer_code = '?')        AS payer_missing,
  COUNT(*) FILTER (WHERE medical_specialty = '?') AS specialty_missing,
  COUNT(*) FILTER (WHERE diag_1 = '?')            AS diag1_missing
FROM diabetic_data;


-- ---------------------------------------------------------------------
-- 4. Clean table (raw table is left untouched)
--    - '?' converted to NULL
--    - weight dropped (almost entirely missing)
--    - invalid gender rows removed
--    - expired / hospice discharges removed (these patients cannot be
--      readmitted): discharge_disposition_id 11, 13, 14, 19, 20, 21
--    - readmit_30d flag added (1 if readmitted within 30 days)
-- ---------------------------------------------------------------------
CREATE TABLE diabetic_clean AS
SELECT
  encounter_id,
  patient_nbr,
  NULLIF(race, '?')               AS race,
  gender,
  age,
  admission_type_id,
  discharge_disposition_id,
  admission_source_id,
  time_in_hospital,
  NULLIF(payer_code, '?')         AS payer_code,
  NULLIF(medical_specialty, '?')  AS medical_specialty,
  num_lab_procedures,
  num_procedures,
  num_medications,
  number_outpatient,
  number_emergency,
  number_inpatient,
  NULLIF(diag_1, '?')             AS diag_1,
  NULLIF(diag_2, '?')             AS diag_2,
  NULLIF(diag_3, '?')             AS diag_3,
  number_diagnoses,
  max_glu_serum,
  a1cresult,
  insulin,
  change,
  diabetesmed,
  readmitted,
  CASE WHEN readmitted = '<30' THEN 1 ELSE 0 END AS readmit_30d
FROM diabetic_data
WHERE gender <> 'Unknown/Invalid'
  AND discharge_disposition_id NOT IN (11, 13, 14, 19, 20, 21);


-- ---------------------------------------------------------------------
-- 5. Check the clean table
--    Analysis is at encounter level (one patient can have many encounters)
-- ---------------------------------------------------------------------
SELECT
  COUNT(*)                                        AS total_encounters,
  COUNT(DISTINCT patient_nbr)                     AS unique_patients,
  ROUND(100.0 * SUM(readmit_30d) / COUNT(*), 2)   AS readmit_30d_pct
FROM diabetic_clean;


-- ---------------------------------------------------------------------
-- 6. View used by the Power BI dashboard
--    ICD-9 diagnosis codes grouped into broad categories
-- ---------------------------------------------------------------------
CREATE VIEW diabetic_dashboard AS
SELECT
  encounter_id,
  patient_nbr,
  COALESCE(race, 'Unknown') AS race,
  gender,
  age,
  CASE age
    WHEN '[0-10)'   THEN 1 WHEN '[10-20)' THEN 2 WHEN '[20-30)' THEN 3
    WHEN '[30-40)'  THEN 4 WHEN '[40-50)' THEN 5 WHEN '[50-60)' THEN 6
    WHEN '[60-70)'  THEN 7 WHEN '[70-80)' THEN 8 WHEN '[80-90)' THEN 9
    ELSE 10
  END AS age_order,
  time_in_hospital,
  COALESCE(payer_code, 'Unknown') AS payer,
  COALESCE(medical_specialty, 'Unknown') AS medical_specialty,
  num_medications,
  number_inpatient,
  number_diagnoses,
  CASE
    WHEN diag_1 LIKE '250%' THEN 'Diabetes'
    WHEN diag_1 ~ '^(39[0-9]|4[0-5][0-9]|785)' THEN 'Circulatory'
    WHEN diag_1 ~ '^(4[6-9][0-9]|5[01][0-9]|786)' THEN 'Respiratory'
    WHEN diag_1 ~ '^(5[2-7][0-9]|787)' THEN 'Digestive'
    WHEN diag_1 ~ '^(8[0-9][0-9]|9[0-9][0-9])' THEN 'Injury'
    WHEN diag_1 IS NULL THEN 'Unknown'
    ELSE 'Other'
  END AS diagnosis_group,
  readmitted,
  readmit_30d
FROM diabetic_clean;
