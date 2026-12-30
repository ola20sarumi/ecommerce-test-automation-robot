# ecommerce-test-automation-robot

[![Smoke](https://github.com/ola20sarumi/ecommerce-test-automation-robot/actions/workflows/smoke.yml/badge.svg)](https://github.com/ola20sarumi/ecommerce-test-automation-robot/actions/workflows/smoke.yml)
[![Regression](https://github.com/ola20sarumi/ecommerce-test-automation-robot/actions/workflows/regression.yml/badge.svg)](https://github.com/ola20sarumi/ecommerce-test-automation-robot/actions/workflows/regression.yml)
[![Latest report](https://img.shields.io/badge/report-GitHub%20Pages-blue)](https://ola20sarumi.github.io/ecommerce-test-automation-robot/)
![Robot Framework](https://img.shields.io/badge/Robot%20Framework-7.5-00c0b5?logo=robotframework&logoColor=white)
![Python](https://img.shields.io/badge/Python-3.11%2B-3776ab?logo=python&logoColor=white)
![Playwright](https://img.shields.io/badge/Browser%20library-Playwright-2ead33?logo=playwright&logoColor=white)
![Robocop](https://img.shields.io/badge/lint%20%26%20format-Robocop-orange)
[![Docker](https://github.com/ola20sarumi/ecommerce-test-automation-robot/actions/workflows/docker.yml/badge.svg)](https://github.com/ola20sarumi/ecommerce-test-automation-robot/actions/workflows/docker.yml)

UI and API test automation framework built with **Robot Framework**. It tests an e-commerce web shop ([SauceDemo](https://www.saucedemo.com)) through the browser and a booking REST service ([restful-booker](https://restful-booker.herokuapp.com)) through its API.

**87 automated tests** (46 UI, 41 API) · **13 smoke tests in ~15 s** · **20 defects found and documented** · lint-clean · runs in parallel, in Docker and in GitHub Actions.

---

## Contents

- [What this project demonstrates](#what-this-project-demonstrates)
- [Test strategy](#test-strategy)
- [Tech stack](#tech-stack)
- [Project structure](#project-structure)
- [Getting started](#getting-started)
- [How to run](#how-to-run)
- [Bugs found](#bugs-found)
- [Execution time: sequential vs parallel](#execution-time-sequential-vs-parallel)
- [CI/CD](#cicd)
- [Code quality](#code-quality)

---

## What this project demonstrates

| Skill | Where to look |
|---|---|
| **Test planning** (ISO/IEC/IEEE 29119-3 test plan, risk-based prioritisation, test design techniques) | [`docs/TEST_PLAN.md`](docs/TEST_PLAN.md) |
| **Framework design** (layered architecture, Page Object pattern, decision records) | [`docs/IMPLEMENTATION_PLAN.md`](docs/IMPLEMENTATION_PLAN.md), `resources/` |
| **Readable tests**: business language only, no locators or HTTP calls in test files (checked in CI) | `tests/` |
| **UI automation** with Playwright: auto-waiting, a fresh browser context per test, screenshots on failure | `resources/common.resource`, `resources/pages/` |
| **API testing**: CRUD, auth, status codes, field types, partial updates, clean-up of test data | `resources/api/BookingApi.resource`, `tests/api/` |
| **Data-driven testing**: CSV → one reported test per row (DataDriver) | `data/*.csv`, `tests/ui/invalid_login.robot`, `tests/api/booking_validation.robot` |
| **Custom Python keyword library** (Faker, reproducible with a seed) | `libraries/DataGenerator.py` |
| **API contract testing** with JSON Schema: every successful response is checked against its contract | `schemas/restful_booker.json`, `libraries/SchemaValidator.py` |
| **Computed test oracles**: sorting compared with a sorted copy; totals recalculated from catalogue prices | `InventoryPage.resource`, `CheckoutPage.resource` |
| **Defect detection and reporting** | [Bugs found](#bugs-found) |
| **Parallel execution, CI/CD, Docker** | Pabot, `.github/workflows/`, `Dockerfile` |
| **Clean code**: Robocop lint and format gate | `pyproject.toml` |

---

## Test strategy

The full strategy is in [`docs/TEST_PLAN.md`](docs/TEST_PLAN.md). This is the short version.

### What is tested, and why

| Area | Tests | Why it matters |
|---|:-:|---|
| Login (valid, locked-out, 7 invalid credential classes, slow login, logout) | 11 | Entry point to every journey; security relevance |
| Product catalogue (listing, 4 sort orders, images) | 9 | Main discovery path; sorting has a precise oracle |
| Cart (add, remove, badge, contents) | 7 | Revenue; state must stay consistent across pages |
| Checkout (end-to-end, price / 8% tax / total, form validation) | 4 | **Highest risk: money.** Totals are recalculated, not hard-coded |
| API auth (token, bad credentials) | 4 | Gate for every write operation |
| API booking CRUD, authorisation (403), not found (404), list and filter | 16 | Core data contract: status codes, fields, types |
| API input validation and boundary values (data-driven) | 14 | Negative and boundary coverage belongs at the cheapest layer |

**Test pyramid.** There are 46 UI tests (14 of them detect planted defects) and 41 API tests, but every combinatorial and negative check of the service sits at the API layer; each UI test covers one user-visible rule. An API test runs in ~0.5 s against ~1.6 s for a UI test, and it has one source of flakiness (the network) instead of three. SauceDemo has no public API, so its business rules can only be checked through the UI. Those UI tests are kept to one per rule, and all combinatorial negative testing is done at API level.

**Techniques used:** equivalence partitioning (credential and payload classes), boundary value analysis (price −1 / 0 / 1, cart badge 0 → 1 → 0, check-out before check-in), state transitions (checkout flow), decision table (token valid/invalid/missing × PUT/PATCH/DELETE), and error guessing (problem_user).

### Out of scope

| Not tested | Reason |
|---|---|
| Performance / load | Shared public demo services; load would be abusive and the results meaningless |
| Security testing | Not authorised on third-party systems. One SQL-injection *input class* is kept as a functional negative test |
| Visual regression, accessibility audit | Need separate tooling and baselines; candidates for a later phase |
| Mobile layouts, `error_user` / `visual_user` | Not in the brief |
| Cross-browser on every push | Firefox and WebKit run on manual dispatch, to keep feedback fast |

### Tagging strategy

| Tag | Meaning | Used by |
|---|---|---|
| `smoke` | Critical-path (P1) checks, ~15 s in total | Every push / PR |
| `regression` | Every test in the full suite (set at suite level) | Nightly run |
| `ui` / `api` | Layer; exactly one per test | Running one layer |
| `negative` | Invalid input or unauthorised action | Reporting |
| `known-bug` | Asserts the **correct** behaviour of a documented defect | Reported as **SKIP** with the real failure message (`--skiponfailure known-bug`); excluded from smoke |
| `id:<test ID>` | The test's ID from the test plan, e.g. `id:UI-CHK-002`; exactly one per test | Running one test: `--include id:UI-CHK-002`; traceability in the report's tag statistics |
| `issue-<n>` | Links a `known-bug` test to its GitHub issue | Shown as a link in the report's tag statistics (`--tagstatlink` in the regression workflow) |
| `login`, `inventory`, `product`, `cart`, `checkout`, `auth`, `booking`, `filter`, `validation` | Feature area | Running one area while developing |

How known bugs are handled: a `known-bug` test fails for the documented reason, so the report shows it as *skipped*, with a screenshot for UI tests. The nightly build stays green for known issues, but turns red for any **new** failure. If a bug is fixed, its test passes, which flags that the tag should be removed.

---

## Tech stack

| Tool | Purpose |
|---|---|
| [Robot Framework 7.5](https://robotframework.org) | Test framework |
| Python 3.11+ (CI and Docker use 3.12) | Runtime and custom keyword library |
| [Browser library](https://robotframework-browser.org) (Playwright) | UI automation, chosen over SeleniumLibrary for auto-waiting and cheap isolated contexts |
| [RequestsLibrary](https://github.com/MarketSquare/robotframework-requests) | API testing |
| [DataDriver](https://github.com/Snooz82/robotframework-datadriver) | CSV-driven test generation |
| [Faker](https://faker.readthedocs.io) | Realistic test data (`libraries/DataGenerator.py`) |
| [jsonschema](https://python-jsonschema.readthedocs.io) | API response contracts, draft 2020-12 with date format checks (`libraries/SchemaValidator.py`) |
| [Pabot](https://pabot.org) | Parallel execution |
| [Robocop](https://robocop.dev) 6+ | Linter **and** formatter. Robotidy has been merged into Robocop as `robocop format` |
| GitHub Actions, GitHub Pages | CI and published reports |
| Docker | Repeatable runtime |

---

## Project structure

```
ecommerce-test-automation-robot/
├── tests/                         # WHAT is tested: business-language test cases only
│   ├── ui/
│   │   ├── login.robot            # valid, locked-out, slow login, logout
│   │   ├── invalid_login.robot    # data-driven from data/invalid_logins.csv
│   │   ├── inventory.robot        # listing, sorting, problem_user catalogue bugs
│   │   ├── product.robot          # product detail page, problem_user and visual_user catalogue bugs
│   │   ├── cart.robot             # add/remove, badge, contents
│   │   └── checkout.robot         # end-to-end purchase, price/tax/total, validation
│   └── api/
│       ├── auth.robot             # token creation, bad credentials
│       ├── booking_crud.robot     # create/get/PUT/PATCH/delete, 403s, 404s, list/filter
│       ├── booking_validation.robot  # data-driven from data/invalid_bookings.csv
│       └── booking_filter.robot   # date filters on GET /booking (boundary values)
├── resources/                     # HOW it is tested: locators, endpoints, assertions
│   ├── common.resource            # browser lifecycle, screenshot on failure, shared checks
│   ├── pages/                     # Page Objects, one per screen
│   │   ├── LoginPage.resource
│   │   ├── InventoryPage.resource
│   │   ├── ProductPage.resource
│   │   ├── CartPage.resource
│   │   └── CheckoutPage.resource
│   └── api/BookingApi.resource    # service object for restful-booker
├── libraries/
│   ├── DataGenerator.py           # custom Python keywords using Faker
│   └── SchemaValidator.py         # Should Match Schema: JSON Schema contract checks
├── schemas/restful_booker.json    # response contracts: auth token, booking, created booking, id list
├── data/                          # CSV inputs for data-driven suites
├── config/                        # variable files: dev.py (local), test.py (CI/Docker)
├── docs/                          # TEST_PLAN.md, IMPLEMENTATION_PLAN.md
├── .github/workflows/             # smoke.yml (push/PR), regression.yml (nightly + manual)
├── Dockerfile
├── requirements.txt               # pinned dependencies
├── requirements-dev.txt           # adds pre-commit for local development
├── .pre-commit-config.yaml        # Robocop format + check before each commit
├── tools/check_test_ids.py        # test-ID tags vs documentation vs test plan
├── tools/write_job_summary.py     # CI job summary: totals, failed tests, links to results
├── tools/compare_results.py       # flaky tests: compares a run with the previous nightly
└── pyproject.toml                 # Robocop lint + format configuration
```

**Layering rule:** `tests/` → `resources/` → libraries → system under test. Test files never contain locators, URLs or HTTP calls; the smoke workflow fails if they do. UI suites import only `common.resource`, which pulls in the page objects.

---

## Getting started

Prerequisites: **Python 3.11+**, **Node.js 18+** (needed by the Browser library), Git.

```bash
git clone https://github.com/ola20sarumi/ecommerce-test-automation-robot.git
cd ecommerce-test-automation-robot

python -m venv .venv
# Windows (PowerShell):  .venv\Scripts\Activate.ps1
# macOS / Linux:         source .venv/bin/activate

pip install -r requirements.txt
rfbrowser init chromium        # downloads the Playwright Node packages and Chromium
```

Keep the virtual environment **activated** when you run Pabot: it starts worker processes with the `robot` command on your `PATH`.

### Configuration and credentials

| Setting | How to change it |
|---|---|
| Environment | `-V config/dev.py` (visible browser, 10 s timeout) or `-V config/test.py` (headless, 20 s) |
| Headless | `-v HEADLESS:True` / `-v HEADLESS:False` |
| Browser | `-v BROWSER:firefox` (after `rfbrowser init firefox`) |
| Credentials | Env vars `SAUCE_PASSWORD`, `BOOKER_USERNAME`, `BOOKER_PASSWORD`. Defaults are the public demo values the two sites publish; nothing else is stored in the repo. The UI password is typed with `Fill Secret`, so it never appears in logs |
| Reproducible data | Env var `FAKER_SEED=1234` makes the generated customers and bookings the same on every run |

---

## How to run

All commands are run from the project root with the virtual environment activated.

### Locally

```bash
# Full suite, browser visible
robot -V config/dev.py --outputdir results tests

# Full suite, headless, known bugs reported as SKIP (same as the nightly CI run)
robot -V config/test.py --skiponfailure known-bug --outputdir results tests

# One suite / one test
robot -V config/dev.py --outputdir results tests/ui/checkout.robot
robot -V config/dev.py --outputdir results -t "Order Total Is Item Total Plus Tax" tests
```

### With tags

```bash
robot -V config/test.py --include smoke --exclude known-bug --outputdir results tests   # smoke (as in CI)
robot -V config/test.py --include api --outputdir results tests                         # API only
robot -V config/test.py --include uiANDnegative --outputdir results tests               # UI negative tests
robot -V config/test.py --include known-bug --outputdir results tests                   # reproduce all known bugs
robot -V config/dev.py --include id:UI-CHK-002 --outputdir results tests                 # one test by its ID
```

### In parallel with Pabot

```bash
pabot --processes 4 --artifacts png --artifactsinsubfolders \
      -V config/test.py --skiponfailure known-bug --outputdir results tests
```

`--artifacts png --artifactsinsubfolders` copies the failure screenshots from every worker into `results/`, so the merged `log.html` shows them.

### In Docker

```bash
docker build -t ecommerce-test-automation-robot .

# Smoke suite (default command)
docker run --rm -v "$PWD/results:/tests/results" ecommerce-test-automation-robot

# Any robot arguments, e.g. only the API tests
docker run --rm -v "$PWD/results:/tests/results" ecommerce-test-automation-robot --include api tests

# Full suite in parallel
docker run --rm -v "$PWD/results:/tests/results" --entrypoint pabot ecommerce-test-automation-robot \
       --processes 4 -V config/test.py --skiponfailure known-bug --outputdir results tests
```

On Windows PowerShell use `-v "${PWD}/results:/tests/results"`.

Results are written to `results/`: open `report.html` for the summary and `log.html` for step-by-step details and screenshots.

---

## Bugs found

The suite detects **20 defects**. The UI defects are deliberately planted in SauceDemo's `problem_user`, `error_user` and `visual_user` accounts. The API defects are real gaps in restful-booker's input validation. Each one is covered by a test tagged `known-bug`.

Severity and priority definitions are in [TEST_PLAN §10](docs/TEST_PLAN.md#10-defect-management).

### BUG-001 — Every product shows the same image (problem_user)

**Issue:** [#1](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/1)

| Severity / Priority | Detected by | Environment |
|---|---|---|
| Trivial / P3 | UI-INV-901 `Problem User Sees The Correct Product Images` | saucedemo.com, Chromium, desktop |

**Steps:**
1. Open https://www.saucedemo.com.
2. Log in as `problem_user` / `secret_sauce`.
3. Look at the product images on the Products page.

**Expected:** each of the 6 products shows its own photo.
**Actual:** all 6 products show the same placeholder image (`/assets/sl-404-*.jpg`).

### BUG-002 — Sorting has no effect (problem_user)

**Issue:** [#2](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/2)

| Severity / Priority | Detected by |
|---|---|
| Minor / P3 | UI-INV-902, UI-INV-903 |

**Steps:**
1. Log in as `problem_user`.
2. Choose **Name (Z to A)** in the sort dropdown, then **Price (low to high)**.

**Expected:** products are re-ordered by name (descending), then by price (ascending).
**Actual:** the list stays in its default A→Z order for every sort option.

### BUG-003 — "Add to cart" does nothing for half the products (problem_user)

**Issue:** [#3](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/3)

| Severity / Priority | Detected by |
|---|---|
| Major / P2 | UI-CART-901 `Problem User Can Add Every Product To The Cart` |

**Steps:**
1. Log in as `problem_user`.
2. Click **Add to cart** on each of the 6 products.

**Expected:** the cart badge shows 6.
**Actual:** the badge shows **3**. Clicking **Add to cart** has no effect for *Sauce Labs Bolt T-Shirt*, *Sauce Labs Fleece Jacket* and *Test.allTheThings() T-Shirt (Red)*.

### BUG-004 — Typing a last name overwrites the first name at checkout (problem_user)

**Issue:** [#4](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/4)

| Severity / Priority | Detected by |
|---|---|
| Critical / P1 (blocks the purchase) | UI-CHK-901 `Problem User Can Enter Their Last Name At Checkout` |

**Steps:**
1. Log in as `problem_user` and add any product to the cart.
2. Open the cart and click **Checkout**.
3. Type `Jane` in **First Name**, then `Smith` in **Last Name**.

**Expected:** First Name = `Jane`, Last Name = `Smith`.
**Actual:** First Name = `Smith`, Last Name is **empty**. **Continue** then fails with "Error: Last Name is required", so the customer cannot complete the order.

### BUG-005 — Missing required booking fields cause a 500 server error (restful-booker)

**Issue:** [#5](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/5)

| Severity / Priority | Detected by |
|---|---|
| Minor / P3 | API-VAL-001 … 007 |

**Steps:** `POST /booking` with a valid body from which one required field is removed (`firstname`, `lastname`, `totalprice`, `depositpaid`, `bookingdates`, `bookingdates.checkin` or `bookingdates.checkout`).
**Expected:** `400 Bad Request` naming the missing field.
**Actual:** `500 Internal Server Error` for all seven fields. Client errors are reported as server failures.

### BUG-006 — Invalid field types and formats are accepted and stored (restful-booker)

**Issue:** [#6](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/6)

| Severity / Priority | Detected by |
|---|---|
| Major / P2 (data corruption) | API-VAL-008 … 010 |

**Steps:** `POST /booking` with a valid body except for one field:

| Sent | Stored as |
|---|---|
| `"totalprice": "abc"` | `null` |
| `"depositpaid": "yes"` | `true` |
| `"checkin": "31/12/2027"` | `"0NaN-aN-aN"` |

**Expected:** `400 Bad Request`; nothing stored.
**Actual:** `200 OK`; the booking is created with the corrupted values shown above.

### BUG-007 — Business rules for price and dates are not enforced (restful-booker)

**Issue:** [#7](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/7)

| Severity / Priority | Detected by |
|---|---|
| Major / P2 | API-VAL-011, API-VAL-014 |

**Steps:**
1. `POST /booking` with `"totalprice": -1`.
2. `POST /booking` with a check-out date one day **before** the check-in date.

**Expected:** `400 Bad Request` for both.
**Actual:** `200 OK`; both bookings are created. Boundary values 0 and 1 are correctly accepted (API-VAL-012, 013).

### BUG-008 — Updating a non-existent booking returns 405 instead of 404 (restful-booker)

**Issue:** [#8](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/8)

| Severity / Priority | Detected by |
|---|---|
| Minor / P4 | API-BOOK-015 `Updating A Non-Existent Booking Is Not Found` |

**Steps:** `PUT /booking/999999999` with a valid token and a valid body.
**Expected:** `404 Not Found`.
**Actual:** `405 Method Not Allowed`. `DELETE` on the same id also returns 405.

### BUG-009 — Clicking a product opens a different product (problem_user)

**Issue:** [#9](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/9)

| Severity / Priority | Detected by |
|---|---|
| Major / P2 | UI-PROD-901 `Problem User Opens The Product That Was Clicked` |

**Steps:**
1. Log in as `problem_user`.
2. Click the name of each product on the Products page, then **Back to products**.

**Expected:** each click opens the detail page of the product that was clicked.
**Actual:** every click opens the product with the next ID instead: *Sauce Labs Backpack* opens *Sauce Labs Fleece Jacket*, *Sauce Labs Bike Light* opens *Sauce Labs Bolt T-Shirt*, and so on. *Sauce Labs Fleece Jacket* opens `inventory-item.html?id=6`, which shows **ITEM NOT FOUND**.

### BUG-010 — Sorting shows an error and has no effect (error_user)

**Issue:** [#10](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/10)

| Severity / Priority | Detected by |
|---|---|
| Minor / P3 | UI-INV-904 `Error User Can Sort Products By Name From Z To A` |

**Steps:**
1. Log in as `error_user`.
2. Choose **Name (Z to A)** in the sort dropdown.

**Expected:** products are re-ordered by name, descending.
**Actual:** an alert says "Sorting is broken! This error has been reported to Backtrace." and the list stays in A→Z order.

### BUG-011 — "Add to cart" does nothing for half the products (error_user)

**Issue:** [#11](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/11)

| Severity / Priority | Detected by |
|---|---|
| Major / P2 | UI-CART-902 `Error User Can Add Every Product To The Cart` |

**Steps:**
1. Log in as `error_user`.
2. Click **Add to cart** on each of the 6 products.

**Expected:** the cart badge shows 6.
**Actual:** the badge shows **3**. The button has no effect for *Sauce Labs Bolt T-Shirt*, *Sauce Labs Fleece Jacket* and *Test.allTheThings() T-Shirt (Red)*.

### BUG-012 — "Remove" on the catalogue page does nothing (error_user)

**Issue:** [#12](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/12)

| Severity / Priority | Detected by |
|---|---|
| Minor / P3 | UI-CART-903 `Error User Can Remove A Product On The Catalogue Page` |

**Steps:**
1. Log in as `error_user` and click **Add to cart** on *Sauce Labs Backpack*.
2. Click **Remove** on the same product.

**Expected:** the product leaves the cart and the badge disappears.
**Actual:** the badge still shows 1. Removing the product on the cart page works.

### BUG-013 — Typing a last name has no effect at checkout (error_user)

**Issue:** [#13](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/13)

| Severity / Priority | Detected by |
|---|---|
| Major / P2 | UI-CHK-902 `Error User Can Enter Their Last Name At Checkout` |

**Steps:**
1. Log in as `error_user`, add any product and open the cart.
2. Click **Checkout** and type `Smith` in **Last Name**.

**Expected:** Last Name = `Smith`.
**Actual:** Last Name stays **empty**.

### BUG-014 — Checkout continues without a last name (error_user)

**Issue:** [#14](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/14)

| Severity / Priority | Detected by |
|---|---|
| Major / P2 | UI-CHK-903 `Error User Cannot Continue Without A Last Name` |

**Steps:**
1. Log in as `error_user`, add any product, open the cart and click **Checkout**.
2. Fill in First Name and Postal Code, leave Last Name empty and click **Continue**.

**Expected:** "Error: Last Name is required"; the customer stays on the form.
**Actual:** the order overview opens. Combined with BUG-013, every order from this account has no last name.

### BUG-015 — "Finish" does nothing, so no order can be placed (error_user)

**Issue:** [#15](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/15)

| Severity / Priority | Detected by |
|---|---|
| Critical / P1 (blocks the purchase) | UI-CHK-904 `Error User Can Finish An Order` |

**Steps:**
1. Log in as `error_user`, add any product and go through checkout to the order overview.
2. Click **Finish**.

**Expected:** the confirmation page "Thank you for your order!" opens.
**Actual:** nothing happens; the overview stays open.

### BUG-016 — Catalogue shows wrong prices that change on every login (visual_user)

**Issue:** [#16](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/16)

| Severity / Priority | Detected by |
|---|---|
| Critical / P1 (wrong price shown to the customer) | UI-PROD-902 `Visual User Sees The Real Prices In The Catalogue` |

**Steps:**
1. Log in as `visual_user` and note the prices on the Products page.
2. Open any product, or add it to the cart and open the cart.

**Expected:** the catalogue shows the same price as the product page and the cart (e.g. $29.99 for *Sauce Labs Backpack*).
**Actual:** every catalogue price is different (one run showed `$23.4` for the Backpack), and the prices change on each login. The product page and the cart show the real price.

### BUG-017 — Backpack shows the placeholder image in the catalogue (visual_user)

**Issue:** [#17](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/17)

| Severity / Priority | Detected by |
|---|---|
| Trivial / P3 | UI-PROD-903 `Visual User Sees The Real Product Images In The Catalogue` |

**Steps:**
1. Log in as `visual_user`.
2. Look at *Sauce Labs Backpack* on the Products page, then open it.

**Expected:** the catalogue shows the same backpack photo as the product page.
**Actual:** the catalogue shows the placeholder image (`/assets/sl-404-*.jpg`); the product page shows the real photo.

### BUG-018 — The check-in filter leaves out bookings starting on that date (restful-booker)

**Issue:** [#18](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/18)

| Severity / Priority | Detected by |
|---|---|
| Minor / P3 | API-FLT-002 `Check-In Filter Includes Bookings Starting On The Date` |

**Steps:** create a booking with check-in `2031-03-10`, then call `GET /booking?checkin=2031-03-10`.
**Expected:** the booking is returned. The API documentation says the filter returns bookings with a check-in date "greater than or equal to" the given date.
**Actual:** it is not returned. Only bookings checking in strictly *after* the date are returned (`checkin=2031-03-09` does return it).

### BUG-019 — The check-out filter works the wrong way round (restful-booker)

**Issue:** [#19](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/19)

| Severity / Priority | Detected by |
|---|---|
| Major / P2 | API-FLT-004, API-FLT-006 |

**Steps:** create a booking with check-out `2031-03-14`, then call `GET /booking?checkout=` with `2031-03-13`, `2031-03-14` and `2031-03-15`.
**Expected:** returned for `2031-03-13` and `2031-03-14`, not for `2031-03-15` (documented as "greater than or equal to").
**Actual:** not returned for `2031-03-13`, returned for `2031-03-14` and `2031-03-15`. The filter returns bookings that check out on or **before** the date, so a client searching for bookings still running after a date gets the opposite set.

### BUG-020 — An unreadable filter date causes a 500 server error (restful-booker)

**Issue:** [#20](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/20)

| Severity / Priority | Detected by |
|---|---|
| Minor / P3 | API-FLT-007 `Badly Formatted Filter Date Is Rejected` |

**Steps:** call `GET /booking?checkin=31/12/2027` (also `2027-13-01` or `abc`, and the same for `checkout`).
**Expected:** `400 Bad Request`; the documentation says the format must be CCYY-MM-DD.
**Actual:** `500 Internal Server Error`. Dates in another format that can still be parsed, such as `10/03/2031` or `2027-1-5`, are accepted silently and interpreted, so a client gets no warning that its format is wrong.

Also seen for `visual_user`, but not tested functionally: the cart icon and the **Checkout** button are drawn in the wrong place. The screenshot checks planned in backlog item B-16 are meant to catch these.

### Documented API quirks (asserted as-is, not bugs)

| Behaviour | Test |
|---|---|
| `POST /auth` with bad credentials returns **200** with `{"reason": "Bad credentials"}` instead of 401 | API-AUTH-002…004 |
| `DELETE /booking/{id}` returns **201 Created** on success | API-BOOK-006 |
| `GET /ping` health check returns **201 Created** | API-HEALTH-001 |

---

## Execution time: sequential vs parallel

Measured on 2026-12-30: full suite of 87 tests, headless Chromium, `-V config/test.py --skiponfailure known-bug`, on an AMD Ryzen 5 4600H (6 cores / 12 threads) with Windows 11. Every run ended with 56 passed, 0 failed and 31 skipped (known bugs).

| Run | Command | Wall-clock time | Speed-up |
|---|---|---|---|
| Sequential | `pabot --processes 1 …` | 119.2 s | 1.00× |
| Parallel, 2 processes | `pabot --processes 2 …` | 65.6 s | 1.82× |
| **Parallel, 4 processes** | `pabot --processes 4 …` | **42.8 s** | **2.79×** |
| Parallel, 4 processes, split by test | `pabot --processes 4 --testlevelsplit …` | 112.1 s | 1.06× |

The 4-process time is the median of 3 runs (41.2 to 43.3 s); the others are one run each. CI has not been measured again since the suite grew: with the earlier 65 tests, 4 processes took 18.6 s there against 31.8 s sequentially (1.71×).

**What limits the speed-up:**
- Pabot splits by **suite**, so a run can't finish before its longest suite, `checkout.robot` (about 34 s).
- Known-bug tests where the shop never responds used to wait for the full 20 s timeout. Three of them made up a large part of the two longest suites. They now wait 5 s (`NO_RESPONSE_TIMEOUT`), which cut the 4-process run from 77 s (one run) to 43 s.
- The tests run against public third-party sites, so network latency doesn't shrink with more processes.

**Why not split by test?** `--testlevelsplit` gives the same results, DataDriver suites included, but almost no speed-up: it starts 74 processes instead of 10, and each one starts Python and a browser and repeats the suite setup. It also sends more health checks and logins to the public API. Don't add `--chunk`: with Pabot 5.3.0 and the DataDriver suites it ran only 55 of the 87 tests and still reported success.

---

## CI/CD

| Workflow | Trigger | What it does |
|---|---|---|
| [`smoke.yml`](.github/workflows/smoke.yml) | Every push and pull request, manual | 1. **Lint job:** `robocop check`, `robocop format --check`, the test-ID check, and a check that test files contain no locators or HTTP calls. 2. **Smoke job:** headless Chromium, `--include smoke --exclude known-bug`, results uploaded as an artifact (14 days), job summary with any failed tests and a link to the results |
| [`docker.yml`](.github/workflows/docker.yml) | Changes to `Dockerfile`, `.dockerignore`, `requirements.txt` or the workflow itself; manual | Builds the image and runs the smoke suite inside the container, so the Docker instructions below stay true |
| [`regression.yml`](.github/workflows/regression.yml) | Nightly at 02:00 UTC, manual (choose environment, browser and number of processes) | Full suite with Pabot, `--skiponfailure known-bug`, results artifact (30 days), report published to **GitHub Pages**, job summary with any failed tests, links to the results and the report, and the flaky tests found by comparing with the previous nightly run |

[Dependabot](.github/dependabot.yml) opens weekly update pull requests for the Python packages and GitHub Actions. Minor and patch updates are grouped; each major update gets its own pull request. The smoke workflow runs on each one.

**One-time setup after pushing:**
1. *Settings → Pages → Source: GitHub Actions* (required for the report site).
2. Optional: *Settings → Secrets and variables → Actions* → add `SAUCE_PASSWORD`, `BOOKER_USERNAME`, `BOOKER_PASSWORD`. Without them the public demo defaults are used.

---

## Code quality

```bash
robocop check                    # lint (zero issues on main)
robocop format --check --diff    # formatting check, as in CI
robocop format                   # apply formatting
```

**Pre-commit hook** (optional): runs `robocop format` and `robocop check` on the staged `.robot` and `.resource` files, and the test-ID check, before each commit, so lint problems are caught before CI sees them.

```bash
pip install -r requirements-dev.txt
pre-commit install               # once per clone
pre-commit run --all-files       # check everything by hand
```

If the format hook changes a file, the commit stops: review the change, `git add` it and commit again. The hooks use the Robocop from your virtual environment, so keep it activated when you commit.

Rules are in `pyproject.toml`:
- 120-character lines.
- Documentation is **mandatory** (error level) for every suite, test, keyword and resource.
- `Sleep` is forbidden.
- At most 10 keyword calls per test.

Every test's documentation starts with its ID from the [test case inventory](docs/TEST_PLAN.md#7-test-case-inventory), e.g. `UI-CHK-002.`, and the test carries the same ID as a tag, `id:UI-CHK-002`, so results trace back to the test plan. `python tools/check_test_ids.py` (run in CI and by the pre-commit hook) fails if a tag and its documentation disagree, if an ID is used twice, or if the IDs differ from the test plan inventory.
