# Hospital Readmission Analysis: Diabetic Patients

## Problem
Hospitals face penalties for high 30-day readmissions. This project
analyzes which patient groups are readmitted within 30 days of discharge.

## Dataset
UCI Diabetes 130-US Hospitals (1999-2008), ~101K encounters.
Source: UCI Machine Learning Repository.
Note: diagnoses use ICD-9 codes (ICD-10 is the current standard).

## Tools
PostgreSQL, Power BI, Git/GitHub

## Data Cleaning
- Converted `?` placeholders to NULL
- Dropped `weight` (almost entirely missing)
- Removed expired/hospice discharges (they cannot be readmitted) and
  invalid gender rows: 101,766 -> 99,340 encounters
- Grouped ICD-9 diagnosis codes into broad categories

## Key Findings
- Overall 30-day readmission rate: 11.39%; average stay: 4.38 days
- Readmission rises steadily with prior inpatient visits:
  8.6% (0 visits), 13.3% (1), 17.9% (2), 21.0% (3), 32.0% (5)
- Longer stays have higher rates: 8.4% (1 day) vs 14-15% (8-10 days)
- Diabetes as primary diagnosis: 13.1%, vs 10.1% for respiratory
- Gender and race show little difference (about 11-12%)
- Payer differences among large payers are small (about 9-12%)

## Limitations
- Analysis is at encounter level (~70K unique patients)
- Payer is missing for ~40% and specialty for ~49% of encounters
- "Other" holds ~31% of diagnoses (simple ICD-9 grouping)
- Groups with fewer than 100 encounters are not compared
- Results are associations, not causes

## Dashboard
![Dashboard](dashboard_screenshot.png)

## Files
- `cleaning.sql`: table creation and cleaning
- `analysis.sql`: business questions (CTEs, window functions, aggregations)
- `diabetes_readmission_dashboard.pbix`: Power BI dashboard
