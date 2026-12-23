This repository is intended to host the formal definitions of the data products of the [LOFAR2.0 telescope.](https://www.lofar.eu) These definitions are created and maintained by the LOFAR2.0 data working group.


#### Contributing and editing
The LaTeX documents in this github repository are synced from an existing Overleaf project. Please add new documents and edit them on Overleaf only. You can commit your changes to github via (on Overleaf): Menu -> github -> Commit to github. Access to the Overleaf project needs to be requested from Marcel Loose, Sander ter Veen and Henrik Edler (subject to change).

#### Creating a new document
To create your new document, you can start from the LOFAR2-DDD-XXX-template.tex or LOFAR2-DDD-XXX-EXAMPLE.tex document. Create a new document and then copy the contents in this document. Then fill in the content. 

The different sections are also described at https://support.astron.nl/confluence/spaces/L2DWG/pages/275842318/Data+Product+Definition+Structure . You can look at the example document or other documents for inspiration.

The common_tables are shared between all documents. Note that editing these should thus be coordinated within the working group.

You can add figures in the figures directory. Please ensure a unique name to not change other documents.

To include other documents, please create a folder LOFAR2-DDD-XXX-includes. They can be included with \input includes/filename 
This works without .tex in the filename.

The tables containing the metadata should be saved as JSON so they can be used for development. An example is available in includes/test-json-input.json and test-json-table.tex and rendered with json-table-test.tex . To use these in your document, store the relevant table.tex and input.json in the include directory for your document, e.g. LOFAR2-DDD-XXX-includes and then include the table in the tex document "\input LOFAR2-DDD-XXX-includes/table-filename". Change \myJSONdata to a unique, relevant descriptor in the table.tex file. 
Ongoing issues:
- The JSON data currently is not actual JSON as is doesn't have a key
- Help page for the package: 
- Underscores should be escaped. This is set by \JSONParseSet{escape={all}}. This also escapes other characters, see help page.https://ctan.math.illinois.edu/macros/latex/contrib/jsonparse/jsonparse-doc.pdf
- The common_tables should still be converted to this format but include the table file should work both before and after the conversion



#### Git revision on the title page
The title page shows the Git revision the PDF was built from, e.g. "Git revision: DDD-007_v1.00.00-9-gad4582d (2026-12-23)". This is the output of `git describe` for the document's own release tags: the last tag, the number of commits in the repository since then (not only those that changed this document), and the commit hash after the `g`. A PDF built from the tagged commit itself only shows the tag; a document without release tags only shows the commit hash. Uncommitted changes are mentioned as well. The revision links to GitHub: to the release, or to the changes in the repository since then. The line above it says whether the PDF is a release ("Release 1.00.00") or not ("Draft, after release 1.00.00"); only a PDF built from the tagged commit is a release. This is done by `gitversion.sty`, which gets the revision from `latexmkrc`. It only works for PDFs built with `latexmk` in a clone of this repository. Overleaf has no access to the Git history, so there the title page says "Draft" and "not available". Use the PDFs built by GitHub (see below) for anything you hand out. The document's own version number (`Version x.yy.zz`) is still maintained by hand; it must match the tag when you make a release.

#### Official PDFs
GitHub builds the PDFs with the workflow `.github/workflows/build-pdfs.yml`:
- After every push to `main` (including a sync from Overleaf) and for every pull request, it builds all documents. Download the PDFs from the workflow run: Actions -> Build PDFs -> the run -> Artifacts -> pdfs.
- When a release tag such as `DDD-007_v1.00.00` is pushed (always `DDD-NNN_vX.YY.ZZ`; other tags, e.g. with `-rc1`, are ignored), it builds only that document and attaches the PDF to the GitHub release of that tag, which it creates if needed. The build fails if the version in the document differs from the version in the tag.

LaTeX errors in a document are shown as warnings, as long as there is a PDF. PDFs made on Overleaf are for previewing only.

#### Contributors:
The LOFAR 2.0 Data Working Group
Sander ter Veen
(add your name if you contributed)

