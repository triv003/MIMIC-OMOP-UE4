CREATE OR REPLACE TABLE source_to_concept_map (
    source_code             VARCHAR,
    source_vocabulary_id    VARCHAR,
    source_code_description VARCHAR,
    target_concept_id       INTEGER,
    target_vocabulary_id    VARCHAR
);

CREATE OR REPLACE TABLE ucum_unit_map (
    source_unit             VARCHAR,
    itemid_override         INTEGER,
    unit_concept_id         INTEGER,
    ucum_code               VARCHAR
);

CREATE OR REPLACE TABLE cdm_source (
    cdm_source_name                 VARCHAR NOT NULL,
    cdm_source_abbreviation         VARCHAR NOT NULL,
    cdm_holder                      VARCHAR NOT NULL,
    source_description              VARCHAR,
    source_documentation_reference  VARCHAR,
    cdm_etl_reference               VARCHAR,
    source_release_date             DATE NOT NULL,
    cdm_release_date                DATE NOT NULL,
    cdm_version                     VARCHAR,
    cdm_version_concept_id          INTEGER NOT NULL,
    vocabulary_version              VARCHAR NOT NULL
);

CREATE OR REPLACE TABLE person (
    person_id                   BIGINT NOT NULL PRIMARY KEY,
    gender_concept_id           INTEGER NOT NULL,
    year_of_birth               INTEGER NOT NULL,
    month_of_birth              INTEGER,
    day_of_birth                INTEGER,
    birth_datetime              TIMESTAMP,
    race_concept_id             INTEGER NOT NULL,
    ethnicity_concept_id        INTEGER NOT NULL,
    location_id                 BIGINT,
    provider_id                 BIGINT,
    care_site_id                BIGINT,
    person_source_value         VARCHAR,
    gender_source_value         VARCHAR,
    gender_source_concept_id    INTEGER,
    race_source_value           VARCHAR,
    race_source_concept_id      INTEGER,
    ethnicity_source_value      VARCHAR,
    ethnicity_source_concept_id INTEGER
);

CREATE OR REPLACE TABLE death (
    person_id               BIGINT NOT NULL PRIMARY KEY,
    death_date              DATE NOT NULL,
    death_datetime          TIMESTAMP,
    death_type_concept_id   INTEGER NOT NULL,
    cause_concept_id        INTEGER,
    cause_source_value      VARCHAR,
    cause_source_concept_id INTEGER
);

CREATE OR REPLACE TABLE observation_period (
    observation_period_id           BIGINT NOT NULL PRIMARY KEY,
    person_id                       BIGINT NOT NULL,
    observation_period_start_date   DATE NOT NULL,
    observation_period_end_date     DATE NOT NULL,
    period_type_concept_id          INTEGER NOT NULL
);

CREATE OR REPLACE TABLE visit_occurrence (
    visit_occurrence_id             BIGINT NOT NULL PRIMARY KEY,
    person_id                       BIGINT NOT NULL,
    visit_concept_id                INTEGER NOT NULL,
    visit_start_date                DATE NOT NULL,
    visit_start_datetime            TIMESTAMP,
    visit_end_date                  DATE NOT NULL,
    visit_end_datetime              TIMESTAMP,
    visit_type_concept_id           INTEGER NOT NULL,
    provider_id                     BIGINT,
    care_site_id                    BIGINT,
    visit_source_value              VARCHAR,
    visit_source_concept_id         INTEGER,
    admitted_from_concept_id        INTEGER,
    admitted_from_source_value      VARCHAR,
    discharged_to_concept_id        INTEGER,
    discharged_to_source_value      VARCHAR,
    preceding_visit_occurrence_id   BIGINT
);

