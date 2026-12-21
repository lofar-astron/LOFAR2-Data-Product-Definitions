#!/usr/bin/env python3
"""Validate a LOFAR data product against a JSON Schema from schemas/.

The schemas describe logical attributes (e.g. the Common LOFAR Attributes),
independent of the container format. An extractor per format collects the
attributes of a data product into a dict, which is then validated with
JSON Schema. Where an attribute lives in a given format is taken from the
schema's "x-location" annotation:

  HDF5  (default) an attribute with the property's name on the group given
        by --group (default: the root group). "x-location": {"hdf5": "NAME"}
        names a different attribute.
  MS    "x-location": {"ms": LOCATION}, where LOCATION is one of
          "::SUBTABLE/COLUMN"  the column of a subtable
          "::SUBTABLE"         the subtable itself (for "derive": "nrows")
          "KEYWORD"            a keyword of the main table
        or an object {"path": LOCATION, "derive": D}, with D one of
          "mjd_seconds_to_utc" casacore time (MJD in seconds) -> ISO 8601 UTC
          "nrows"              the number of rows of the (sub)table
          "join_lines"         a list of strings joined with newlines

Usage:
  validate_ddd.py PRODUCT [--schema FILE] [--format hdf5|ms] [--group PATH]
                  [--check-ddd-types]

Exits with status 0 if the product is valid, 1 if it is not, 2 on usage errors.
"""

import argparse
import json
import re
import sys
from datetime import datetime, timedelta, timezone
from pathlib import Path

from jsonschema import Draft202012Validator
from referencing import Registry, Resource

REPO = Path(__file__).resolve().parent.parent
DEFAULT_SCHEMA = REPO / "schemas" / "lofar-common-metadata.json"

# DDD types (common_tables/types.tex) and the numpy dtypes that store them.
DDD_DTYPES = {
    "short": {"int16"},
    "int": {"int32"},
    "unsigned": {"uint32"},
    "unsigned long long": {"uint64"},
    "float": {"float32"},
    "double": {"float64"},
    "bool": {"int32", "bool"},
}


# ---------------------------------------------------------------------------
# Schemas
# ---------------------------------------------------------------------------

def load_validator(schema_path: Path):
    """A validator for schema_path, with every schema in its directory registered."""
    resources = []
    for path in sorted(schema_path.parent.glob("*.json")):
        doc = json.loads(path.read_text())
        if "$id" in doc:
            resources.append((doc["$id"], Resource.from_contents(doc)))
    schema = json.loads(schema_path.read_text())
    registry = Registry().with_resources(resources)
    return schema, Draft202012Validator(schema, registry=registry)


def expects_array(prop: dict) -> bool:
    t = prop.get("type")
    return t == "array" or (isinstance(t, list) and "array" in t and "string" not in t)


# ---------------------------------------------------------------------------
# Value conversion
# ---------------------------------------------------------------------------

def to_python(value):
    """Convert numpy/bytes values as read from a file into plain JSON-like values."""
    if hasattr(value, "tolist"):  # numpy scalar or array
        value = value.tolist()
    if isinstance(value, bytes):
        return value.decode("utf-8", errors="replace")
    if isinstance(value, (list, tuple)):
        return [to_python(v) for v in value]
    if isinstance(value, dict):
        return {k: to_python(v) for k, v in value.items()}
    return value


def mjd_seconds_to_utc(seconds: float) -> str:
    mjd_epoch = datetime(1858, 11, 17, tzinfo=timezone.utc)
    t = mjd_epoch + timedelta(seconds=float(seconds))
    return t.strftime("%Y-%m-%dT%H:%M:%S.%f")[:-3]


# ---------------------------------------------------------------------------
# Extractors
# ---------------------------------------------------------------------------

def extract_hdf5(path: Path, schema: dict, group: str = "/"):
    """Attributes of `group`, keyed by the schema's property names; plus their dtypes."""
    import h5py

    values, dtypes = {}, {}
    with h5py.File(path, "r") as f:
        if group not in f:
            raise SystemExit(f"error: group '{group}' not found in {path}")
        attrs = f[group].attrs
        renamed = {}
        for name, prop in schema.get("properties", {}).items():
            location = prop.get("x-location", {}).get("hdf5")
            if location:
                renamed[location] = name
        for attr_name in attrs:
            name = renamed.get(attr_name, attr_name)
            raw = attrs[attr_name]
            dtypes[name] = getattr(raw, "dtype", None)
            values[name] = to_python(raw)
    return values, dtypes


