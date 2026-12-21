# Background information

- This repository contains the Data Definition Documents for the LOFAR2.0 data products.
- The documents are written in LaTeX, using Overleaf.
- Naming convention: LOFAR2-DDD-XXX-EXAMPLE.tex, where XXX is a three-digit number, and EXAMPLE describes the data product in a few words. For example: LOFAR2-DDD-007-visibility-data.tex
- LaTeX tables in the documents provide a formal description of the content of a data product.
  - Some tables are shared between documents. They can be found in the directory `common_tables`.
- Only the `LOFAR2-DDD*.tex` documents are in scope; the older `LOFAR-USG-ICD-*.tex` documents are not.


# Goal of the plan

- A single source of truth for the tables that formally describe the content of a data product.
- This source should be machine readable, so that it can be used to validate a data product. I.e., does it adhere to the standard described in the DDD?


# Decisions

- **JSON Schema is the format.** It is a standard, has mature validators (ajv, Python `jsonschema`), and `schemas/` already used it. Data products aren't JSON (HDF5, Measurement Sets, FITS, ...), so a validator first reads a product's attributes into a dict, then checks that dict against the schema.
- **The schemas describe logical attributes, independent of the container format.** Property names are the attribute names as used in the DDD tables (`FILENAME`, `TELESCOPE_VERSION`). Where an attribute is stored in a particular format is recorded in an `x-location` annotation. In a Measurement Set, for example, `FILENAME` is the column `LOFAR_FILENAME` of the `OBSERVATION` subtable.
- **The JSON Schemas are the source of truth (option 1 below); the LaTeX tables are generated from them.** Converting LaTeX into JSON Schema (option 2) would need a fragile parser, because the tables mix `\verb`, `\textit` and commented-out rows.
- **The tables are generated at compile time, with Lua under LuaLaTeX.** `\schemaTable{schemas/<file>.json}` typesets a table straight from the schema, so the PDF can't drift from the schema. As a consequence, documents that use generated tables must be compiled with LuaLaTeX.

The original implementation ideas were:
  1. JSON Schemas are the source of truth. Convert them to LaTeX tables with Lua, under LuaLaTeX. **(chosen)**
  2. LaTeX tables are the source of truth. Convert them into JSON Schemas.


# Status

Done, on branch `cla2-schemas`:

- **Schemas** (`schemas/`):
  - `lofar-common-metadata.json`: Common LOFAR Attributes (CLA) 2.0, with Measurement Set locations taken from DDD-007.
  - `lofar-antenna-sets.json`, `lofar-filter-selection.json`, `lofar-common-filetypes.json`: the allowed values, which the CLA schema references with `$ref`.
  - The earlier CLA 1.x schema is kept as `lofar-common-metadata-1.x.json`.
  - Conventions are in `schemas/README.md`. `schemas/validate.sh` checks all schemas with ajv.
- **Table generation:**
  - `lofarschema.sty` and `lofarschema.lua` provide `\schemaTable`. The layout (caption, label, columns) comes from the schema's `x-table` annotation.
  - Mandatory attributes are typeset upright and optional ones in italics; deprecated attributes are left out.
  - `schema-table-test.tex` renders all generated tables.
- **Documents:**
  - `common_tables/lofar_common_metadata_2_0.tex` generates the CLA 2.0, antenna set, filter selection and file type tables.
  - The file type table is also generated in DDD-003-bf and `lofar_common_metadata.tex`.
  - All LOFAR2 DDDs load `lofarschema` and build under LuaLaTeX without errors beyond those they already had.
  - `common_tables/lofar_common_filetype.tex` is kept as a frozen hand-written copy for pdflatex documents (LOFAR-USG-ICD-005).
- **Validation:** `tools/validate_ddd.py` validates HDF5 files (h5py) and Measurement Sets (python-casacore) against a schema. It was tested on small test products built for the purpose: products that match the spec pass, and broken ones fail with the attribute named.


# Open items

- **Overleaf:** switch the project's compiler to LuaLaTeX (Menu → Compiler) before merging `cla2-schemas`, and tell the working group first, because the setting covers all documents.
- **DDDs still on the CLA 1.x table:** DDD-010, DDD-011, DDD-012, EXAMPLE, template and DDD-003-beamformed-obsolete input the hand-written `lofar_common_metadata.tex`. DDD-003-bf has its own inline copy. Decide whether to move them to CLA 2.0 (`lofar_common_metadata_2_0.tex`).
- **DDD-007 MS mapping table** (`tab:mapping_cla_ms`):
  - Generate it from `x-location.ms` in the CLA schema.
  - The current LaTeX table swaps `OBSERVATION_FREQUENCY_MIN`/`MAX`, has the typo `TELECSOPE_NAME`, and calls `PIPELINE_RUN_ID` `PIPELINE_ID`; its MS location is still TBC.
- **Other common tables:** coordinate groups, processing history, and so on.
- **Product-specific tables** in each DDD.
- **Validator:**
  - Test on real LOFAR2 products.
  - Add extractors for other formats, e.g. FITS headers (DDD-004).
  - Agree on a format for date/time strings (`FILEDATE`, `*_UTC`), which the DDDs don't specify yet.
- **Leftovers in `schemas/`:** `lofar-common-metadata-small.json` and `lofar-common-metadata.json.txt` are no longer used; remove them or say why they're kept.
