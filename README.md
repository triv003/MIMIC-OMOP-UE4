# MIMIC-OMOP-UE4

Reproducible ELT pipeline transforming 11 MIMIC-IV tables into an OMOP CDM v5.4 DuckDB database with built-in terminology (`source_to_concept_map`) and UCUM unit (`ucum_unit_map`) alignments plus automated QA checks.

## Run Locally
```bash
pip install -r requirements.txt
python run_etl.py --data-dir "C:\Users\titou\Documents\UE4" --db-path "./omop_cdm.duckdb"