def _ms_read(ms: Path, location: str, derive, prop: dict):
    from casacore.tables import table

    if location.startswith("::"):
        sub, _, column = location[2:].partition("/")
        with table(str(ms / sub), ack=False) as t:
            if derive == "nrows":
                return t.nrows()
            if column not in t.colnames():
                return None
            rows = [to_python(v) for v in t.getcol(column)] if t.nrows() else []
    else:
        with table(str(ms), ack=False) as t:
            if derive == "nrows":
                return t.nrows()
            if location not in t.getkeywords():
                return None
            return to_python(t.getkeyword(location))

    # Turn the column's rows into one value.
    if derive == "join_lines":
        flat = [x for r in rows for x in (r if isinstance(r, list) else [r])]
        return "\n".join(str(x) for x in flat)
    if len(rows) == 1:
        value = rows[0]
        if expects_array(prop) and not isinstance(value, list):
            value = [value]
    elif expects_array(prop):
        value = rows
    else:
        value = rows if rows else None
    if derive == "mjd_seconds_to_utc" and value is not None:
        value = [mjd_seconds_to_utc(v) for v in value] if isinstance(value, list) else mjd_seconds_to_utc(value)
    return value


def extract_ms(path: Path, schema: dict, group: str = "/"):
    """Attributes of a Measurement Set, read from the locations given by x-location.ms."""
    values = {}
    for name, prop in schema.get("properties", {}).items():
        location = prop.get("x-location", {}).get("ms")
        if location is None:
            continue
        derive = None
        if isinstance(location, dict):
            location, derive = location["path"], location.get("derive")
        value = _ms_read(path, location, derive, prop)
        if value is not None:
            values[name] = value
    return values, {}


EXTRACTORS = {"hdf5": extract_hdf5, "ms": extract_ms}


def detect_format(path: Path) -> str:
    return "ms" if path.is_dir() and (path / "table.dat").exists() else "hdf5"


# ---------------------------------------------------------------------------
# Validation
# ---------------------------------------------------------------------------

def check_ddd_types(schema: dict, dtypes: dict):
    """Messages for attributes whose stored dtype does not match x-ddd-type."""
    problems = []
    for name, dtype in dtypes.items():
        prop = schema.get("properties", {}).get(name)
        if prop is None or dtype is None:
            continue
        expected = DDD_DTYPES.get(prop.get("x-ddd-type"))
        if expected and dtype.name not in expected:
            problems.append(f"{name}: stored as {dtype.name}, DDD type is "
                            f"'{prop['x-ddd-type']}' ({' or '.join(sorted(expected))})")
    return problems


def validate(product: Path, schema_path: Path, fmt: str, group: str, ddd_types: bool):
    schema, validator = load_validator(schema_path)
    values, dtypes = EXTRACTORS[fmt](product, schema, group)

    errors = []
    for error in sorted(validator.iter_errors(values), key=lambda e: list(e.path)):
        if error.path:
            where = error.path[0]
        elif error.validator == "required":
            where = re.match(r"'([^']*)'", error.message).group(1)
        else:
            where = "(product)"
        errors.append(f"{where}: {error.message}")
    if ddd_types:
        errors.extend(check_ddd_types(schema, dtypes))

    warnings = [f"{name}: deprecated attribute"
                for name, prop in schema.get("properties", {}).items()
                if prop.get("deprecated") and name in values]
    return errors, warnings


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("product", type=Path, help="HDF5 file or Measurement Set directory")
    parser.add_argument("--schema", type=Path, default=DEFAULT_SCHEMA,
                        help=f"JSON Schema to validate against (default: {DEFAULT_SCHEMA.relative_to(REPO)})")
    parser.add_argument("--format", choices=sorted(EXTRACTORS), help="container format (default: detect)")
    parser.add_argument("--group", default="/", help="HDF5 group holding the attributes (default: /)")
    parser.add_argument("--check-ddd-types", action="store_true",
                        help="also check stored numeric types against x-ddd-type (HDF5 only)")
    args = parser.parse_args(argv)

    if not args.product.exists():
        parser.error(f"{args.product} does not exist")
    fmt = args.format or detect_format(args.product)
    errors, warnings = validate(args.product, args.schema, fmt, args.group, args.check_ddd_types)

    for w in warnings:
        print(f"warning: {w}")
    for e in errors:
        print(f"error: {e}")
    status = "INVALID" if errors else "valid"
    print(f"{args.product}: {status} ({fmt}, {args.schema.name}, {len(errors)} error(s))")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
