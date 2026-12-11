"""Write a Markdown job summary for a Robot Framework run.

Prints a results table, the failed tests with their test ID and failure
message, and links to the uploaded results and the published report. The
workflows append the output to $GITHUB_STEP_SUMMARY.

Usage: python tools/write_job_summary.py OUTPUT_XML --title TITLE
           [--artifact-url URL] [--report-url URL] [--skipped-label TEXT]
"""

import argparse
import sys
from pathlib import Path

from robot.api import ExecutionResult

MAX_FAILURES = 20
MAX_MESSAGE = 300


def cell(text):
    """Makes text safe for one Markdown table cell."""
    return " ".join(str(text).split()).replace("|", "\\|")


def test_id(test):
    """Returns the test's ``id:`` tag value, or an empty string."""
    return next((tag[3:] for tag in test.tags if tag.lower().startswith("id:")), "")


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("output")
    parser.add_argument("--title", required=True)
    parser.add_argument("--artifact-url", default="")
    parser.add_argument("--report-url", default="")
    parser.add_argument("--skipped-label", default="Skipped")
    args = parser.parse_args()

    print(f"### {args.title}")
    output = Path(args.output)
    if output.is_file():
        result = ExecutionResult(str(output))
        total = result.statistics.total
        print(f"| Passed | Failed | {args.skipped_label} | Elapsed |")
        print("|---|---|---|---|")
        print(f"| {total.passed} | {total.failed} | {total.skipped} | {result.suite.elapsed_time} |")

        failed = [test for test in result.suite.all_tests if test.status == "FAIL"]
        if failed:
            print()
            print("**Failed tests**")
            print()
            print("| ID | Test | Message |")
            print("|---|---|---|")
            for test in failed[:MAX_FAILURES]:
                message = cell(test.message)
                if len(message) > MAX_MESSAGE:
                    message = message[:MAX_MESSAGE] + "…"
                print(f"| {cell(test_id(test))} | {cell(test.longname)} | {message} |")
            if len(failed) > MAX_FAILURES:
                print(f"\n… and {len(failed) - MAX_FAILURES} more; see the report.")
    else:
        print(f"No `{output}` was produced: the run stopped before Robot Framework wrote results. Check the step log.")

    print()
    if args.artifact_url:
        print(
            f"**Evidence:** [download the results]({args.artifact_url}) "
            "(zip with `report.html`, `log.html` and screenshots)."
        )
    else:
        print("**Evidence:** no results were uploaded for this run.")
    if args.report_url:
        print()
        print(f"**Published report:** [{args.report_url}]({args.report_url}) (updated when this run finishes).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