CREATE OR REPLACE TABLE condition_occurrence (
    condition_occurrence_id         BIGINT NOT NULL PRIMARY KEY,
    person_id                       BIGINT NOT NULL,
    condition_concept_id            INTEGER NOT NULL,
    condition_start_date            DATE NOT NULL,
    condition_start_datetime        TIMESTAMP,
    condition_end_date              DATE,
    condition_end_datetime          TIMESTAMP,
    condition_type_concept_id       INTEGER NOT NULL,
    condition_status_concept_id     INTEGER,
    stop_reason                     VARCHAR,
    provider_id                     BIGINT,
    visit_occurrence_id             BIGINT,
    visit_detail_id                 BIGINT,
    condition_source_value          VARCHAR,
    condition_source_concept_id     INTEGER,
    condition_status_source_value   VARCHAR
);

CREATE OR REPLACE TABLE procedure_occurrence (
    procedure_occurrence_id         BIGINT NOT NULL PRIMARY KEY,
    person_id                       BIGINT NOT NULL,
    procedure_concept_id            INTEGER NOT NULL,
    procedure_date                  DATE NOT NULL,
    procedure_datetime              TIMESTAMP,
    procedure_type_concept_id       INTEGER NOT NULL,
    modifier_concept_id             INTEGER,
    quantity                        INTEGER,
    provider_id                     BIGINT,
    visit_occurrence_id             BIGINT,
    visit_detail_id                 BIGINT,
    procedure_source_value          VARCHAR,
    procedure_source_concept_id     INTEGER,
    modifier_source_value           VARCHAR
);

CREATE OR REPLACE TABLE drug_exposure (
    drug_exposure_id                BIGINT NOT NULL PRIMARY KEY,
    person_id                       BIGINT NOT NULL,
    drug_concept_id                 INTEGER NOT NULL,
    drug_exposure_start_date        DATE NOT NULL,
    drug_exposure_start_datetime    TIMESTAMP,
    drug_exposure_end_date          DATE NOT NULL,
    drug_exposure_end_datetime      TIMESTAMP,
    verbatim_end_date               DATE,
    drug_type_concept_id            INTEGER NOT NULL,
    stop_reason                     VARCHAR,
    refills                         INTEGER,
    quantity                        DOUBLE,
    days_supply                     INTEGER,
    sig                             VARCHAR,
    route_concept_id                INTEGER,
    lot_number                      VARCHAR,
    provider_id                     BIGINT,
    visit_occurrence_id             BIGINT,
    visit_detail_id                 BIGINT,
    drug_source_value               VARCHAR,
    drug_source_concept_id          INTEGER,
    route_source_value              VARCHAR,
    dose_unit_source_value          VARCHAR
);

CREATE OR REPLACE TABLE measurement (
    measurement_id                  BIGINT NOT NULL PRIMARY KEY,
    person_id                       BIGINT NOT NULL,
    measurement_concept_id          INTEGER NOT NULL,
    measurement_date                DATE NOT NULL,
    measurement_datetime            TIMESTAMP,
    measurement_time                VARCHAR,
    measurement_type_concept_id     INTEGER NOT NULL,
    operator_concept_id             INTEGER,
    value_as_number                 DOUBLE,
    value_as_concept_id             INTEGER,
    unit_concept_id                 INTEGER,
    range_low                       DOUBLE,
    range_high                      DOUBLE,
    provider_id                     BIGINT,
    visit_occurrence_id             BIGINT,
    visit_detail_id                 BIGINT,
    measurement_source_value        VARCHAR,
    measurement_source_concept_id   INTEGER,
    unit_source_value               VARCHAR,
    unit_source_concept_id          INTEGER,
    value_source_value              VARCHAR,
    measurement_event_id            BIGINT,
    meas_event_field_concept_id     INTEGER
);

CREATE OR REPLACE TABLE observation (
    observation_id                  BIGINT NOT NULL PRIMARY KEY,
    person_id                       BIGINT NOT NULL,
    observation_concept_id          INTEGER NOT NULL,
    observation_date                DATE NOT NULL,
    observation_datetime            TIMESTAMP,
    observation_type_concept_id     INTEGER NOT NULL,
    value_as_number                 DOUBLE,
    value_as_string                 VARCHAR,
    value_as_concept_id             INTEGER,
    qualifier_concept_id            INTEGER,
    unit_concept_id                 INTEGER,
    provider_id                     BIGINT,
    visit_occurrence_id             BIGINT,
    visit_detail_id                 BIGINT,
    observation_source_value        VARCHAR,
    observation_source_concept_id   INTEGER,
    unit_source_value               VARCHAR,
    qualifier_source_value          VARCHAR,
    value_source_value              VARCHAR,
    observation_event_id            BIGINT,
    obs_event_field_concept_id      INTEGER
);

