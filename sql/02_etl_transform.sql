INSERT INTO cdm_source VALUES (
    'MIMIC-IV to OMOP CDM v5.4 (DuckDB)',
    'MIMIC-IV-OMOP',
    'Academic EHR Data Warehouse Project',
    'Reproducible MIMIC-IV to OMOP CDM v5.4 transformation in DuckDB.',
    'https://physionet.org/content/mimiciv/',
    'https://github.com/OHDSI/MIMIC',
    DATE '2023-01-01',
    CURRENT_DATE,
    'v5.4',
    756265,
    'v2024.08'
);

WITH adm_demographics AS (
    SELECT subject_id, FIRST(race ORDER BY admittime DESC) AS latest_race
    FROM src_admissions
    GROUP BY subject_id
)
INSERT INTO person
SELECT
    CAST(p.subject_id AS BIGINT),
    CASE UPPER(TRIM(p.gender))
        WHEN 'M' THEN 8507
        WHEN 'F' THEN 8532
        ELSE 0
    END,
    CAST(p.anchor_year - p.anchor_age AS INTEGER),
    NULL, NULL, NULL,
    CASE
        WHEN d.latest_race LIKE 'WHITE%' THEN 8527
        WHEN d.latest_race LIKE 'BLACK%' THEN 8516
        WHEN d.latest_race LIKE 'ASIAN%' THEN 8515
        ELSE 0
    END,
    CASE
        WHEN d.latest_race LIKE 'HISPANIC%' THEN 38003563
        WHEN d.latest_race IN ('UNKNOWN', 'UNABLE TO OBTAIN', 'PATIENT DECLINED TO ANSWER') OR d.latest_race IS NULL THEN 0
        ELSE 38003564
    END,
    NULL, NULL, NULL,
    CAST(p.subject_id AS VARCHAR),
    p.gender,
    0,
    d.latest_race,
    0,
    d.latest_race,
    0
FROM src_patients p
LEFT JOIN adm_demographics d ON p.subject_id = d.subject_id;

WITH adm_death AS (
    SELECT subject_id, MAX(CAST(deathtime AS TIMESTAMP)) AS deathtime
    FROM src_admissions
    WHERE deathtime IS NOT NULL
    GROUP BY subject_id
)
INSERT INTO death
SELECT
    CAST(p.subject_id AS BIGINT),
    COALESCE(CAST(a.deathtime AS DATE), CAST(p.dod AS DATE)),
    a.deathtime,
    32817,
    0,
    NULL,
    0
FROM src_patients p
LEFT JOIN adm_death a ON p.subject_id = a.subject_id
WHERE p.dod IS NOT NULL OR a.deathtime IS NOT NULL;

INSERT INTO visit_occurrence
SELECT
    CAST(hadm_id AS BIGINT),
    CAST(subject_id AS BIGINT),
    CASE
        WHEN admission_type IN ('EW EMER.', 'DIRECT EMER.') THEN 9203
        WHEN admission_type IN ('AMBULATORY OBSERVATION') THEN 9202
        ELSE 9201
    END,
    CAST(CAST(admittime AS TIMESTAMP) AS DATE),
    CAST(admittime AS TIMESTAMP),
    CAST(CAST(dischtime AS TIMESTAMP) AS DATE),
    CAST(dischtime AS TIMESTAMP),
    32817,
    NULL, NULL,
    CAST(hadm_id AS VARCHAR) || '|' || admission_type,
    0,
    0, admission_location,
    0, discharge_location,
    LAG(CAST(hadm_id AS BIGINT)) OVER (PARTITION BY subject_id ORDER BY CAST(admittime AS TIMESTAMP))
FROM src_admissions;

WITH all_dates AS (
    SELECT subject_id, CAST(admittime AS DATE) AS dt FROM src_admissions
    UNION ALL SELECT subject_id, CAST(dischtime AS DATE) FROM src_admissions
    UNION ALL SELECT subject_id, CAST(charttime AS DATE) FROM src_labevents
    UNION ALL SELECT subject_id, CAST(chartdate AS DATE) FROM src_omr
    UNION ALL SELECT subject_id, CAST(starttime AS DATE) FROM src_prescriptions WHERE starttime IS NOT NULL
    UNION ALL SELECT subject_id, CAST(chartdate AS DATE) FROM src_procedures_icd WHERE chartdate IS NOT NULL
)
INSERT INTO observation_period
SELECT
    ROW_NUMBER() OVER (ORDER BY subject_id),
    CAST(subject_id AS BIGINT),
    MIN(dt),
    MAX(dt),
    32817
