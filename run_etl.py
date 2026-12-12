#!/usr/bin/env python3
"""Reproducible MIMIC-IV (11 tables) -> OMOP CDM v5.4 DuckDB ETL pipeline."""

import argparse
import os
from pathlib import Path
import duckdb

TABLES_11 = [
    "patients",
    "admissions",
    "diagnoses_icd",
    "d_icd_diagnoses",
    "procedures_icd",
    "d_icd_procedures",
    "drgcodes",
    "labevents",
    "d_labitems",
    "omr",
    "prescriptions",
]


def resolve_csv_glob(base_dir: Path, table_name: str) -> str:
    candidate = base_dir / f"{table_name}.csv"
    if candidate.is_file():
        return candidate.as_posix()
    if candidate.is_dir():
        return (candidate / "*.csv").as_posix()
    raise FileNotFoundError(
        f"Missing expected MIMIC table '{table_name}.csv' (file or folder) in {base_dir}"
    )


def run_qa_checks(con: duckdb.DuckDBPyConnection) -> None:
    print("\n=== OMOP CDM v5.4 TABLE ROW COUNTS ===")
    omop_tables = [
        "cdm_source",
        "person",
        "death",
        "observation_period",
        "visit_occurrence",
        "condition_occurrence",
        "procedure_occurrence",
        "drug_exposure",
        "measurement",
        "observation",
    ]
    counts = {}
    for tbl in omop_tables:
        cnt = con.execute(f"SELECT COUNT(*) FROM {tbl}").fetchone()[0]
        counts[tbl] = cnt
        print(f"  {tbl:<24}: {cnt:>8,}")

    assert counts["cdm_source"] == 1, "Expected exactly 1 cdm_source metadata row"
    assert counts["person"] > 0, "person table is empty"
    assert counts["observation_period"] == counts["person"], (
        "Each person must have 1 observation_period"
    )
    assert counts["visit_occurrence"] > 0, "visit_occurrence table is empty"

    print("\n=== TERMINOLOGY ALIGNMENT COVERAGE (>0 vs Fallback 0) ===")
    for label, tbl, col in [
        ("Conditions", "condition_occurrence", "condition_concept_id"),
        ("Drugs", "drug_exposure", "drug_concept_id"),
        ("Measurements", "measurement", "measurement_concept_id"),
        ("Units", "measurement", "unit_concept_id"),
    ]:
        total, mapped = con.execute(
            f"SELECT COUNT(*), COALESCE(SUM(CASE WHEN {col} > 0 THEN 1 ELSE 0 END), 0) FROM {tbl}"
        ).fetchone()
        pct = (mapped / total * 100) if total else 0.0
        print(f"  {label:<14}: {mapped:>6,} / {total:>7,} ({pct:5.1f}%)")

    print("\n=== REFERENTIAL INTEGRITY & TEMPORAL QA ASSERTIONS ===")
    qa_queries = {
        "orphan_death_person": """
            SELECT COUNT(*) FROM death d
            LEFT JOIN person p ON d.person_id = p.person_id
            WHERE p.person_id IS NULL
        """,
        "orphan_visit_person": """
            SELECT COUNT(*) FROM visit_occurrence v
            LEFT JOIN person p ON v.person_id = p.person_id
            WHERE p.person_id IS NULL
        """,
        "orphan_cond_person": """
            SELECT COUNT(*) FROM condition_occurrence c
            LEFT JOIN person p ON c.person_id = p.person_id
            WHERE p.person_id IS NULL
        """,
        "orphan_proc_person": """
            SELECT COUNT(*) FROM procedure_occurrence pr
            LEFT JOIN person p ON pr.person_id = p.person_id
            WHERE p.person_id IS NULL
        """,
        "orphan_drug_person": """
            SELECT COUNT(*) FROM drug_exposure d
            LEFT JOIN person p ON d.person_id = p.person_id
            WHERE p.person_id IS NULL
        """,
        "orphan_meas_person": """
            SELECT COUNT(*) FROM measurement m
            LEFT JOIN person p ON m.person_id = p.person_id
            WHERE p.person_id IS NULL
        """,
        "invalid_obs_period_dates": """
            SELECT COUNT(*) FROM observation_period
            WHERE observation_period_start_date > observation_period_end_date
        """,
        "invalid_visit_dates": """
            SELECT COUNT(*) FROM visit_occurrence
            WHERE visit_start_date > visit_end_date
        """,
    }
    for check_name, sql in qa_queries.items():
        violations = con.execute(sql).fetchone()[0]
        assert violations == 0, f"QA assertion failed: {check_name} ({violations} violations)"
        print(f"  {check_name:<26}: PASS (0 violations)")


def main() -> None:
    repo_root = Path(__file__).resolve().parent
    parser = argparse.ArgumentParser(
        description="Regenerate OMOP CDM v5.4 DuckDB warehouse from 11 MIMIC-IV tables."
    )
    parser.add_argument(
        "--data-dir",
        type=Path,
        default=Path(os.getenv("MIMIC_DATA_DIR", "./UE4")),
        help="Path to folder containing the 11 MIMIC-IV CSV files/folders",
    )
    parser.add_argument(
        "--db-path",
        type=Path,
        default=Path(os.getenv("OMOP_DB_PATH", "./omop_cdm.duckdb")),
        help="Output DuckDB database path",
    )
    parser.add_argument(
        "--sql-dir",
        type=Path,
        default=repo_root / "sql",
        help="Directory containing 01_ddl_and_mappings.sql and 02_etl_transform.sql",
    )
    args = parser.parse_args()

    data_dir = args.data_dir.expanduser().resolve()
    db_path = args.db_path.expanduser().resolve()
    sql_dir = args.sql_dir.expanduser().resolve()

    assert data_dir.exists(), f"Source data directory not found: {data_dir}"
    db_path.parent.mkdir(parents=True, exist_ok=True)
    if db_path.exists():
        db_path.unlink()

    con = duckdb.connect(str(db_path))
    try:
        for tbl in TABLES_11:
            csv_glob = resolve_csv_glob(data_dir, tbl)
            con.execute(
                f"CREATE OR REPLACE VIEW src_{tbl} AS "
                f"SELECT * FROM read_csv_auto('{csv_glob}', nullstr=['', 'NA', 'NULL']);"
            )

        con.execute((sql_dir / "01_ddl_and_mappings.sql").read_text(encoding="utf-8"))
        con.execute((sql_dir / "02_etl_transform.sql").read_text(encoding="utf-8"))
        run_qa_checks(con)
    finally:
        con.close()

    print(f"\nWarehouse successfully regenerated at: {db_path}")


if __name__ == "__main__":
    main()
