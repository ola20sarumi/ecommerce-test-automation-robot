"""Check that test-ID tags match the documentation and the test plan.

Every test's documentation starts with its ID (``UI-CHK-002.``) and the test
carries the same ID as a tag (``id:UI-CHK-002``). This script fails when the
two disagree, when an ID is used twice, or when the set of IDs differs from
the test case inventory in docs/TEST_PLAN.md (section 7).

Data-driven suites keep their tests in data/*.csv, so those rows are checked
there. The template test in such a suite must carry the ID tag of every row in
its CSV file, so that ``--include id:<ID>`` keeps the template and DataDriver
can generate the matching test.

Usage: python tools/check_test_ids.py
"""

import csv
import os
import re
import sys
from collections import Counter
from pathlib import Path

from robot.api import TestSuiteBuilder

ROOT = Path(__file__).resolve().parent.parent
ID_PATTERN = r"(?:UI|API)-[A-Z]+-\d{3}"
DOC_ID = re.compile(rf"^({ID_PATTERN})\.")
PLAN_ID = re.compile(rf"^\| ({ID_PATTERN}) \|", re.MULTILINE)
TEMPLATE_DOC = "Template test;"
CSV_IN_SUITE = re.compile(r"data/([\w.-]+\.csv)")


def check(name, doc, tags, errors):
    """Returns the test's ID, recording a problem in ``errors`` if doc and tag disagree."""
    match = DOC_ID.match(doc)
    if not match:
        errors.append(f"{name}: documentation does not start with a test ID")
        return None
    test_id = match.group(1)
    id_tags = [tag for tag in tags if tag.lower().startswith("id:")]
    if id_tags != [f"id:{test_id}"]:
        errors.append(f"{name}: expected tag id:{test_id}, found {id_tags or 'none'}")
    return test_id


def read_csv_rows(path):
    """Returns (test name, documentation, tags) for each row of a DataDriver CSV file."""
    with path.open(encoding="utf-8", newline="") as handle:
        for row in csv.DictReader(handle):
            tags = [tag.strip() for tag in (row.get("[Tags]") or "").split(",") if tag.strip()]
            yield row["*** Test Cases ***"], row["[Documentation]"], tags


def main():
    errors, ids = [], []

    suite = TestSuiteBuilder().build(str(ROOT / "tests"))
    for test in suite.all_tests:
        if test.doc.startswith(TEMPLATE_DOC):
            csv_name = CSV_IN_SUITE.search(Path(test.source).read_text(encoding="utf-8")).group(1)
            row_tags = {tag for _, _, tags in read_csv_rows(ROOT / "data" / csv_name) for tag in tags}
            template_tags = {tag for tag in test.tags if tag.lower().startswith("id:")}
            expected = {tag for tag in row_tags if tag.lower().startswith("id:")}
            if template_tags != expected:
                errors.append(f"{test.longname}: template id: tags must equal the IDs in {csv_name}")
            continue
        ids.append(check(test.longname, test.doc, list(test.tags), errors))

    for path in sorted((ROOT / "data").glob("*.csv")):
        for name, doc, tags in read_csv_rows(path):
            ids.append(check(f"{path.name}: {name}", doc, tags, errors))

    ids = [test_id for test_id in ids if test_id]
    errors += [f"{test_id} is used by {count} tests" for test_id, count in Counter(ids).items() if count > 1]

    planned = set(PLAN_ID.findall((ROOT / "docs" / "TEST_PLAN.md").read_text(encoding="utf-8")))
    errors += [f"{test_id} is in the test plan but has no test" for test_id in sorted(planned - set(ids))]
    errors += [f"{test_id} has a test but is not in the test plan" for test_id in sorted(set(ids) - planned)]

    for error in errors:
        print(f"::error::{error}" if "GITHUB_ACTIONS" in os.environ else error)
    print(f"{len(ids)} test IDs checked, {len(errors)} problem(s).")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
