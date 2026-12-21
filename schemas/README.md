# LOFAR JSON Schemas

The JSON Schemas in this directory are the **single source of truth** for the
tables that formally describe the content of LOFAR2.0 data products. They are
used to

1. typeset those tables in the DDDs (at compile time, with LuaLaTeX; see
   `lofarschema.sty` in the repository root), and
2. validate real data products (`tools/validate_ddd.py`).

Edit the schema, not the generated LaTeX table.

| Schema | Describes | Table label |
| --- | --- | --- |
| `lofar-common-metadata.json` | Common LOFAR Attributes (CLA) 2.0 | `tab:lofar common metadata` |
| `lofar-common-filetypes.json` | Values of `FILETYPE` | `tab:file-type` |
| `lofar-antenna-sets.json` | Values of `ANTENNA_SET` (and the short names) | `tab:antenna-set` |
| `lofar-filter-selection.json` | Values of `FILTER_SELECTION` | `tab:filter-selection` |
| `lofar-common-metadata-1.x.json` | Common LOFAR Attributes 1.x (kept for reference) | — |

## Conventions

* JSON Schema draft 2020-12.
* Property names are the **logical** attribute names, in upper case, as in the
  DDD tables (`FILENAME`, `TELESCOPE_VERSION`). They do not depend on the
  container format (HDF5, Measurement Set, ...); see `x-location` below.
* Property order in the file is the row order in the table.
* Standard keywords are used wherever they exist:
  * `description`: the Description column (plain text, escaped for LaTeX).
  * `examples`: the first entry is the Example column.
  * `required`: attributes *not* listed are optional and typeset in *italics*.
  * `deprecated: true`: the attribute is left out of the table, but still known
    to the validator (which warns when it is present).
  * `const`, `enum`, `oneOf` (entries with `const` + `description`): allowed values.
  * `$ref`: shared definitions, relative to this directory.
* LOFAR annotation keywords (declared for ajv in `ajv-lofar-keywords.js`):
  * `x-ddd-type`: the type as named in the DDD (`string`, `unsigned`,
    `double`, `array<string,1>`, ...; see `common_tables/types.tex`).
  * `x-latex-<field>`: LaTeX that replaces `<field>` in the table, e.g.
    `x-latex-description` with `Table~\ref{tab:antenna-set}` or math.
  * `x-since`: the CLA version that introduced the attribute.
  * `x-location`: where the attribute is stored, per container format:
    * `hdf5`: attribute name (default: the property name, on the group given
      to the validator, by default the root group).
    * `ms`: `"::SUBTABLE/COLUMN"`, `"::SUBTABLE"` or `"KEYWORD"` (main-table
      keyword), or `{"path": ..., "derive": ...}` with `derive` one of
      `mjd_seconds_to_utc`, `nrows`, `join_lines`.
  * `x-table`: how the schema is typeset: `kind` (`attributes` or `enum`),
    `caption`, `short-caption`, `label`, `placement`, `colspec`; for enums also
    `columns` (`key`, `header`, `format: "value"`), `sections` (JSON pointers
    to `oneOf` lists, with an optional `x-latex-heading` row) and `x-latex-note`.
  * Others used in enum tables: `x-band`, `x-lofar-version`.

## Adding or changing an attribute

1. Edit the schema (keep the property order the order you want in the table).
2. Run `./validate.sh` (needs `npm install -g ajv-cli`).
3. Compile `schema-table-test.tex` with `lualatex` (or a DDD) and check the table.

## Using a table in a DDD

```latex
\usepackage{lofarschema}          % in the preamble; requires LuaLaTeX
...
\schemaTable{schemas/lofar-common-metadata.json}
\schemaTable[H]{schemas/lofar-antenna-sets.json}   % override the placement
```

## Validating a data product

```bash
pip install -r requirements.txt
tools/validate_ddd.py L123456_bf.h5                    # HDF5, CLA on the root group
tools/validate_ddd.py solutions.h5 --group /sol000     # H5parm: CLA on the solset
tools/validate_ddd.py L123456_SB000_uv.MS              # Measurement Set (needs python-casacore)
tools/validate_ddd.py L123456_bf.h5 --check-ddd-types  # also check stored numeric types
```

The format is detected (a directory with `table.dat` is a Measurement Set);
use `--format` to override it, and `--schema` to validate against another schema.

## Schema validation

`./validate.sh` compiles every schema in this directory with
**AJV** (Another JSON Schema Validator); see `DEVELOPER.md`.
