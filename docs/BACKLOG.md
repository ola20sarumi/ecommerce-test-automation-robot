# Backlog — ecommerce-test-automation-robot

Planned improvements after v1.0.1. The items come from gaps the project already documents: the out-of-scope list and uncovered state transitions in [TEST_PLAN.md](TEST_PLAN.md), and the limits of parallel runs recorded in the README timing section.

Each item is sized to fit in one or a few focused commits.

**Size:** S = under 2 h · M = half a day to a day.
**Status:** ☐ open · ◐ in progress · ☑ done.

---

## Week 1: quick wins and housekeeping

| ID | Item | Why | Size | Status |
|---|---|---|:-:|:-:|
| B-01 | Open a GitHub issue for each of BUG-001 to BUG-008 (using the bug template in TEST_PLAN §10.3) and link each from its `known-bug` test | Shows how defects are managed; the README bug reports then point at live issues | S | ☑ |
| B-02 | Add Dependabot for pip and GitHub Actions | Pinned versions go stale; small, regular update pull requests | S | ☑ |
| B-03 | Add a pre-commit hook running `robocop check` and `robocop format` | Catches lint problems before CI does | S | ☑ |
| B-04 | Add test-ID tags (e.g. `id:UI-CHK-002`) alongside the documentation prefix | Lets you run a single test by ID (`--include id:UI-CHK-002`); traceability visible in the report's tag statistics | S | ☑ |
| B-05 | Link the smoke results artifact from the job summary, or publish the smoke report as well | Faster access to failure evidence | S | ☑ |

## Week 2: coverage gaps named in the test plan

| ID | Item | Why | Size | Status |
|---|---|---|:-:|:-:|
| B-06 | Cover the remaining checkout transitions: cancel on Information, cancel on Overview, and "Back Home" after completion | Listed as not covered in TEST_PLAN §6.1 | M | ☑ |
| B-07 | Product detail page: open, add to cart and go back; detect problem_user opening the wrong product | Adds a fifth page object and a new defect | M | ☑ |
| B-08 | Tests for `error_user` and `visual_user` | Two more defective accounts, so more bug reports | M | ☑ |
| B-09 | API: filter bookings by `checkin` / `checkout` date and verify the date semantics | Endpoint feature that isn't covered yet (F-API-03) | S | ☑ |
| B-10 | Check API responses against a JSON schema instead of the hand-written `Value Should Be Of Type` checks | Stronger contract testing; replaces hand-written checks | M | ☑ |

## Week 3: speed and reliability

| ID | Item | Why | Size | Status |
|---|---|---|:-:|:-:|
| B-11 | Log in by setting the session cookie for tests that aren't about login | Skips the login form in most UI tests. Measured saving is about 0.1 s per test (median 0.69 s → 0.59 s), not the 1 s first estimated: the form itself is fast, and most of the setup is loading the page | M | ☑ |
| B-12 | Lift the ~1.7× speed-up limit caused by uneven suites. Planned as Pabot `--testlevelsplit`; done by shortening the dead waits in the longest suites instead | `--testlevelsplit` works with DataDriver but was slower when measured (112 s against 43 s). The shorter waits give 2.79× with 4 processes; see the README timing table | M | ☑ |
| B-13 | Track flaky tests: compare consecutive nightly results and post a summary to the job page | Implements the flaky-rate metric from TEST_PLAN §12. Also lists tests missing from a run | M | ☑ |
| B-14 | Weekly cross-browser run of Chromium, Firefox and WebKit in parallel | Uses the existing `browser` input without slowing the push pipeline | S | ☐ |

## Week 4: broader quality checks and polish

| ID | Item | Why | Size | Status |
|---|---|---|:-:|:-:|
| B-15 | Accessibility checks with axe-core on login, inventory and checkout, injected through `Evaluate JavaScript`, in a separate suite | Listed as a candidate for later in TEST_PLAN §3.2 | M | ☐ |
| B-16 | Simple visual checks: screenshot comparison of key pages with a tolerance | Catches visual_user defects that functional checks miss (seen in B-08: cart icon and Checkout button drawn in the wrong place) | M | ☐ |
| B-17 | Refresh the README and the plans with the new numbers, then cut a `v1.1.0` release with notes | Closes the cycle; a second release shows the project being maintained | S | ☐ |

---

## Working agreement

- Each item ends with a green smoke run, `robocop check` and `robocop format --check` passing, and the test plan inventory (§7) updated when tests are added.
- Commit messages are short imperative sentences without type prefixes.
- Unplanned maintenance (a failing nightly run, a change on one of the two websites) takes priority over backlog items.
