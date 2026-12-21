// Declares the LOFAR annotation keywords (x-*) used in these schemas, so that
// ajv's strict mode accepts them while still rejecting misspelled keywords.
// Used by validate.sh via `ajv compile -c ./ajv-lofar-keywords.js`.
module.exports = function (ajv) {
  [
    "x-table",
    "x-cla-version",
    "x-ddd-type",
    "x-latex-description",
    "x-location",
    "x-since",
    "x-unit",
    "x-band",
    "x-lofar-version",
  ].forEach((keyword) => ajv.addKeyword({ keyword, schemaType: ["string", "object", "array", "number", "boolean"] }));
};
