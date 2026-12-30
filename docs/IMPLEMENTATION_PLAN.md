# Implementation Plan — ecommerce-test-automation-robot

| Field | Value |
|---|---|
| Document | Technical implementation plan for the test automation framework |
| Version | 1.0 |
| Status | Approved 2026-12-09; implemented |
| Related | [TEST_PLAN.md](TEST_PLAN.md) (what is tested and why) |

> **Assumptions are marked like this** and collected again in [section 9](#9-open-questions-and-assumptions).

---

## 1. Architecture overview

### 1.1 Layers

The framework uses four layers. Each one may only call the layer directly below it.

| Layer | Contents | Knows about |
|---|---|---|
| **Test suites** (`tests/`) | Test cases written in business language, tags, setup/teardown wiring | Keywords only. No locators, URLs, HTTP verbs or status-code plumbing |
| **Domain keywords** (`resources/`) | Page objects (UI), service object (API), shared lifecycle keywords | Locators, endpoints, payload shapes, assertions |
| **Libraries** (`libraries/`, third-party) | Browser (Playwright), RequestsLibrary, DataDriver, custom `DataGenerator.py` and `SchemaValidator.py` | Browsers, HTTP, test data |
| **Systems under test** | saucedemo.com, restful-booker.herokuapp.com | — |

```mermaid
flowchart TB
    subgraph T["tests/  — business language"]
        TU["ui/*.robot<br/>login · invalid_login · inventory · cart · checkout"]
        TA["api/*.robot<br/>auth · booking_crud · booking_validation"]
    end

    subgraph R["resources/  — domain keywords"]
        C["common.resource<br/>browser lifecycle, shared asserts"]
        P["pages/*.resource<br/>LoginPage · InventoryPage · CartPage · CheckoutPage"]
        B["api/BookingApi.resource<br/>session, auth, CRUD, response checks"]
    end

    subgraph L["libraries  — technical capability"]
        BR["Browser library<br/>(Playwright, Node.js)"]
        RQ["RequestsLibrary"]
        DD["DataDriver<br/>(CSV → test cases)"]
        DG["DataGenerator.py<br/>(Faker)"]
        SV["SchemaValidator.py<br/>(JSON Schema)"]
    end

    subgraph S["systems under test"]
        SD["saucedemo.com"]
        RB["restful-booker API"]
    end

    CSV[("data/*.csv")] --> DD
    CFG[("config/dev.py · test.py<br/>+ environment variables")] -.-> R

    TU --> C --> P
    TU -.-> DD
    TA --> B
    TA -.-> DD
    P --> BR --> SD
    P --> DG
    B --> RQ --> RB
    B --> DG
    B --> SV
```

### 1.2 CI pipeline flow

```mermaid
flowchart LR
    subgraph PR["Every push / pull request — smoke.yml"]
        A1[checkout] --> A2["robocop check<br/>robocop format --check"]
        A2 --> A3["pip install<br/>rfbrowser init chromium"]
        A3 --> A4["robot --include smoke<br/>-V config/test.py"]
        A4 --> A5[upload results artifact]
    end

    subgraph NIGHT["Nightly 02:00 UTC + manual — regression.yml"]
        B1[checkout] --> B2["pip install<br/>rfbrowser init &lt;browser&gt;"]
        B2 --> B3["pabot --processes 4<br/>--skiponfailure known-bug"]
        B3 --> B4[upload results artifact]
        B4 --> B5[build Pages site]
        B5 --> B6[deploy to GitHub Pages]
    end

    A4 -. status .-> BADGE["README badges"]
    B3 -. status .-> BADGE
    B6 -. link .-> BADGE
```

---

## 2. Folder structure and responsibilities

| Path | Responsibility |
|---|---|
| `tests/ui/login.robot` | Valid login, locked-out user, slow login (performance_glitch_user), logout |
| `tests/ui/invalid_login.robot` | Data-driven negative logins; DataDriver turns every CSV row into one test case. This has to be its own suite (see ADR-005) |
| `tests/ui/inventory.robot` | Product listing, the four sort orders, problem_user catalogue defects |
| `tests/ui/product.robot` | Product detail page: details match the catalogue, add to cart, back to products, problem_user wrong-product defect *(added by backlog B-07)* |
| `tests/ui/cart.robot` | Add/remove, cart badge, cart contents, problem_user add-to-cart defect |
| `tests/ui/checkout.robot` | End-to-end purchase, price/tax/total calculation, form validation, problem_user form defect |
| `tests/api/auth.robot` | Token creation, bad credentials |
| `tests/api/booking_crud.robot` | Create / get / PUT / PATCH / delete, authorisation (403) and not-found (404) cases |
| `tests/api/booking_filter.robot` | Date filters on `GET /booking`: day before / same day / day after a booking's own dates, and an unreadable date *(added by backlog B-09)* |
| `tests/api/booking_validation.robot` | Data-driven invalid and boundary booking payloads *(added by this plan to strengthen the API layer, see TEST_PLAN §5.2)* |
| `resources/common.resource` | Suite/test setup and teardown, screenshot on failure, shared assertions such as `List Should Be Sorted`. UI suites import **only** this file |
| `resources/pages/*.resource` | One page object per screen: locators in `*** Variables ***`, actions and checks in `*** Keywords ***` |
| `resources/api/BookingApi.resource` | HTTP session with retries, auth, CRUD, "try to…" keywords that return the raw response for negative tests, response and schema checks, clean-up of created bookings |
| `libraries/DataGenerator.py` | Faker-based keywords: `Generate Checkout Customer`, `Generate Booking Payload`, `Generate Partial Booking Update`. Set `FAKER_SEED` to get the same data again |
| `libraries/SchemaValidator.py`, `schemas/restful_booker.json` | `Should Match Schema    ${body}    <contract>`: validates a response against a named JSON Schema contract (draft 2020-12, date formats checked, no unexpected fields) and lists every problem with its JSON path. `BookingApi.resource` calls it for every successful response *(added by backlog B-10)* |
| `data/invalid_logins.csv` | Rows for the negative login tests (test name, inputs, expected error, documentation) |
| `data/invalid_bookings.csv` | Rows for invalid booking payloads *(new)* |
| `config/dev.py` | Local runs: browser visible, 10 s timeout |
| `config/test.py` | CI and Docker: headless, 20 s timeout |
| `.github/dependabot.yml` | Weekly update pull requests for Python packages and GitHub Actions |
| `.github/workflows/smoke.yml` | Lint, format check and smoke run on every push and pull request |
| `.github/workflows/regression.yml` | Nightly and manual full run with Pabot, artifacts, GitHub Pages |
| `Dockerfile`, `.dockerignore` | Repeatable runtime: Python 3.12, Node 22, Chromium |
| `requirements.txt` | Pinned Python dependencies |
| `tools/check_test_ids.py` | Checks that each test's `id:` tag matches its documentation ID and the test plan inventory (CI lint job, pre-commit) |
| `tools/write_job_summary.py` | Job summary for the smoke and regression workflows: totals, failed tests with ID and message, links to the results artifact and the published report |
| `tools/compare_results.py` | Compares a regression run with the previous nightly: changed results count as flaky if both runs used the same commit; also lists missing tests |
| `requirements-dev.txt`, `.pre-commit-config.yaml` | Optional pre-commit hook: Robocop format and check on staged files |
| `pyproject.toml` | Robocop lint and format configuration |
| `docs/` | This plan and the test plan |
| `results/` | Generated output. Git-ignored |

---

## 3. Design principles and coding standards

### 3.1 Principles

1. **Page Object / Service Object pattern.** Each screen of saucedemo has one `.resource` file. All restful-booker access goes through one `BookingApi.resource`.
2. **Test files contain no locators and no raw HTTP calls.** A reviewer must be able to read a test aloud to a product owner. Enforcement: code review, plus a `grep` check in CI for `data-test=`, `css=`, `On Session` and `http` under `tests/`.
3. **Keywords assert, tests compose.** Checks live in keywords named `… Should …`, so failure messages are written once and are specific.
4. **Every test is independent.** Each UI test gets a new browser context and logs in on its own. Each API test creates its own booking. No test depends on run order.
5. **No hard-coded secrets.** Credentials are read from environment variables, with the public demo values as fallbacks.
6. **No `Sleep`.** Waiting is handled by Playwright's auto-waiting and explicit `Wait For Elements State`.

### 3.2 Naming conventions

| Item | Convention | Example |
|---|---|---|
| Test suite file | `snake_case.robot` | `booking_crud.robot` |
| Resource file | `PascalCase.resource` (page/service name) | `CheckoutPage.resource` |
| Python library | `PascalCase.py`, class name = file name | `DataGenerator.py` |
| Test case | Title Case sentence describing behaviour | `Removing The Last Product Hides The Cart Badge` |
| Action keyword | Imperative verb phrase | `Add Product To Cart` |
| Assertion keyword | `… Should …` | `Cart Badge Should Show` |
| Negative-path API keyword | `Try To …`, returns the response, asserts nothing | `Try To Delete Booking` |
| Locator variable | `${<PAGE>_<ELEMENT>}` upper snake case | `${LOGIN_ERROR_MESSAGE}` |
| Suite/global variable | Upper snake case | `${AUTH_TOKEN}` |
| Local variable | Lower snake case | `${booking_id}` |
| Known defect test | Title states the **expected** behaviour; doc starts with `KNOWN BUG:` | `Problem User Sees The Correct Product Images` |

### 3.3 Locator policy

1. `data-test` attributes, which saucedemo provides on almost every element.
2. `id=` only where no `data-test` exists (for example the burger menu button).
3. Text-based Playwright selectors (`:text-is()`) only to pick a product **by name** within a list.
4. Never XPath with positional indexes or styling classes. The one exception is `img.inventory_item_img`, because images have no common `data-test` value; this is documented in the page object.

### 3.4 Documentation requirements

- Every suite has `Documentation` in `*** Settings ***`.
- Every test case has `[Documentation]` stating the expected behaviour in one or two sentences.
- Every keyword has `[Documentation]`. Template keywords say which suite uses them.
- Every resource and library file has a module-level docstring or `Documentation`.

### 3.5 Robocop rules (lint and format)

Robocop 6+ includes the former Robotidy formatter (see ADR-006). Configuration lives in `pyproject.toml`:

| Setting | Value | Reason |
|---|---|---|
| `line-too-long` | 120 | Room for keyword + locator + assertion without wrapping every line |
| `too-many-calls-in-test-case` | max 10 | Long tests mean a missing domain keyword |
| `sleep-keyword-used` | enabled at error level (disabled by default in Robocop) | No `Sleep` |
| `missing-doc-*` | error level | Enforces section 3.4 |
| Formatter | Robocop default formatter set; `SplitTooLongLine` at 120 | Consistent diffs |
| CI gate | `robocop check` and `robocop format --check --diff` must pass | Lint failures block the smoke job |

---

## 4. Architecture Decision Records

Format: Context → Decision → Consequences. Status for all: **Accepted** (2026-12-09).

### ADR-001 — Browser library (Playwright) instead of SeleniumLibrary
- **Context:** The UI suite has to be stable on shared CI runners and must run in parallel.
- **Decision:** Use Browser library 19+ (Playwright).
- **Consequences:**
  - ➕ Built-in auto-waiting, so no `Sleep` or explicit waits for most actions.
  - ➕ Browser *contexts* give cheap, fully isolated sessions per test.
  - ➕ Built-in assertion operators (`Get Text  ${loc}  ==  Products`) retry until timeout.
  - ➕ Chromium, Firefox and WebKit come from one install.
  - ➖ Needs Node.js and `rfbrowser init`, which adds a CI step and image size.
  - ➖ Fewer online examples than SeleniumLibrary.

### ADR-002 — RequestsLibrary for API tests
- **Context:** restful-booker is a plain JSON REST API.
- **Decision:** Use RequestsLibrary sessions (`POST On Session` and so on) and wrap every call in `BookingApi.resource`.
- **Consequences:**
  - ➕ Standard, well known, with `expected_status` built in.
  - ➕ Sessions give connection reuse and retries (`max_retries`, `backoff_factor`).
  - ➖ No built-in JSON-schema validation. *Resolved by backlog B-10:* responses are checked against JSON Schema contracts with the `jsonschema` package, through the small `SchemaValidator.py` library.

### ADR-003 — Pabot for parallel execution
- **Context:** The full regression run takes several minutes sequentially, mostly UI time.
- **Decision:** Use Pabot with suite-level splitting and 4 processes in CI.
- **Consequences:**
  - ➕ Close to linear speed-up, because the tests are independent (principle 4).
  - ➖ The longest suite caps the gain. Test-level splitting was measured in backlog B-12 and rejected: it works with DataDriver, but starting a process and a browser per test makes it much slower (112 s against 43 s).
  - ➖ Pabot starts its workers with the `robot` command on `PATH`, so the virtual environment must be activated.
  - Measured (README timing table): 4 processes give a 2.79× speed-up locally (119.2 s → 42.8 s, 87 tests). CI was last measured with 65 tests: 1.71× (31.8 s → 18.6 s).
  - ➖ The suite teardown runs once per process. That's acceptable because clean-up only touches resources the same process created.

### ADR-004 — Python variable files plus environment variables, not `.env`
- **Context:** Settings differ per environment (headless, timeouts). Secrets must not be in git.
- **Decision:** `config/dev.py` and `config/test.py` are loaded with `-V`, and each reads `os.getenv(...) or <default>`. Single values can be overridden with `-v NAME:value`.
- **Consequences:**
  - ➕ Native to Robot Framework, with no extra dependency.
  - ➕ Python logic allowed (bool parsing, fallbacks).
  - ➕ Works the same locally, in Docker and in GitHub Actions, where secrets are injected as env vars.
  - ➖ No automatic `.env` loading. **Assumption:** that's acceptable because the public demo credentials work as defaults.

### ADR-005 — DataDriver for CSV-driven tests
- **Context:** The negative login and invalid-payload tests are tables of inputs and expected outcomes.
- **Decision:** Use `robotframework-datadriver` with `Test Template`.
- **Consequences:**
  - ➕ One reported test per row, with its own name, documentation and tags.
  - ➕ Testers can add cases without touching Robot code.
  - ➖ DataDriver replaces **all** tests in a suite, so data-driven tests need their own suites (`invalid_login.robot`, `booking_validation.robot`).

### ADR-006 — Robocop 6+ as linter *and* formatter (replaces Robotidy)
- **Context:** Robotidy has been merged into Robocop (`robocop format`) and standalone Robotidy is deprecated.
- **Decision:** Use one tool and one config section in `pyproject.toml`.
- **Consequences:**
  - ➕ One dependency.
  - ➕ Lint and format rules can't conflict.
  - ➖ Differs from the original brief, which said "Robotidy". The README explains the change.

### ADR-007 — Known defects asserted as *expected* behaviour and reported as skipped
- **Context:** problem_user has intentional bugs. The tests must find them without turning the nightly run red every day.
- **Decision:** Tests check the **correct** behaviour and are tagged `known-bug`. Regression runs use `--skiponfailure known-bug`; smoke runs use `--exclude known-bug`.
- **Consequences:**
  - ➕ The report shows every known bug as SKIP with the real failure message.
  - ➕ If a bug is fixed, the test turns PASS and someone notices.
  - ➖ Needs discipline: never tag a new, unexplained failure as `known-bug`.

### ADR-008 — One browser per suite, one context per test
- **Decision:** `New Browser` in Suite Setup, and `New Context` + `New Page` in Test Setup.
- **Consequences:**
  - ➕ Full isolation (cookies, localStorage, cart) at about 100 ms per test instead of seconds for a new browser.
  - ➕ Works the same under Pabot.

### ADR-009 — Screenshot from Test Teardown, not Browser's run-on-failure hook
- **Context:** Browser's hook only fires when a *Browser* keyword fails, not when a BuiltIn assertion such as `Lists Should Be Equal` fails.
- **Decision:** Disable the hook and take a full-page screenshot in Test Teardown whenever the test did **not** pass.
- **Consequences:**
  - ➕ Every failed UI test gets exactly one screenshot, embedded in `log.html`.
  - ➕ "Not passed" rather than "failed" matters: `--skiponfailure` has already turned a `known-bug` failure into SKIP when the teardown runs, so `Run Keyword If Test Failed` would never capture evidence for known bugs.

---

## 5. CI/CD design

| Aspect | smoke.yml | regression.yml |
|---|---|---|
| Trigger | `push` (all branches), `pull_request`, manual | `schedule` 02:00 UTC daily, `workflow_dispatch` |
| Manual inputs | — | environment (`dev`/`test`), browser (`chromium`/`firefox`/`webkit`), processes |
| Jobs | `lint` → `smoke` | `regression` → `deploy-report` |
| Runtime | Python 3.12, Node 22, Chromium only | Python 3.12, Node 22, selected browser |
| Command | `robot -V config/test.py --include smoke --exclude known-bug` | `pabot --processes 4 -V config/test.py --skiponfailure known-bug` |
| Artifacts | `results/` (output.xml, log, report, screenshots), 14 days | Same, 30 days |
| Publishing | — | `report.html` and `log.html` deployed to GitHub Pages, with an `index.html` redirect |
| Concurrency | Cancel older runs on the same ref | One run at a time |
| Secrets | `SAUCE_PASSWORD`, `BOOKER_USERNAME`, `BOOKER_PASSWORD` (optional, since defaults exist) | Same |
| Target duration | < 3 minutes | < 10 minutes |

**Status badges** in the README: Smoke workflow status, Regression workflow status, a link to the latest report on GitHub Pages, and static badges for Robot Framework, Python, Playwright and Robocop.

**Actions versions** are pinned to the current major versions at implementation time (checked: checkout v7, setup-python v7, setup-node v7, upload-artifact v7, upload-pages-artifact v5, deploy-pages v5, configure-pages v6).

---

## 6. Flaky test prevention

| Cause of flakiness | Prevention in this framework |
|---|---|
| Timing / slow rendering | Playwright auto-waits for every action. Assertions use Browser's retrying operators (`Get Text … ==`). Timeouts come from config (10 s local, 20 s CI). `Sleep` is banned by Robocop. |
| State leaking between tests | New browser context per test. Each API test creates its own booking. Nothing depends on test order. |
| Shared data collisions (restful-booker is public and shared) | Faker generates unique names. Tests only read back bookings they created, by id, never "the first booking in the list". |
| Third-party API cold starts and 5xx blips (Heroku) | RequestsLibrary session with `max_retries=3`, `backoff_factor=0.5`, 30 s timeout. |
| Brittle locators | `data-test` attributes first (section 3.3). |
| Data-dependent assertions | Expected values are *computed* (sorted copy, catalogue prices, 8% tax) rather than hard-coded. |
| Parallel interference | Each Pabot process has its own browser. No shared files or global state. |
| Hidden flakiness | `--rerunfailed` is **not** used automatically. A flaky test is quarantined with a `flaky` tag and a GitHub issue (TEST_PLAN §12). |

---

## 7. Phased implementation roadmap

Each phase ends with a green local run and green CI before the next starts. Commit messages are short imperative sentences without type prefixes (e.g. "Add cart page object and cart tests").

### Phase 0 — Repository setup, tooling, linting, CI skeleton
- **Goal:** An empty but fully linted and CI-connected repository.
- **Tasks:**
  1. `.gitignore`, `requirements.txt` (pinned), `pyproject.toml` with Robocop config.
  2. Folder skeleton.
  3. `smoke.yml` with lint job only.
  4. README stub with badges.
- **Definition of done:**
  - `pip install -r requirements.txt` and `rfbrowser init chromium` succeed on a clean machine.
  - `robocop check` and `robocop format --check` run (zero files is OK).
  - The CI lint job is green on GitHub.
- **Commits:**
  - `Initialise repository with gitignore and pinned dependencies`
  - `Configure robocop linting and formatting`
  - `Add smoke workflow with lint job`
  - `Add test plan and implementation plan`

### Phase 1 — Framework core and login tests
- **Goal:** The browser lifecycle, config and first page object work end to end.
- **Tasks:**
  1. `config/dev.py` and `config/test.py`.
  2. `common.resource` (setup, teardown, screenshot on failure).
  3. `LoginPage.resource` and `InventoryPage.resource` (only what login needs).
  4. `login.robot` (UI-LOGIN-001 to 004).
  5. Smoke job runs `--include smoke`.
- **Definition of done:**
  - Login tests pass headless and headed.
  - A deliberately failing test produces an embedded screenshot.
  - Robocop is clean and CI is green.
- **Commits:**
  - `Add dev and test variable files with env var credentials`
  - `Add browser lifecycle and screenshot-on-failure keywords`
  - `Add login page object and login tests`
  - `Run smoke tests on push and pull request`

### Phase 2 — Remaining UI flows
- **Goal:** Catalogue, cart and checkout fully covered, including problem_user defects.
- **Tasks:**
  1. `DataGenerator.py`: checkout needs generated customers. *Moved here from phase 4 during implementation.*
  2. Finish `InventoryPage`, `CartPage` and `CheckoutPage`.
  3. `inventory.robot`, `cart.robot` and `checkout.robot`.
  4. `known-bug` handling (ADR-007).
- **Definition of done:**
  - All non-`known-bug` UI tests pass 3 consecutive times.
  - Each `known-bug` test fails for the documented reason.
- **Commits:**
  - `Add Faker-based DataGenerator keyword library`
  - `Add inventory page object with sorting assertions`
  - `Cover product listing and sorting`
  - `Add cart page object and cart tests`
  - `Add checkout page object with price verification`
  - `Detect problem_user defects tagged known-bug`

### Phase 3 — API tests
- **Goal:** Full booking lifecycle and authorisation coverage.
- **Tasks:**
  1. `BookingApi.resource`, with session retries and booking clean-up.
  2. `auth.robot` and `booking_crud.robot`.
  3. Type and format checks.
- **Definition of done:**
  - All API tests pass 3 times in a row.
  - No bookings are left behind by the suite.
- **Commits:**
  - `Add restful-booker service keywords with retrying session`
  - `Cover auth token creation and bad credentials`
  - `Cover booking create, read, update, patch and delete`
  - `Add authorisation and not-found negative tests`

### Phase 4 — Data-driven tests and custom Python library
- **Goal:** Test data separated from test logic.
- **Tasks:**
  1. DataDriver suites `invalid_login.robot` and `booking_validation.robot` with their CSVs.
  2. `Generate Booking Payload With` keyword for single-field invalid payloads.
- **Definition of done:**
  - Every CSV row appears as its own test in the report.
  - Running twice with the same `FAKER_SEED` generates identical data.
- **Commits:**
  - `Add data-driven invalid login tests from CSV`
  - `Add data-driven invalid booking payload tests`

### Phase 5 — Parallel execution, Docker and reporting
- **Goal:** A fast, repeatable full run with published reports.
- **Tasks:**
  1. Run with Pabot and measure the time against a sequential run.
  2. `regression.yml` with artifacts and GitHub Pages.
  3. `Dockerfile` and `.dockerignore`.
- **Definition of done:**
  - Pabot and sequential runs give the same pass, fail and skip counts.
  - The nightly run publishes the report to Pages.
  - `docker run` passes the smoke suite.
- **Commits:**
  - `Add pabot parallel execution`
  - `Add nightly regression workflow publishing reports to GitHub Pages`
  - `Add Dockerfile for containerised test runs`

### Phase 6 — README, bug reports, final review
- **Goal:** A project a reviewer understands in 5 minutes.
- **Tasks:**
  1. README with strategy, how to run, bug reports and timing table.
  2. Final Robocop pass.
  3. Check every test has documentation and tags.
  4. Tag `v1.0.0`.
- **Definition of done:** Project DoD (section 8) met.
- **Commits:**
  - `Write README with strategy, usage and bug reports`
  - `Record sequential vs parallel execution times`
  - `Release v1.0.0`

> **Note on history:** a first version of the framework was written before this planning step was requested. After approval it was revised to match this plan and committed phase by phase, following the roadmap above (Q1).

---

## 8. Definition of Done (project)

- [x] Every test case in TEST_PLAN §7 is implemented, or explicitly deferred with a reason.
- [x] `robocop check` reports zero issues and `robocop format --check` reports no changes.
- [x] No locators, URLs or `On Session` calls in `tests/` (grep check passes).
- [x] Every suite, test and keyword has documentation; every test has a level tag (`smoke`/`regression`) and a layer tag (`ui`/`api`).
- [x] The full regression run passes 3 consecutive times locally and in CI. `known-bug` tests are reported as SKIP.
- [x] The smoke workflow takes under 3 minutes and the nightly workflow under 10 minutes (measured: smoke job 53 s, regression job about 1 min).
- [x] Docker smoke run passes (verified by the `docker.yml` workflow on GitHub Actions: image built, 13/13 smoke tests passed).
- [x] The latest report is published on GitHub Pages and linked from the README.
- [x] The README has every required section; the timing table is filled in with real numbers.
- [x] No secrets in the repository (checked with `git grep` for tokens and passwords other than documented public defaults).
- [x] Git history has one logical change per commit, with short imperative messages (no type prefixes).

---

## 9. Open questions and assumptions

| # | Question / assumption | Proposed default |
|---|---|---|
| Q1 | **Decided:** keep the existing code, revise it to match the plan, commit phase by phase. | — |
| Q2 | ~~Project name~~ **Decided 2026-12-09:** `ecommerce-test-automation-robot` everywhere (folder, GitHub repository, README, badges, Docker image). | — |
| Q3 | **Decided:** Robocop 6+ `format` replaces Robotidy (ADR-006). | — |
| Q4 | **Decided:** CI and Docker 3.12, local 3.14. | — |
| Q5 | **Decided:** `booking_validation.robot` added; API 34 vs UI 31 tests. | — |
| Q6 | **Decided:** GitHub owner `ola20sarumi`. | — |
| A1 | *Assumption:* the public demo credentials can appear as code defaults because the systems under test publish them; real values come from env vars or GitHub Secrets. | — |
| A2 | *Assumption:* the nightly run may make about 150 requests per night against restful-booker, which is a free public practice API. | — |
| A3 | *Assumption:* Chromium only on push/PR. Firefox and WebKit run only on manual dispatch. | — |
