# CLAUDE.md

Notes for Claude Code working in this repository.

## Scope

Only the `LOFAR2-DDD*.tex` documents need to be taken into account. Ignore the
older documents (`LOFAR-USG-ICD-*.tex`, `template-ICD.tex`, `main.tex`, test
documents) when you judge the impact of a change, check builds, or migrate
tables. When you decide whether a shared `common_tables/*.tex` file can change,
look only at the `LOFAR2-DDD*.tex` documents that include it, directly or
through another common table.

## Tables from JSON Schemas

- The JSON Schemas in `schemas/` are the single source of truth for the tables
  that formally describe a data product. So far they cover the Common LOFAR
  Attributes 2.0 and the antenna set, filter selection and file type tables.
  Edit the schema, not a generated table. `schemas/README.md` describes the
  conventions.
- `\schemaTable{schemas/<file>.json}` (`lofarschema.sty` + `lofarschema.lua`)
  typesets a table at compile time. It requires **LuaLaTeX**; `latexmkrc` sets
  that for local builds.
- `common_tables/lofar_common_filetype.tex` is a frozen hand-written copy kept
  for pdflatex documents. The LOFAR2 DDDs use the generated table.
- Check the schemas with `schemas/validate.sh` (ajv). Validate data products
  (HDF5 and Measurement Sets) with `tools/validate_ddd.py`.

## Building

- Build a document with `latexmk <document>.tex` (LuaLaTeX through `latexmkrc`).
  Write the output outside the repository, e.g. `-outdir=/tmp/...`, so build
  files don't pile up in the working tree.
- Some DDDs already had LaTeX errors before the JSON Schema work, under pdflatex
  too: DDD-001 (a table), DDD-004 (`\aap` in the bibliography), DDD-012 and the
  EXAMPLE (4 each). DDD-003-beamformed-obsolete doesn't compile at all. Compare
  against these before blaming a change.