FROM all_dates
WHERE dt IS NOT NULL
GROUP BY subject_id;

INSERT INTO condition_occurrence
SELECT
    ROW_NUMBER() OVER (ORDER BY d.subject_id, d.hadm_id, d.seq_num),
    CAST(d.subject_id AS BIGINT),
    COALESCE(m.target_concept_id, 0),
    CAST(CAST(a.admittime AS TIMESTAMP) AS DATE),
    CAST(a.admittime AS TIMESTAMP),
    CAST(CAST(a.dischtime AS TIMESTAMP) AS DATE),
    CAST(a.dischtime AS TIMESTAMP),
    32817,
    CASE WHEN d.seq_num = 1 THEN 32902 ELSE 32908 END,
    NULL, NULL,
    CAST(d.hadm_id AS BIGINT),
    NULL,
    TRIM(d.icd_code) || '_v' || CAST(d.icd_version AS VARCHAR)
        || COALESCE(':' || dd.long_title, ''),
    0,
    CAST(d.seq_num AS VARCHAR)
FROM src_diagnoses_icd d
JOIN src_admissions a ON d.hadm_id = a.hadm_id
LEFT JOIN src_d_icd_diagnoses dd
    ON TRIM(CAST(d.icd_code AS VARCHAR)) = TRIM(CAST(dd.icd_code AS VARCHAR))
   AND CAST(d.icd_version AS INTEGER) = CAST(dd.icd_version AS INTEGER)
LEFT JOIN source_to_concept_map m
    ON m.source_vocabulary_id = 'MIMIC_CONDITIONS'
   AND m.source_code = TRIM(d.icd_code) || '_v' || CAST(d.icd_version AS VARCHAR);

INSERT INTO procedure_occurrence
SELECT
    ROW_NUMBER() OVER (ORDER BY pr.subject_id, pr.hadm_id, pr.seq_num),
    CAST(pr.subject_id AS BIGINT),
    0,
    COALESCE(CAST(pr.chartdate AS DATE), CAST(CAST(a.admittime AS TIMESTAMP) AS DATE)),
    COALESCE(CAST(pr.chartdate AS TIMESTAMP), CAST(a.admittime AS TIMESTAMP)),
    32817,
    0,
    1,
    NULL,
    CAST(pr.hadm_id AS BIGINT),
    NULL,
    TRIM(pr.icd_code) || '_v' || CAST(pr.icd_version AS VARCHAR)
        || COALESCE(':' || dp.long_title, ''),
    0,
    NULL
FROM src_procedures_icd pr
JOIN src_admissions a ON pr.hadm_id = a.hadm_id
LEFT JOIN src_d_icd_procedures dp
    ON TRIM(CAST(pr.icd_code AS VARCHAR)) = TRIM(CAST(dp.icd_code AS VARCHAR))
   AND CAST(pr.icd_version AS INTEGER) = CAST(dp.icd_version AS INTEGER);

INSERT INTO drug_exposure
SELECT
    ROW_NUMBER() OVER (ORDER BY p.subject_id, p.starttime, p.pharmacy_id, p.poe_seq),
    CAST(p.subject_id AS BIGINT),
    COALESCE(m.target_concept_id, 0),
    COALESCE(CAST(CAST(p.starttime AS TIMESTAMP) AS DATE), CAST(CAST(a.admittime AS TIMESTAMP) AS DATE)),
    COALESCE(CAST(p.starttime AS TIMESTAMP), CAST(a.admittime AS TIMESTAMP)),
    COALESCE(CAST(CAST(p.stoptime AS TIMESTAMP) AS DATE), CAST(CAST(p.starttime AS TIMESTAMP) AS DATE), CAST(CAST(a.dischtime AS TIMESTAMP) AS DATE)),
    COALESCE(CAST(p.stoptime AS TIMESTAMP), CAST(p.starttime AS TIMESTAMP)),
    CAST(CAST(p.stoptime AS TIMESTAMP) AS DATE),
    32838,
    NULL, NULL,
    TRY_CAST(p.dose_val_rx AS DOUBLE),
    NULL,
    p.prod_strength,
    0,
    NULL, NULL,
    CAST(p.hadm_id AS BIGINT),
    NULL,
    COALESCE(m.source_code || ':', '') || COALESCE(p.drug, ''),
    0,
    p.route,
    p.dose_unit_rx
