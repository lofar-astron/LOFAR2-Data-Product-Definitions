#!/bin/bash
# Build the DDDs into the given directory; used by workflows/build-pdfs.yml.
#
# Builds all numbered DDDs or, for a release tag such as DDD-007_v1.00.00, only
# that one; any other tag is an error. Some documents contain LaTeX errors but still
# give a PDF: those are reported as warnings. A missing PDF, or one without a
# Git revision, is an error.
set -u
outdir=${1:?usage: $0 <output directory>}
mkdir -p "$outdir"

number='[0-9][0-9][0-9]'
if [[ ${GITHUB_REF_TYPE:-} == tag ]]; then
  if [[ ! ${GITHUB_REF_NAME:-} =~ ^DDD-([0-9]{3})_v ]]; then
    echo "::error::Tag '${GITHUB_REF_NAME:-}' is not a release tag of the form DDD-NNN_v..."
    exit 1
  fi
  number=${BASH_REMATCH[1]}
fi

shopt -s nullglob
status=0
built=0
for tex in LOFAR2-DDD-$number-*.tex; do
  [[ $tex == *-obsolete.tex ]] && continue
  built=$((built + 1))
  log=$outdir/${tex%.tex}.log
  echo "::group::$tex"
  latexmk -f -interaction=nonstopmode -outdir="$outdir" "$tex"
  echo "::endgroup::"
  errors=$(grep -c '^!' "$log")
  if [[ ! -s $outdir/${tex%.tex}.pdf ]]; then
    echo "::error file=$tex::No PDF was produced"
    status=1
  elif grep -q 'Package gitversion Warning' "$log"; then
    echo "::error file=$tex::The PDF has no Git revision"
    status=1
  elif ((errors)); then
    echo "::warning file=$tex::PDF built with $errors LaTeX error(s), see the log"
  else
    echo "$tex: OK"
  fi
done

if ((built == 0)); then
  echo "::error::No document found for '${GITHUB_REF_NAME:-}'"
  status=1
fi
exit $status
