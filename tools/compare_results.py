"""Compare two Robot Framework runs and write a Markdown flaky-test summary.

A test is flaky when its result changed between two runs of the same code
(docs/TEST_PLAN.md, section 12). When the code differs between the runs, the
changes are listed but not counted as flaky, because the commit may explain
them. Tests missing from the current run are listed too, so a run that
silently drops tests is noticed.

Known-bug tests are compared like any other: SKIP -> PASS means the defect
did not show this time.

Usage: python tools/compare_results.py CURRENT_XML PREVIOUS_XML
           [--same-code] [--previous-url URL]
"""

import argparse
import sys

from robot.api import ExecutionResult
from write_job_summary import cell, test_id

MAX_MESSAGE = 200


def load(path):
    """Returns the tests of a run, keyed by test ID (or full name without one)."""
    return {test_id(test) or test.longname: test for test in ExecutionResult(path).suite.all_tests}


def reason(current, previous):
    """Returns the message of the run that did not pass, preferring the current one."""
    test = current if current.status != "PASS" else previous
    # Skip-on-failure puts the real message after this heading.
    message = cell(test.message.split("Original failure:")[-1])
    return message if len(message) <= MAX_MESSAGE else message[:MAX_MESSAGE] + "…"


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("current")
    parser.add_argument("previous")
    parser.add_argument("--same-code", action="store_true", help="both runs used the same commit")
    parser.add_argument("--previous-url", default="")
    args = parser.parse_args()

    current, previous = load(args.current), load(args.previous)
    common = [key for key in current if key in previous]
    changed = [key for key in common if current[key].status != previous[key].status]
    missing = [key for key in previous if key not in current]
    added = len(current) - len(common)

    name = f"[previous nightly run]({args.previous_url})" if args.previous_url else "previous nightly run"
    print("### Flaky tests")
    print(f"Compared {len(common)} tests with the {name}.")
    print()
    if not args.same_code:
        print(f"**Results changed: {len(changed)}.** The code changed between the runs, so these don't count as flaky.")
    elif common:
        print(f"**Flaky: {len(changed)} of {len(common)} ({len(changed) / len(common):.1%}).** Both runs used the same code.")
    else:
        print("The runs have no tests in common.")

    if changed:
        print()
        print("| ID | Test | Previous | Current | Message |")
        print("|---|---|---|---|---|")
        for key in changed:
            now, before = current[key], previous[key]
            print(
                f"| {cell(test_id(now))} | {cell(now.longname)} | {before.status} | {now.status} "
                f"| {reason(now, before)} |"
            )
    if missing:
        print()
        print(f"**Missing from this run ({len(missing)}):** {', '.join(cell(key) for key in missing)}")
    if added:
        print()
        print(f"New tests since the previous run: {added}.")
    print()
    return 0


if __name__ == "__main__":
    sys.exit(main())
