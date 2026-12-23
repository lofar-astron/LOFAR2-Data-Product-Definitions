# TODO

## Take the document version from the Git release tags

The version on the title page of a DDD is written by hand, and must match the release tag (`DDD-NNN_v...`). The plan is to take it from the tag instead, so that it is recorded in one place only. The versions in the documents may be more accurate than the tags at the moment, so these have to be sorted out first.

### 1. Authors: correct the version and the change record

State of `main` on 2026-12-23, compared with the last release tag of each document:

- [ ] **DDD-004** (version 1.00.00, tag 1.00.00): changed since its tag, in commit `2d5a5dd`, but the version is still the same. It is a small edit to the text on images made from multiple observations. Decide whether it needs a new version.
- [ ] **DDD-010** (version 0.03.00, no tag): the change record lists 4.00.00 and 4.01.00, apparently copied from DDD-001. Check the version and correct the change record.
- [ ] **DDD-011** (version 0.0, no tag): the version and the authors are still placeholders.
- [ ] **DDD-012** (version 0.01.00, no tag): same copied change record as DDD-010; the title page still says "Document XXX", "LOFAR2-DDD-XXX" and "MY-DATATYPE-DATA".

DDD-003, DDD-007 and DDD-009 have not changed since their tags, and their versions match.

### 2. Tag the releases

- [ ] **DDD-001** (version 1.01.02, tag 1.01.00): the document looks right, as its change record has an entry for 1.01.02 (2026-11-04), but the tag is missing. Choose which commit to tag as `DDD-001_v1.01.02`:
  - Commit `2d5a5dd`, which introduced this version. This only records the release: the commit predates `gitversion.sty` and the `Build PDFs` workflow, so GitHub does not build a PDF or create a release for it.
  - A commit on `main` that contains the workflow, as long as the document is still at 1.01.02. GitHub then builds the PDF, with "Release 1.01.02" on the title page, and attaches it to the release.
- [ ] Tag the other documents as needed after step 1.

### 3. Switch the title page to the tags

- [ ] Replace the manual version and the release status by a single line from `gitversion.sty`:

  | Built from | Version line |
  |---|---|
  | The release tag itself | Version 1.00.00 |
  | Later commits or local changes | Draft, based on version 1.00.00 |
  | A document without tags | Draft, no version yet |
  | Overleaf or pdflatex | Draft, version not available |

- [ ] Remove the comparison of the document's version with the tag from `.github/build-pdfs.sh`. Keep the check that a release PDF shows the tagged version.
- [ ] Update `readme.md`.

The change record in each document remains manual.