INSERT INTO source_to_concept_map VALUES
    -- Conditions (12)
    ('E1122_v10',  'MIMIC_CONDITIONS', 'ICD-10 Diagnosis Code E1122',  43531578, 'SNOMED'),
    ('25000_v9',   'MIMIC_CONDITIONS', 'ICD-9 Diagnosis Code 25000',    201826,   'SNOMED'),
    ('E11649_v10', 'MIMIC_CONDITIONS', 'ICD-10 Diagnosis Code E11649', 45757363, 'SNOMED'),
    ('25012_v9',   'MIMIC_CONDITIONS', 'ICD-9 Diagnosis Code 25012',    443727,   'SNOMED'),
    ('E11621_v10', 'MIMIC_CONDITIONS', 'ICD-10 Diagnosis Code E11621', 43530690, 'SNOMED'),
    ('25062_v9',   'MIMIC_CONDITIONS', 'ICD-9 Diagnosis Code 25062',    4044391,  'SNOMED'),
    ('25002_v9',   'MIMIC_CONDITIONS', 'ICD-9 Diagnosis Code 25002',    201820,   'SNOMED'),
    ('Z794_v10',   'MIMIC_CONDITIONS', 'ICD-10 Diagnosis Code Z794',   46272451, 'SNOMED'),
    ('E1165_v10',  'MIMIC_CONDITIONS', 'ICD-10 Diagnosis Code E1165',  37016349, 'SNOMED'),
    ('E119_v10',   'MIMIC_CONDITIONS', 'ICD-10 Diagnosis Code E119',   201826,   'SNOMED'),
    ('E1152_v10',  'MIMIC_CONDITIONS', 'ICD-10 Diagnosis Code E1152',  4222876,  'SNOMED'),
    ('E1142_v10',  'MIMIC_CONDITIONS', 'ICD-10 Diagnosis Code E1142',  37017432, 'SNOMED'),

    -- Drugs (12)
    ('RX_07', 'MIMIC_DRUGS', 'GlipiZIDE',                                  1560171,  'RxNorm'),
    ('RX_09', 'MIMIC_DRUGS', 'GlyBURIDE',                                  1559684,  'RxNorm'),
    ('RX_01', 'MIMIC_DRUGS', 'Insulin',                                    1596977,  'RxNorm'),
    ('RX_02', 'MIMIC_DRUGS', 'Glucagon',                                   1560278,  'RxNorm'),
    ('RX_06', 'MIMIC_DRUGS', 'GlipiZIDE XL',                               1560171,  'RxNorm'),
    ('RX_04', 'MIMIC_DRUGS', 'MetFORMIN (Glucophage)',                     40063356, 'RxNorm'),
    ('RX_03', 'MIMIC_DRUGS', 'Insulin Human Regular',                      21047409, 'RxNorm Extension'),
    ('RX_11', 'MIMIC_DRUGS', 'Insulin Regular Human (U-500)',              21047409, 'RxNorm Extension'),
    ('RX_12', 'MIMIC_DRUGS', 'MetFORMIN XR (Glucophage XR)',               42943015, 'RxNorm Extension'),
    ('RX_05', 'MIMIC_DRUGS', 'Insulin (Regular) for Hyperkalemia',         36307548, 'LOINC'),
    ('RX_10', 'MIMIC_DRUGS', 'Insulin Glargine  (CVICU Protocol)',         1502905,  'RxNorm'),
    ('RX_08', 'MIMIC_DRUGS', 'Insulin Pump (Self Administering Medication)',3655127,  'SNOMED'),

    -- Labs (15)
    ('50931', 'MIMIC_LABEVENTS', 'Glucose (Blood)',                        3004501, 'LOINC'),
    ('50809', 'MIMIC_LABEVENTS', 'Glucose (Blood)',                        3000483, 'LOINC'),
    ('51478', 'MIMIC_LABEVENTS', 'Glucose (Urine)',                        3020399, 'LOINC'),
    ('50852', 'MIMIC_LABEVENTS', '% Hemoglobin A1c (Blood)',               3000963, 'LOINC'),
    ('50912', 'MIMIC_LABEVENTS', 'Creatinine (Blood)',                     3016723, 'LOINC'),
    ('51006', 'MIMIC_LABEVENTS', 'Urea Nitrogen (Blood)',                  3013682, 'LOINC'),
    ('50904', 'MIMIC_LABEVENTS', 'Cholesterol, HDL (Blood)',               3007070, 'LOINC'),
    ('50820', 'MIMIC_LABEVENTS', 'pH (Blood)',                             3010421, 'LOINC'),
    ('50868', 'MIMIC_LABEVENTS', 'Anion Gap (Blood)',                      3037278, 'LOINC'),
    ('51000', 'MIMIC_LABEVENTS', 'Triglycerides (Blood)',                  3022192, 'LOINC'),
    ('51484', 'MIMIC_LABEVENTS', 'Ketone (Urine)',                         3023539, 'LOINC'),
    ('50905', 'MIMIC_LABEVENTS', 'Cholesterol, LDL, Calculated (Blood)',   3028288, 'LOINC'),
    ('50813', 'MIMIC_LABEVENTS', 'Lactate (Blood)',                        3047181, 'LOINC'),
    ('50882', 'MIMIC_LABEVENTS', 'Bicarbonate (Blood)',                    3016293, 'LOINC'),
    ('51070', 'MIMIC_LABEVENTS', 'Albumin/Creatinine, Urine (Urine)',      3001802, 'LOINC'),

    -- OMR Measures (9)
    ('OMR_WEIGHT_LBS',        'MIMIC_MEASURE', 'Weight (Lbs)',                                      3025315,  'LOINC'),
    ('OMR_BMI',               'MIMIC_MEASURE', 'BMI (kg/m2)',                                       36304833, 'LOINC'),
    ('OMR_HEIGHT_IN',         'MIMIC_MEASURE', 'Height (Inches)',                                   3036277,  'LOINC'),
    ('OMR_BP_LYING',          'MIMIC_MEASURE', 'Blood Pressure Lying',                              4060832,  'SNOMED'),
    ('OMR_BP_SITTING',        'MIMIC_MEASURE', 'Blood Pressure Sitting',                            4060834,  'SNOMED'),
    ('OMR_BP_STANDING_1MIN',  'MIMIC_MEASURE', 'Blood Pressure Standing (1 min)',                   4060833,  'SNOMED'),
    ('OMR_BP_SYS',            'MIMIC_MEASURE', 'Blood Pressure Systolic (split from Blood Pressure)',3004249, 'LOINC'),
    ('OMR_BP_DIA',            'MIMIC_MEASURE', 'Blood Pressure Diastolic (split from Blood Pressure)',3012888,'LOINC'),
    ('OMR_BP_STANDING_3MINS', 'MIMIC_MEASURE', 'Blood Pressure Standing (3 mins)',                  4060833,  'SNOMED');

INSERT INTO ucum_unit_map VALUES
    ('mg/dl',  NULL,  8840, 'mg/dL'),
    ('%',      NULL,  8554, '%'),
    ('meq/l',  NULL,  9557, 'meq/L'),
    ('mmol/l', NULL,  8753, 'mmol/L'),
    ('units',  50820, 8482, '[pH]'),
    ('mg/g',   NULL,  8723, 'mg/g'),
    ('mmhg',   NULL,  8876, 'mm[Hg]'),
    ('kg/m2',  NULL,  9531, 'kg/m2'),
    ('lbs',    NULL,  8739, '[lb_av]'),
    ('in',     NULL,  9330, '[in_i]');