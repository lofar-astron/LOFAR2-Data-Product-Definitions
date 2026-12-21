# Background information

- This repository contains the Data Definition Documents for the LOFAR2.0 data products.
- The documents are written in LaTeX, using Overleaf.
- Naming convention: LOFAR2-DDD-XXX-EXAMPLE.tex, where XXX is a three-digit number, and EXAMPLE describes the data product in a few words. For example: LOFAR2-DDD-007-visibility-data.tex
- LaTeX tables in the documents provide a formal description of the content of a data product.
  - Some tables are shared between documents. They can be found in the directory `common_tables`.


# Goal of the plan

- A single source of truth for the tables that formally describe the content of a data product.
- This source should be machine readable, so that it can be used to validate a data product. I.e., does it adhere to the standard described in the DDD?


# Solution idea

- Define formal description in JSON Schemas, instead of in LaTeX tables. Rationale: JSON Schema is machine readable and can be used to validate a data product. 
- Question: is JSON Schema the best choice?


# Implementation ideas

Assuming we choose JSON Schemas, I see at least two possible solutions:
  1. JSON Schemas are the source of truth. Write conversion script in Lua to convert JSON Schema to a LaTeX table that can be embedded in the LaTeX document. LuaLaTeX can be used to convert the JSON Schema into a LaTeX table, which can then be embedded in the LaTeX document.
  2. LaTeX tables are the source of truth. Convert the LaTeX tables into JSON Schemas. I don't know what would be the best way to do the conversion.


# Earlier work

About half a year ago, I started writing some JSON Schema files for the common attributes. The LaTeX sources may have changed since then. No effort was taken yet to write one or more Lua scripts to convert JSON Schemas into embeddable LaTeX tables. They can be found in the directory `schemas`.