FROM src_prescriptions p
LEFT JOIN src_admissions a ON p.hadm_id = a.hadm_id
LEFT JOIN source_to_concept_map m
    ON m.source_vocabulary_id = 'MIMIC_DRUGS'
   AND LOWER(TRIM(m.source_code_description)) = LOWER(TRIM(p.drug));

WITH lab_measurements AS (
    SELECT
        CAST(l.subject_id AS BIGINT) AS person_id,
        COALESCE(m.target_concept_id, 0) AS measurement_concept_id,
        CAST(CAST(l.charttime AS TIMESTAMP) AS DATE) AS measurement_date,
        CAST(l.charttime AS TIMESTAMP) AS measurement_datetime,
        STRFTIME(CAST(l.charttime AS TIMESTAMP), '%H:%M:%S') AS measurement_time,
        32856 AS measurement_type_concept_id,
        CASE
            WHEN TRIM(l.value) LIKE '<%' THEN 4171756
            WHEN TRIM(l.value) LIKE '>%' THEN 4172704
            ELSE 4172703
        END AS operator_concept_id,
        CAST(l.valuenum AS DOUBLE) AS value_as_number,
        CASE UPPER(TRIM(l.value))
            WHEN 'NEG' THEN 9189 WHEN 'NEGATIVE' THEN 9189
            WHEN 'TR' THEN 9192
            WHEN 'POS' THEN 9191 WHEN 'POSITIVE' THEN 9191
            ELSE 0
        END AS value_as_concept_id,
        CASE
            WHEN l.valuenum IS NULL THEN 0
            ELSE COALESCE(u_override.unit_concept_id, u_std.unit_concept_id, 0)
        END AS unit_concept_id,
        CAST(l.ref_range_lower AS DOUBLE) AS range_low,
        CAST(l.ref_range_upper AS DOUBLE) AS range_high,
        NULL::BIGINT AS provider_id,
        CAST(l.hadm_id AS BIGINT) AS visit_occurrence_id,
        NULL::BIGINT AS visit_detail_id,
        CAST(l.itemid AS VARCHAR) || COALESCE(':' || d.label, '') AS measurement_source_value,
        0 AS measurement_source_concept_id,
        l.valueuom AS unit_source_value,
        0 AS unit_source_concept_id,
        l.value AS value_source_value,
        NULL::BIGINT AS measurement_event_id,
        NULL::INTEGER AS meas_event_field_concept_id
    FROM src_labevents l
    LEFT JOIN src_d_labitems d ON l.itemid = d.itemid
    LEFT JOIN source_to_concept_map m
        ON m.source_vocabulary_id = 'MIMIC_LABEVENTS'
       AND m.source_code = CAST(l.itemid AS VARCHAR)
    LEFT JOIN ucum_unit_map u_override ON u_override.itemid_override = l.itemid
    LEFT JOIN ucum_unit_map u_std
        ON u_std.itemid_override IS NULL
       AND u_std.source_unit = LOWER(TRIM(l.valueuom))
),
omr_normalized AS (
    SELECT subject_id, chartdate, result_name, result_value,
        CASE result_name
            WHEN 'Weight (Lbs)' THEN 'OMR_WEIGHT_LBS'
            WHEN 'BMI (kg/m2)'  THEN 'OMR_BMI'
            WHEN 'Height (Inches)' THEN 'OMR_HEIGHT_IN'
        END AS map_code,
        TRY_CAST(result_value AS DOUBLE) AS num_val,
        CASE result_name
            WHEN 'Weight (Lbs)' THEN 'lbs'
            WHEN 'BMI (kg/m2)'  THEN 'kg/m2'
            WHEN 'Height (Inches)' THEN 'in'
        END AS raw_unit
    FROM src_omr
    WHERE result_name IN ('Weight (Lbs)', 'BMI (kg/m2)', 'Height (Inches)')

    UNION ALL

    SELECT subject_id, chartdate, result_name, result_value,
        CASE result_name
            WHEN 'Blood Pressure Lying' THEN 'OMR_BP_LYING'
            WHEN 'Blood Pressure Sitting' THEN 'OMR_BP_SITTING'
            WHEN 'Blood Pressure Standing (1 min)' THEN 'OMR_BP_STANDING_1MIN'
            WHEN 'Blood Pressure Standing (3 mins)' THEN 'OMR_BP_STANDING_3MINS'
        END,
        NULL::DOUBLE, 'mmHg'
    FROM src_omr
    WHERE result_name IN ('Blood Pressure Lying', 'Blood Pressure Sitting', 'Blood Pressure Standing (1 min)', 'Blood Pressure Standing (3 mins)')

    UNION ALL

    SELECT subject_id, chartdate, result_name || ' (Systolic)', result_value,
        'OMR_BP_SYS', TRY_CAST(SPLIT_PART(result_value, '/', 1) AS DOUBLE), 'mmHg'
    FROM src_omr WHERE result_name = 'Blood Pressure'

    UNION ALL

    SELECT subject_id, chartdate, result_name || ' (Diastolic)', result_value,
        'OMR_BP_DIA', TRY_CAST(SPLIT_PART(result_value, '/', 2) AS DOUBLE), 'mmHg'
    FROM src_omr WHERE result_name = 'Blood Pressure'
),
omr_measurements AS (
    SELECT
        CAST(o.subject_id AS BIGINT),
        COALESCE(m.target_concept_id, 0),
        CAST(o.chartdate AS DATE),
        CAST(o.chartdate AS TIMESTAMP),
        '00:00:00',
        32817,
        4172703,
        o.num_val,
        0,
        COALESCE(u.unit_concept_id, 0),
        NULL::DOUBLE, NULL::DOUBLE,
        NULL::BIGINT,
        (
            SELECT CAST(a.hadm_id AS BIGINT)
            FROM src_admissions a
            WHERE a.subject_id = o.subject_id
              AND CAST(o.chartdate AS DATE) BETWEEN CAST(a.admittime AS DATE) AND CAST(a.dischtime AS DATE)
            ORDER BY a.admittime DESC
            LIMIT 1
        ),
        NULL::BIGINT,
        o.map_code || ':' || o.result_name,
        0,
        o.raw_unit,
        0,
        o.result_value,
        NULL::BIGINT, NULL::INTEGER
    FROM omr_normalized o
    LEFT JOIN source_to_concept_map m
        ON m.source_vocabulary_id = 'MIMIC_MEASURE'
       AND m.source_code = o.map_code
    LEFT JOIN ucum_unit_map u
        ON u.itemid_override IS NULL
       AND u.source_unit = LOWER(TRIM(o.raw_unit))
),
combined_measurements AS (
    SELECT * FROM lab_measurements
    UNION ALL
    SELECT * FROM omr_measurements
)
INSERT INTO measurement
SELECT ROW_NUMBER() OVER (ORDER BY person_id, measurement_datetime, measurement_source_value), *
FROM combined_measurements;

