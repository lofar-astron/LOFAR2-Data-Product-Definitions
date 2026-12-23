#!/bin/bash
# Build the DDDs into the given directory; used by workflows/build-pdfs.yml.
#
# Builds all numbered DDDs or, for a release tag such as DDD-007_v1.00.00, only
# that one; any other tag is an error. For a release, the version in the document
# must be that of the tag. Some documents contain LaTeX errors but still
# give a PDF: those are reported as warnings. A missing PDF, or one without a
# Git revision, is an error.
set -u
outdir=${1:?usage: $0 <output directory>}
mkdir -p "$outdir"

number='[0-9][0-9][0-9]'
release=
if [[ ${GITHUB_REF_TYPE:-} == tag ]]; then
  if [[ ! ${GITHUB_REF_NAME:-} =~ ^DDD-([0-9]{3})_v([0-9]{1,2}\.[0-9]{2}\.[0-9]{2})$ ]]; then
    echo "::error::Tag '${GITHUB_REF_NAME:-}' is not a release tag of the form DDD-NNN_vX.YY.ZZ"
    exit 1
  fi
  number=${BASH_REMATCH[1]}
  release=${BASH_REMATCH[2]}
fi

shopt -s nullglob
status=0
built=0
for tex in LOFAR2-DDD-$number-*.tex; do
  [[ $tex == *-obsolete.tex ]] && continue
  built=$((built + 1))
  log=$outdir/${tex%.tex}.log
  if [[ -n $release ]]; then
    version=$(sed -n 's/^[^%]*Version \([^} ]*\)}.*/\1/p' "$tex" | head -n 1)
    if [[ $version != "$release" ]]; then
      echo "::error file=$tex::The document says version '$version', but the tag is $GITHUB_REF_NAME"
      status=1
      continue
    fi
  fi
  echo "::group::$tex"
  latexmk -f -interaction=nonstopmode -outdir="$outdir" "$tex"
  echo "::endgroup::"
  errors=$(grep -c '^!' "$log")
  if [[ ! -s $outdir/${tex%.tex}.pdf ]]; then
    echo "::error file=$tex::No PDF was produced"
    status=1
  elif ! grep -qF 'Package gitversion Info: Git revision ' "$log"; then
    echo "::error file=$tex::The document does not show its Git revision (see \\gitVersion in gitversion.sty)"
    status=1
  elif [[ -n $release ]] && ! grep -qF "Package gitversion Info: Release $release on input" "$log"; then
    echo "::error file=$tex::The document does not say 'Release $release' (see \\gitStatus in gitversion.sty)"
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
