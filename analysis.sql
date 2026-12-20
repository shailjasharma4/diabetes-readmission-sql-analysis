-- =====================================================================
-- analysis.sql
-- Project : Hospital Readmission Analysis - Diabetic Patients
-- Database: PostgreSQL
-- Requires: tables/views created by cleaning.sql
-- Metric  : 30-day readmission rate = encounters with readmitted = '<30'
--           divided by all encounters (encounter level)
-- =====================================================================


-- ---------------------------------------------------------------------
-- Q1. Which age group has the highest 30-day readmission rate?
-- ---------------------------------------------------------------------
SELECT age,
       COUNT(*) AS encounters,
       ROUND(100.0 * SUM(readmit_30d) / COUNT(*), 2) AS readmit_30d_pct
FROM diabetic_clean
GROUP BY age
ORDER BY age;


-- ---------------------------------------------------------------------
-- Q2. Which ICD-9 diagnosis group drives the most visits, and what is
--     its readmission rate?
-- ---------------------------------------------------------------------
WITH grouped AS (
  SELECT
    CASE
      WHEN diag_1 LIKE '250%' THEN 'Diabetes'
      WHEN diag_1 ~ '^(39[0-9]|4[0-5][0-9]|785)' THEN 'Circulatory'
      WHEN diag_1 ~ '^(4[6-9][0-9]|5[01][0-9]|786)' THEN 'Respiratory'
      WHEN diag_1 ~ '^(5[2-7][0-9]|787)' THEN 'Digestive'
      WHEN diag_1 ~ '^(8[0-9][0-9]|9[0-9][0-9])' THEN 'Injury'
      WHEN diag_1 ~ '^(71[0-9]|72[0-9]|73[0-9])' THEN 'Musculoskeletal'
      WHEN diag_1 ~ '^(58[0-9]|59[0-9]|6[01][0-9]|62[0-9]|788)' THEN 'Genitourinary'
      WHEN diag_1 ~ '^(1[4-9][0-9]|2[0-3][0-9])' THEN 'Neoplasms'
      WHEN diag_1 IS NULL THEN 'Unknown'
      ELSE 'Other'
    END AS diagnosis_group,
    readmit_30d
  FROM diabetic_clean
)
SELECT diagnosis_group,
       COUNT(*) AS encounters,
       ROUND(100.0 * SUM(readmit_30d) / COUNT(*), 2) AS readmit_30d_pct
FROM grouped
GROUP BY diagnosis_group
ORDER BY encounters DESC;


-- ---------------------------------------------------------------------
-- Q3. Does a longer hospital stay go with a higher readmission rate?
-- ---------------------------------------------------------------------
SELECT time_in_hospital AS days_in_hospital,
       COUNT(*) AS encounters,
       ROUND(100.0 * SUM(readmit_30d) / COUNT(*), 2) AS readmit_30d_pct
FROM diabetic_clean
GROUP BY time_in_hospital
ORDER BY time_in_hospital;


-- ---------------------------------------------------------------------
-- Q4. Which medical specialties have the highest readmission rate?
--     (CTE + window function; specialties with 100+ encounters only)
-- ---------------------------------------------------------------------
WITH spec AS (
  SELECT medical_specialty,
         COUNT(*) AS encounters,
         ROUND(100.0 * SUM(readmit_30d) / COUNT(*), 2) AS readmit_pct
  FROM diabetic_clean
  WHERE medical_specialty IS NOT NULL
  GROUP BY medical_specialty
  HAVING COUNT(*) >= 100
)
SELECT *,
       RANK() OVER (ORDER BY readmit_pct DESC) AS risk_rank
FROM spec
ORDER BY risk_rank;


-- ---------------------------------------------------------------------
-- Q5. How are encounters and readmissions distributed across payers?
--     (window function for share of total; missing payer shown as Unknown)
-- ---------------------------------------------------------------------
SELECT COALESCE(payer_code, 'Unknown') AS payer,
       COUNT(*) AS encounters,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS share_pct,
       ROUND(100.0 * SUM(readmit_30d) / COUNT(*), 2) AS readmit_30d_pct
FROM diabetic_clean
GROUP BY payer_code
ORDER BY encounters DESC;


-- ---------------------------------------------------------------------
-- Q6. How does readmission change with prior inpatient visits?
-- ---------------------------------------------------------------------
SELECT CASE WHEN number_inpatient >= 4 THEN '4+'
            ELSE number_inpatient::text END AS prior_inpatient_visits,
       COUNT(*) AS encounters,
       ROUND(100.0 * SUM(readmit_30d) / COUNT(*), 2) AS readmit_30d_pct
FROM diabetic_clean
GROUP BY 1
ORDER BY 1;