WITH drg_obs AS (
    SELECT
        CAST(d.subject_id AS BIGINT) AS person_id,
        0 AS observation_concept_id,
        CAST(CAST(a.dischtime AS TIMESTAMP) AS DATE) AS observation_date,
        CAST(a.dischtime AS TIMESTAMP) AS observation_datetime,
        32817 AS observation_type_concept_id,
        NULL::DOUBLE AS value_as_number,
        d.description AS value_as_string,
        0 AS value_as_concept_id,
        NULL AS qualifier_concept_id,
        0 AS unit_concept_id,
        NULL::BIGINT AS provider_id,
        CAST(d.hadm_id AS BIGINT) AS visit_occurrence_id,
        NULL::BIGINT AS visit_detail_id,
        'DRG_' || d.drg_type || ':' || CAST(d.drg_code AS VARCHAR) AS observation_source_value,
        0 AS observation_source_concept_id,
        NULL AS unit_source_value,
        NULL AS qualifier_source_value,
        d.description AS value_source_value,
        NULL::BIGINT AS observation_event_id,
        NULL::INTEGER AS obs_event_field_concept_id
    FROM src_drgcodes d
    JOIN src_admissions a ON d.hadm_id = a.hadm_id
),
adm_obs AS (
    SELECT
        CAST(subject_id AS BIGINT),
        4052017,
        CAST(CAST(admittime AS TIMESTAMP) AS DATE),
        CAST(admittime AS TIMESTAMP),
        32817,
        NULL::DOUBLE,
        marital_status,
        0,
        NULL,
        0,
        NULL::BIGINT,
        CAST(hadm_id AS BIGINT),
        NULL::BIGINT,
        'MARITAL_STATUS',
        0,
        NULL,
        NULL,
        marital_status,
        NULL::BIGINT, NULL::INTEGER
    FROM src_admissions
    WHERE marital_status IS NOT NULL
),
all_obs AS (
    SELECT * FROM drg_obs UNION ALL SELECT * FROM adm_obs
)
INSERT INTO observation
SELECT ROW_NUMBER() OVER (ORDER BY person_id, observation_datetime, observation_source_value), *
FROM all_obs;
