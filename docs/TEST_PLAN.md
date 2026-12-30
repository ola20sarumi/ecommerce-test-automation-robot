# Test Plan — ecommerce-test-automation-robot

Structured according to ISO/IEC/IEEE 29119-3 (Test Plan). Companion document: [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md).

> **Assumptions are marked like this** throughout and collected in [section 15](#15-assumptions-and-open-decisions).

---

## 1. Document control

| Field | Value |
|---|---|
| Document ID | TP-ECOM-001 |
| Version | 1.0 |
| Status | Approved; implemented |
| Author | Project owner (test automation engineer) |
| Reviewer / approver | Project owner |
| Date | 2026-12-09 |

**Change history**

| Version | Date | Author | Change |
|---|---|---|---|
| 0.1 | 2026-12-09 | Project owner | First draft for review. Test inventory includes results of an exploratory automated spike run on 2026-12-09 |
| 1.0 | 2026-12-09 | Project owner | Plan approved. All 65 test cases implemented; API-VAL expected results confirmed against the live API; BUG-005…008 added; BUG-004 re-rated Critical/P1 (it blocks the purchase) |

---

## 2. Introduction and purpose

This plan defines the testing of two public demo systems. Together they stand in for a typical e-commerce product: a customer-facing web shop and a back-end REST service.

| System | Role in this project |
|---|---|
| **SauceDemo** (`https://www.saucedemo.com`) | Web shop UI: login, product catalogue, cart, checkout |
| **restful-booker** (`https://restful-booker.herokuapp.com`) | REST API: authentication and booking CRUD |

The plan has two purposes:

1. **Testing purpose.** Verify the critical customer journeys and API contracts, and detect and document defects. That includes the intentional defects exposed through the `problem_user` account.
2. **Portfolio purpose.** Show a maintainable, reviewable automation approach (risk-based selection, layered framework, CI/CD, parallel execution) at the level expected of a test automation engineer with about three years of experience.

---

## 3. Scope

### 3.1 In scope

| Area | Reason |
|---|---|
| SauceDemo login: valid, locked-out, invalid credential classes, slow login, logout | Entry point to every journey; security relevance |
| Product catalogue: listing, all four sort orders, product images | Main discovery path; sorting has a clear, checkable oracle |
| Product detail page: details match the catalogue, add to cart, back to products | The page a customer checks before buying; must show the product that was chosen |
| Cart: add, remove, badge count, contents | Direct revenue impact; state that must stay consistent across pages |
| Checkout: customer form validation, order overview, price/tax/total, order confirmation | Highest business risk (money); clear arithmetic oracle |
| problem_user, error_user and visual_user defects | The system ships deliberate bugs; detecting them shows how well the suite finds defects |
| restful-booker `POST /auth` | Gate for all write operations |
| restful-booker `GET/POST/PUT/PATCH/DELETE /booking` | Core data contract; status codes, body fields and types |
| restful-booker input validation and boundaries | Cheapest layer for negative and boundary coverage |
| restful-booker `GET /ping` | Health check used as a precondition for API runs |

### 3.2 Out of scope

| Area | Reason |
|---|---|
| Performance / load testing | Public shared demo services; load would be abusive and the results meaningless. The single slow-login check is a functional timeout, not a performance test |
| Security / penetration testing | Not authorised against third-party systems. One SQL-injection *input-class* check is kept as a negative functional test only |
| Visual regression (pixel comparison) | Needs a baseline-management tool; low return for a demo site. Image *correctness* is covered functionally (unique image per product) |
| Accessibility (WCAG) audit | Valuable but a separate skill set and toolchain (e.g. axe). Candidate for a later phase |
| Cross-browser on every push | Cost and time. Firefox and WebKit run only on manual dispatch (see §9) |
| Mobile / responsive layouts | Desktop viewport only (1366×768) |
| Burger-menu "About" / "Reset App State" | Low business risk for this exercise. Reset is replaced by a fresh browser context per test |
| restful-booker XML / URL-encoded content types | JSON only; other types add no extra coverage of the logic under test |
| Data persistence beyond a single test | restful-booker resets its data periodically; tests own their data (see §9.3) |

---

## 4. Test items and features to be tested

### 4.1 UI test items (SauceDemo)

| Feature ID | Feature | Pages involved | Test accounts |
|---|---|---|---|
| F-UI-01 | Authentication | Login | standard_user, locked_out_user, performance_glitch_user, invalid combinations |
| F-UI-02 | Product listing and sorting | Inventory | standard_user, problem_user, error_user |
| F-UI-03 | Cart management | Inventory, Cart | standard_user, problem_user, error_user |
| F-UI-04 | Checkout and pricing | Cart, Checkout: Your Information, Checkout: Overview, Checkout: Complete | standard_user, problem_user, error_user |
| F-UI-05 | Session end (logout) | Inventory, Login | standard_user |
| F-UI-06 | Product details | Inventory, Product detail | standard_user, problem_user, visual_user |

### 4.2 API test items (restful-booker)

| Feature ID | Endpoint | Method | Auth required |
|---|---|---|---|
| F-API-01 | `/auth` | POST | — |
| F-API-02 | `/ping` | GET | No |
| F-API-03 | `/booking` | GET (list, filters) | No |
| F-API-04 | `/booking` | POST | No |
| F-API-05 | `/booking/{id}` | GET | No |
| F-API-06 | `/booking/{id}` | PUT | Yes (cookie `token`) |
| F-API-07 | `/booking/{id}` | PATCH | Yes |
| F-API-08 | `/booking/{id}` | DELETE | Yes |

---

## 5. Test approach and strategy

### 5.1 Test levels and types

| Level / type | Where applied | Example |
|---|---|---|
| **System test (UI, end-to-end)** | SauceDemo journeys through the browser | UI-CHK-001 complete purchase |
| **System test (API / contract)** | restful-booker endpoints | API-BOOK-001 create booking |
| **Functional – positive** | Every feature | Sort by price low→high |
| **Functional – negative** | Login, checkout form, API auth and validation | Locked-out user, PUT without token |
| **Data-driven** | Invalid logins (CSV), invalid booking payloads (CSV) | UI-LOGIN-101…107, API-VAL-001…014 |
| **Smoke** | ~15% of tests (13 of 87), one per critical path | Tag `smoke`; runs on every push in < 3 min |
| **Regression** | All tests | Tag `regression`; nightly |
| **Known-defect detection** | problem_user checks, API validation gaps | Tag `known-bug`; reported as SKIP (see §5.4) |

### 5.2 Test pyramid reasoning

| | UI (SauceDemo) | API (restful-booker) |
|---|---|---|
| Planned test cases | 46 | 41 |
| Measured average time per test (spike run) | **≈ 1.6 s** | **≈ 0.5 s** |
| Typical flakiness sources | Rendering, timing, selectors | Network only |
| Failure localisation | A page, often several layers deep | One endpoint and one field |

**Why the API layer carries the combinatorial and negative tests:**

1. **Cost per check.** A UI test is about 3× slower to run than an API test (spike measurement) and much more expensive to maintain, because locators change.
2. **Stability.** API tests have one source of flakiness, the network. UI tests add rendering and timing.
3. **Diagnosis.** An API failure points at one endpoint and one field.
4. **Combinatorial coverage belongs low in the pyramid.** Input classes and boundaries for bookings (14 rows) are run through the API, not through a form.

**Important nuance:** the two layers test *different* systems. SauceDemo exposes no public API, so its business rules (sorting, cart and tax) can only be checked through the UI. The pyramid is therefore applied in two ways:

- **(a)** UI tests are limited to journeys and rules that a user can see, with one test per rule and no combinatorial UI tests except the login CSV.
- **(b)** All combinatorial and negative coverage of the service is pushed to the API layer.

> `booking_validation.robot` (API-VAL-*) was added to the original brief so the API layer outnumbers the UI layer (approved 2026-12-09). Backlog items B-06 to B-08 then added checkout-transition, product-detail and defect-detection tests for error_user and visual_user, so the UI layer now has 46 tests; B-09 added the date-filter tests, bringing the API layer to 41. Each new UI test covers one user-visible rule (14 of the 46 detect planted defects); no input combinations were added at UI level, so the reasoning above still holds.

### 5.3 Risk-based prioritisation

Likelihood and impact are scored 1 (low) to 3 (high). **Risk score = L × I.** Priority: 7–9 = P1, 4–6 = P2, 1–3 = P3.

| Risk ID | Feature / risk | Likelihood | Impact | Score | Priority | Driven tests (automated in this order) |
|---|---|:-:|:-:|:-:|:-:|---|
| R-01 | Checkout charges a wrong total (item total, tax, total) | 2 | 3 | 6 | **P1**¹ | UI-CHK-002 |
| R-02 | Customer cannot complete a purchase | 2 | 3 | 6 | **P1**¹ | UI-CHK-001 |
| R-03 | Valid customer cannot log in | 2 | 3 | 6 | **P1**¹ | UI-LOGIN-001 |
| R-04 | Unauthorised client can change or delete bookings | 2 | 3 | 6 | **P1**¹ | API-BOOK-007…009, 013, 014 |
| R-05 | Booking data lost or corrupted on create/update | 2 | 3 | 6 | **P1**¹ | API-BOOK-001…006 |
| R-06 | Cart contents or badge out of sync with user actions | 3 | 2 | 6 | P2 | UI-CART-* |
| R-07 | Locked or invalid accounts gain access | 1 | 3 | 3 | P2² | UI-LOGIN-002, 101…107, API-AUTH-002…004 |
| R-08 | Sorting shows the wrong order | 3 | 1 | 3 | P2² | UI-INV-002…005 |
| R-09 | API accepts invalid or out-of-range data | 3 | 2 | 6 | P2 | API-VAL-* |
| R-10 | Wrong product images shown | 2 | 1 | 2 | P3 | UI-INV-006 |
| R-11 | Slow login causes a timeout for real users | 2 | 1 | 2 | P3 | UI-LOGIN-003 |
| R-12 | Defective build (problem_user, error_user, visual_user) reaches customers | 3 | 2 | 6 | P2 | All `known-bug` tests |
| R-13 | Product detail page shows a different product from the one chosen | 2 | 2 | 4 | P3 | UI-PROD-001…003 |

¹ Raised to P1 despite score 6 because the impact is financial, security-related or blocks all revenue (impact = 3 overrides).
² Raised from P3 to P2: security relevance (R-07); very high likelihood on a known-defective account (R-08).

**How priority drives automation:** P1 tests are implemented first (roadmap phases 1–3), are all tagged `smoke`, and block a merge when they fail. P2 tests run nightly. P3 tests run nightly and may be deferred if time is short.

### 5.4 Tagging strategy

| Tag | Meaning | Used by |
|---|---|---|
| `smoke` | Critical-path P1 checks, < 3 min in total | `smoke.yml` on every push/PR: `--include smoke --exclude known-bug` |
| `regression` | Every test that belongs to the full suite (that is, every test) | `regression.yml` nightly |
| `ui` / `api` | Layer; exactly one per test | Running one layer: `--include api` |
| `negative` | Invalid input or unauthorised action | Reporting the share of negative coverage |
| `known-bug` | Asserts the **correct** behaviour of a known, documented defect | Regression: `--skiponfailure known-bug` (shows SKIP + reason). Smoke: excluded |
| `id:<test ID>` | The test's ID from §7, e.g. `id:UI-CHK-002`; exactly one per test, checked against the documentation and §7 by `tools/check_test_ids.py` | Running one test: `--include id:UI-CHK-002`; per-ID results in the report's tag statistics |
| `issue-<n>` | GitHub issue tracking the defect; every `known-bug` test has one | Regression: `--tagstatlink` links it from the report |
| Feature tags: `login`, `inventory`, `product`, `cart`, `checkout`, `auth`, `booking`, `filter`, `validation` | Functional area | Running one area during development |

**Rules:**

1. Every test has exactly one layer tag and at least `regression`.
2. A failure may only be tagged `known-bug` once a defect report exists (§10).
3. When a `known-bug` test passes, the defect is re-tested and the tag is removed.

---

## 6. Test design techniques

| Technique | Applied to | Concrete example |
|---|---|---|
| **Equivalence partitioning** | Login credentials | Partitions: valid user + valid password · valid user + wrong password · unknown user · empty username · empty password · both empty · wrong case · injection string. One test per partition (UI-LOGIN-001, 101–107) |
| **Equivalence partitioning** | Booking payload | Valid complete · each required field missing (7 classes) · wrong type for number/boolean · invalid date format (API-VAL-001…010) |
| **Boundary value analysis** | Booking `totalprice` | −1 (below the lower bound), 0 (on the bound), 1 (just above). API-VAL-011…013 |
| **Boundary value analysis** | Booking dates | checkout one day *before* checkin (invalid) vs checkout one day *after* (valid). API-VAL-014 vs API-BOOK-001 |
| **Boundary value analysis** | Date filters on `GET /booking` | Filter on the day before, the same day and the day after a booking's own check-in / check-out date; the documented rule is "greater than or equal to". API-FLT-001…006 |
| **Boundary value analysis** | Cart badge | 0 items (badge hidden) → 1 item (badge "1") → back to 0 (hidden). UI-CART-001, UI-CART-004 |
| **State transition testing** | Checkout flow | See diagram below |
| **Decision table** | Write authorisation | Token {valid, invalid, missing} × operation {PUT, PATCH, DELETE}: only "valid" may succeed |
| **Test oracle: computed expected results** | Sorting, pricing | The expected order is a sorted copy of the displayed list. The expected item total is the sum of the catalogue prices; tax = item total × 8%, rounded half-up to the cent; total = item total + tax |
| **Error guessing** | Problem accounts | Unique images, typing into each field and reading it back, adding all products |

### 6.1 State transition model — checkout

```mermaid
stateDiagram-v2
    [*] --> LoggedOut
    LoggedOut --> Catalogue: valid login
    LoggedOut --> LoggedOut: invalid / locked login (error shown)
    Catalogue --> Catalogue: add / remove product (badge 0..n)
    Catalogue --> Cart: open cart
    Catalogue --> Details: open product
    Details --> Details: add to cart (badge +1)
    Details --> Catalogue: back to products
    Cart --> Catalogue: continue shopping
    Cart --> Cart: remove product
    Cart --> Information: checkout
    Information --> Information: continue with missing field (error)
    Information --> Cart: cancel
    Information --> Overview: continue with all fields
    Overview --> Catalogue: cancel
    Overview --> Complete: finish
    Complete --> Catalogue: back home (cart empty)
    Catalogue --> LoggedOut: logout
```

| Transition covered | Test |
|---|---|
| LoggedOut → Catalogue | UI-LOGIN-001 |
| LoggedOut → LoggedOut (error) | UI-LOGIN-002, 101–107 |
| Catalogue → Catalogue (add/remove) | UI-CART-001…004 |
| Cart → Cart (remove) | UI-CART-006 |
| Information → Information (error) | UI-CHK-003 |
| Information → Overview → Complete | UI-CHK-001 |
| Information → Cart (cancel) | UI-CHK-004 |
| Overview → Catalogue (cancel) | UI-CHK-005 |
| Complete → Catalogue (back home, cart empty) | UI-CHK-006 |
| Catalogue → Details → Catalogue (open product, add to cart, back) | UI-PROD-001…003 |
| Catalogue → LoggedOut | UI-LOGIN-004 |

---

## 7. Test case inventory

**Status key:** ✅ implemented and passing · 🐞 implemented, fails because of a known defect (tagged `known-bug`, reported as SKIP).
**Priority:** P1/P2/P3 from §5.3.

### 7.1 UI — Login (`login.robot`, `invalid_login.robot`)

| ID | Title | Pri | Tags | Type | Preconditions | Expected result | Status |
|---|---|:-:|---|---|---|---|:-:|
| UI-LOGIN-001 | Standard user can log in | P1 | ui, login, smoke, regression | Positive | Login page open, fresh context | Products page shown | ✅ |
| UI-LOGIN-002 | Locked-out user is refused access | P2 | ui, login, smoke, regression, negative | Negative | Login page open | Error "Sorry, this user has been locked out."; stays on login | ✅ |
| UI-LOGIN-003 | Performance-glitch user logs in within the acceptable time | P3 | ui, login, regression | Positive / timing | Login page open | Products page shown within `SLOW_LOGIN_LIMIT` (15 s local, 20 s CI); measured 5.5 s | ✅ |
| UI-LOGIN-004 | Logged-in user can log out | P2 | ui, login, regression | Positive | Logged in | Login page shown | ✅ |
| UI-LOGIN-101 | Empty username is rejected | P2 | ui, login, regression, negative | Data-driven | Login page open | "Username is required" | ✅ |
| UI-LOGIN-102 | Empty password is rejected | P2 | ″ | Data-driven | ″ | "Password is required" | ✅ |
| UI-LOGIN-103 | Empty credentials are rejected | P2 | ″ | Data-driven | ″ | "Username is required" | ✅ |
| UI-LOGIN-104 | Wrong password is rejected | P2 | ″ | Data-driven | ″ | "Username and password do not match…" | ✅ |
| UI-LOGIN-105 | Unknown user is rejected | P2 | ″ | Data-driven | ″ | "Username and password do not match…" | ✅ |
| UI-LOGIN-106 | Username is case sensitive | P2 | ″ | Data-driven | ″ | "Username and password do not match…" | ✅ |
| UI-LOGIN-107 | SQL-injection string is rejected | P2 | ″ | Data-driven | ″ | "Username and password do not match…" | ✅ |

*Implementation note:* DataDriver only finds a template keyword defined in the suite file itself, so `invalid_login.robot` wraps the page-object keyword.

### 7.2 UI — Inventory (`inventory.robot`)

| ID | Title | Pri | Tags | Type | Preconditions | Expected result | Status |
|---|---|:-:|---|---|---|---|:-:|
| UI-INV-001 | Catalogue lists all products | P2 | ui, inventory, smoke, regression | Positive | Logged in as standard_user | 6 products shown | ✅ |
| UI-INV-002 | Sort by name A→Z | P2 | ui, inventory, regression | Positive | ″ (sorted Z→A first, so the change is observable) | Names in ascending order | ✅ |
| UI-INV-003 | Sort by name Z→A | P2 | ui, inventory, smoke, regression | Positive | ″ | Names in descending order | ✅ |
| UI-INV-004 | Sort by price low→high | P2 | ui, inventory, regression | Positive | ″ | Prices ascending | ✅ |
| UI-INV-005 | Sort by price high→low | P2 | ui, inventory, regression | Positive | ″ | Prices descending | ✅ |
| UI-INV-006 | Every product shows its own image | P3 | ui, inventory, regression | Positive | ″ | 6 distinct image sources | ✅ |
| UI-INV-901 | Problem user sees the correct product images | P3 | ui, inventory, regression, known-bug | Defect detection | Logged in as problem_user | 6 distinct images | 🐞 BUG-001 |
| UI-INV-902 | Problem user can sort by name Z→A | P2 | ui, inventory, regression, known-bug | Defect detection | ″ | Names descending | 🐞 BUG-002 |
| UI-INV-903 | Problem user can sort by price low→high | P2 | ui, inventory, regression, known-bug | Defect detection | ″ | Prices ascending | 🐞 BUG-002 |
| UI-INV-904 | Error user can sort by name Z→A | P2 | ui, inventory, regression, known-bug | Defect detection | Logged in as error_user | Names descending, no error alert | 🐞 BUG-010 |

### 7.3 UI — Cart (`cart.robot`)

| ID | Title | Pri | Tags | Type | Preconditions | Expected result | Status |
|---|---|:-:|---|---|---|---|:-:|
| UI-CART-001 | Adding a product shows it on the cart badge | P2 | ui, cart, smoke, regression | Positive / BVA 0→1 | Logged in, empty cart | Badge hidden before, "1" after | ✅ |
| UI-CART-002 | Cart badge counts every added product | P2 | ui, cart, regression | Positive | ″ | Badge "3" after adding 3 | ✅ |
| UI-CART-003 | Removing a product lowers the badge | P2 | ui, cart, regression | Positive | ″ | Badge "1" after 2 added, 1 removed | ✅ |
| UI-CART-004 | Removing the last product hides the badge | P2 | ui, cart, regression | BVA 1→0 | ″ | Badge not present | ✅ |
| UI-CART-005 | Cart lists exactly the added products | P1 | ui, cart, smoke, regression | Positive | ″ | Cart holds those 2 products and no others | ✅ |
| UI-CART-006 | Product can be removed on the cart page | P2 | ui, cart, regression | State transition | 2 products in cart | 1 product remains; badge "1" | ✅ |
| UI-CART-901 | Problem user can add every product | P2 | ui, cart, regression, known-bug | Defect detection | Logged in as problem_user | Badge "6" | 🐞 BUG-003 |
| UI-CART-902 | Error user can add every product | P2 | ui, cart, regression, known-bug | Defect detection | Logged in as error_user | Badge "6" | 🐞 BUG-011 |
| UI-CART-903 | Error user can remove a product on the catalogue page | P2 | ui, cart, regression, known-bug | Defect detection | error_user with 1 product in the cart | Badge hidden after "Remove" | 🐞 BUG-012 |

### 7.4 UI — Checkout (`checkout.robot`)

| ID | Title | Pri | Tags | Type | Preconditions | Expected result | Status |
|---|---|:-:|---|---|---|---|:-:|
| UI-CHK-001 | Customer can complete a purchase | P1 | ui, checkout, smoke, regression | End-to-end | Logged in; 2 products added | Overview lists both; "Thank you for your order!"; badge cleared | ✅ |
| UI-CHK-002 | Order total is item total plus tax | P1 | ui, checkout, smoke, regression | Positive / computed oracle | 3 products added | Item total = Σ catalogue prices = Σ line prices; tax = 8% (half-up); total = item total + tax | ✅ |
| UI-CHK-003 | Checkout requires all customer details | P2 | ui, checkout, regression, negative | Negative / EP (3 rows) | On "Your Information" with 1 product | Missing first / last / postal code each shows its own error; stays on step | ✅ |
| UI-CHK-004 | Cancelling customer information returns to the cart | P3 | ui, checkout, regression | State transition | On "Your Information" with 1 product | Cart page shown; cart still holds the product; badge "1" | ✅ |
| UI-CHK-005 | Cancelling the order overview returns to the catalogue | P3 | ui, checkout, regression | State transition | On "Overview" with 1 product | Products page shown; order not placed; badge "1" and the product still in the cart | ✅ |
| UI-CHK-006 | Back Home after an order shows an empty cart | P3 | ui, checkout, regression | State transition | Order just completed | Products page shown; badge hidden | ✅ |
| UI-CHK-901 | Problem user can enter their last name | P2 | ui, checkout, regression, known-bug | Defect detection | problem_user on "Your Information" | Each field holds what was typed | 🐞 BUG-004 |
| UI-CHK-902 | Error user can enter their last name | P2 | ui, checkout, regression, known-bug | Defect detection | error_user on "Your Information" | Each field holds what was typed | 🐞 BUG-013 |
| UI-CHK-903 | Error user cannot continue without a last name | P2 | ui, checkout, regression, known-bug | Defect detection | ″ | "Error: Last Name is required"; stays on step | 🐞 BUG-014 |
| UI-CHK-904 | Error user can finish an order | P1 | ui, checkout, regression, known-bug | Defect detection | error_user on "Overview" with 1 product | "Thank you for your order!" | 🐞 BUG-015 |

### 7.5 API — Auth (`auth.robot`)

| ID | Title | Pri | Tags | Type | Preconditions | Expected result | Status |
|---|---|:-:|---|---|---|---|:-:|
| API-AUTH-001 | Valid credentials return a token | P1 | api, auth, smoke, regression | Positive | API reachable | 200; `token` is a non-empty string | ✅ |
| API-AUTH-002 | Wrong password returns no token | P2 | api, auth, regression, negative | Negative | ″ | 200 (API quirk, see §10.4); body `reason = "Bad credentials"`; no `token` | ✅ |
| API-AUTH-003 | Unknown user returns no token | P2 | ″ | Negative | ″ | ″ | ✅ |
| API-AUTH-004 | Empty credentials return no token | P2 | ″ | Negative / EP | ″ | ″ | ✅ |

### 7.6 API — Booking CRUD (`booking_crud.robot`)

| ID | Title | Pri | Tags | Type | Preconditions | Expected result | Status |
|---|---|:-:|---|---|---|---|:-:|
| API-HEALTH-001 | Health check responds | P2 | api, booking, smoke, regression | Positive | — | `GET /ping` → 201 | ✅ |
| API-BOOK-001 | Booking can be created | P1 | api, booking, smoke, regression | Positive | Generated payload | 200; `bookingid` int; `booking` equals payload | ✅ |
| API-BOOK-002 | Created booking can be retrieved | P1 | api, booking, smoke, regression | Positive | Booking created | 200; body equals payload | ✅ |
| API-BOOK-003 | Booking fields have correct types | P2 | api, booking, regression | Contract | ″ | Matches the `booking` JSON Schema contract: str/str/int/bool/object/str, real ISO 8601 dates, no unexpected fields | ✅ |
| API-BOOK-004 | Booking can be fully updated (PUT) | P1 | api, booking, regression | Positive | Booking + token | 200; response and stored booking equal the new payload | ✅ |
| API-BOOK-005 | Booking can be partially updated (PATCH) | P1 | api, booking, regression | Positive | Booking + token | Only the sent fields changed; the rest unchanged | ✅ |
| API-BOOK-006 | Booking can be deleted | P1 | api, booking, smoke, regression | Positive | Booking + token | 201 (API quirk); then GET → 404 | ✅ |
| API-BOOK-007 | Update without token is forbidden | P1 | api, booking, regression, negative | Negative | Booking | 403; booking unchanged | ✅ |
| API-BOOK-008 | Update with invalid token is forbidden | P1 | ″ | Negative | ″ | 403 | ✅ |
| API-BOOK-009 | Delete without token is forbidden | P1 | ″ | Negative | ″ | 403; booking still exists | ✅ |
| API-BOOK-010 | Non-existent booking is not found | P2 | ″ | Negative | — | `GET /booking/999999999` → 404 | ✅ |
| API-BOOK-011 | Booking list returns booking ids | P2 | api, booking, regression | Contract | — | 200; array of objects with int `bookingid` | ✅ |
| API-BOOK-012 | Bookings can be filtered by name | P2 | api, booking, regression | Positive | Booking with unique name | Filter `firstname`+`lastname` returns the created id | ✅ |
| API-BOOK-013 | Partial update without token is forbidden | P1 | api, booking, regression, negative | Negative / decision table | Booking | 403 | ✅ |
| API-BOOK-014 | Delete with invalid token is forbidden | P1 | ″ | Negative / decision table | Booking | 403 | ✅ |
| API-BOOK-015 | Updating a non-existent booking is not found | P3 | api, booking, regression, negative, known-bug | Negative | Token | 404 expected; API answers 405, so the test is tagged `known-bug` | 🐞 BUG-008 |

### 7.7 API — Booking validation (`booking_validation.robot`, data-driven, new)

All rows: priority P2, tags `api, validation, regression, negative`, precondition "API reachable". **Expected:** 400 Bad Request for invalid input, 200 for valid boundaries.

> *Assumption:* restful-booker has no published validation rules, so the expected results below are based on standard REST behaviour. Where the API behaves differently, the row is tagged `known-bug` and linked to a defect report (§5.4). Actual results were confirmed against the live API on 2026-12-09.

| ID | Input class | Expected | Actual | Status |
|---|---|---|---|:-:|
| API-VAL-001 | `firstname` missing | 400 | 500 | 🐞 BUG-005 |
| API-VAL-002 | `lastname` missing | 400 | 500 | 🐞 BUG-005 |
| API-VAL-003 | `totalprice` missing | 400 | 500 | 🐞 BUG-005 |
| API-VAL-004 | `depositpaid` missing | 400 | 500 | 🐞 BUG-005 |
| API-VAL-005 | `bookingdates` missing | 400 | 500 | 🐞 BUG-005 |
| API-VAL-006 | `bookingdates.checkin` missing | 400 | 500 | 🐞 BUG-005 |
| API-VAL-007 | `bookingdates.checkout` missing | 400 | 500 | 🐞 BUG-005 |
| API-VAL-008 | `totalprice` is a string (`"abc"`) | 400 | 200, stored as `null` | 🐞 BUG-006 |
| API-VAL-009 | `depositpaid` is a string (`"yes"`) | 400 | 200, stored as `true` | 🐞 BUG-006 |
| API-VAL-010 | `checkin` not a date (`"31/12/2027"`) | 400 | 200, stored as `"0NaN-aN-aN"` | 🐞 BUG-006 |
| API-VAL-011 | `totalprice` = −1 (below the boundary) | 400 | 200 | 🐞 BUG-007 |
| API-VAL-012 | `totalprice` = 0 (on the boundary) | 200 | 200 | ✅ |
| API-VAL-013 | `totalprice` = 1 (above the boundary) | 200 | 200 | ✅ |
| API-VAL-014 | `checkout` one day before `checkin` | 400 | 200 | 🐞 BUG-007 |

### 7.8 UI — Product detail (`product.robot`, new)

| ID | Title | Pri | Tags | Type | Preconditions | Expected result | Status |
|---|---|:-:|---|---|---|---|:-:|
| UI-PROD-001 | Product details match the catalogue | P3 | ui, product, regression | Positive / consistency oracle | Logged in as standard_user | Detail page shows the clicked product's name and catalogue price, and a description | ✅ |
| UI-PROD-002 | Every product opens its own detail page | P3 | ui, product, regression | Positive (all 6 products) | ″ | For each product, the detail page shows the product that was clicked, with the catalogue's name, price and image | ✅ |
| UI-PROD-003 | Product can be added to the cart from its detail page | P3 | ui, product, regression | State transition | ″ | Button turns into "Remove"; badge "1"; "Back to products" returns to the catalogue with the product still in the cart | ✅ |
| UI-PROD-901 | Problem user opens the product that was clicked | P3 | ui, product, regression, known-bug | Defect detection | Logged in as problem_user | For each product, the detail page shows the product that was clicked | 🐞 BUG-009 |
| UI-PROD-902 | Visual user sees the real prices in the catalogue | P2 | ui, product, regression, known-bug | Defect detection / consistency oracle | Logged in as visual_user | Each catalogue price equals the detail page price | 🐞 BUG-016 |
| UI-PROD-903 | Visual user sees the real product images in the catalogue | P3 | ui, product, regression, known-bug | Defect detection / consistency oracle | ″ | Each catalogue image equals the detail page image | 🐞 BUG-017 |

### 7.9 API — Booking date filters (`booking_filter.robot`, new)

Expected results follow the API documentation for `GET /booking`: *"Return bookings that have a checkin date greater than or equal to the set checkin date"*, and the same wording for `checkout`. Each test creates its own booking and filters relative to that booking's date.

| ID | Title | Pri | Tags | Type | Preconditions | Expected result | Status |
|---|---|:-:|---|---|---|---|:-:|
| API-FLT-001 | Check-in filter includes bookings starting after the date | P2 | api, booking, filter, regression | BVA (day before) | Own booking | `checkin` = booking check-in − 1 day → booking returned | ✅ |
| API-FLT-002 | Check-in filter includes bookings starting on the date | P2 | api, booking, filter, regression, known-bug | BVA (same day) | ″ | `checkin` = booking check-in → booking returned | 🐞 BUG-018 |
| API-FLT-003 | Check-in filter excludes bookings starting before the date | P2 | api, booking, filter, regression | BVA (day after) | ″ | `checkin` = booking check-in + 1 day → booking not returned | ✅ |
| API-FLT-004 | Check-out filter includes bookings ending after the date | P2 | api, booking, filter, regression, known-bug | BVA (day before) | ″ | `checkout` = booking check-out − 1 day → booking returned | 🐞 BUG-019 |
| API-FLT-005 | Check-out filter includes bookings ending on the date | P2 | api, booking, filter, regression | BVA (same day) | ″ | `checkout` = booking check-out → booking returned | ✅ |
| API-FLT-006 | Check-out filter excludes bookings ending before the date | P2 | api, booking, filter, regression, known-bug | BVA (day after) | ″ | `checkout` = booking check-out + 1 day → booking not returned | 🐞 BUG-019 |
| API-FLT-007 | Badly formatted filter date is rejected | P3 | api, booking, filter, regression, negative, known-bug | Negative | None | `checkin=31/12/2027` → 400 | 🐞 BUG-020 |

**Totals:** UI 46 test cases (incl. 7 CSV rows) · API 41 test cases (incl. 14 CSV rows) · smoke 13 · known-bug 31 (14 UI, 17 API). Full run: 56 pass, 31 skip (known bugs), 0 fail.

---

## 8. Entry, exit, suspension and resumption criteria

### 8.1 Entry criteria (a run may start when…)

| # | Criterion | How it is checked |
|---|---|---|
| EN-1 | Robocop lint and format checks pass | `lint` job in `smoke.yml` |
| EN-2 | Dependencies install and `rfbrowser init` succeeds | CI setup steps |
| EN-3 | SauceDemo login page responds | UI Test Setup (`Login Page Should Be Displayed` in the login suites, `Products Page Should Be Displayed` in the others) |
| EN-4 | restful-booker responds to `GET /ping` with 201 | API Suite Setup (API-HEALTH-001) |
| EN-5 | Test data sources exist (CSV files, Faker) | DataDriver import |

### 8.2 Exit criteria (a run or release is "done" when…)

| # | Criterion |
|---|---|
| EX-1 | 100% of `smoke` tests pass |
| EX-2 | 100% of P1 tests pass |
| EX-3 | ≥ 95% of non-`known-bug` regression tests pass, and every failure has an analysed cause (defect, environment or test issue) |
| EX-4 | Every `known-bug` test is SKIP with its documented failure, or PASS (which triggers a re-test of the defect) |
| EX-5 | Reports (log, report, screenshots) are archived as CI artifacts, and the nightly report is published |
| EX-6 | No open "Critical" severity defect in the test framework itself |

### 8.3 Suspension criteria

| # | Suspend when… | Action |
|---|---|---|
| SU-1 | SauceDemo or restful-booker is unreachable (Setup fails for all tests of a layer) | Stop that layer and mark the run "environment blocked", not "failed" |
| SU-2 | More than 30% of tests fail with the same root cause (e.g. a locator change on the site) | Stop the run and raise one framework defect, not N test defects |
| SU-3 | HTTP 429 or 503 from restful-booker in more than 3 consecutive requests | Stop the API run (rate limiting) |

### 8.4 Resumption criteria

| # | Resume when… |
|---|---|
| RE-1 | Health checks (EN-3, EN-4) pass again |
| RE-2 | The framework fix for the common root cause is merged and its smoke run is green |
| RE-3 | For rate limiting: at least 15 minutes have passed, then resume with reduced Pabot processes |

---

## 9. Test environment and test data strategy

### 9.1 Environments

| Environment | Config file | Where | Headless | Timeout | Browser |
|---|---|---|:-:|:-:|---|
| `dev` | `config/dev.py` | Developer laptop (Windows 11, Python 3.14) | No (visible) | 10 s | chromium |
| `test` | `config/test.py` | GitHub Actions `ubuntu-latest`, Docker (Python 3.12) | Yes | 20 s | chromium (firefox, webkit on manual dispatch) |

Both environments point at the same public SUT URLs, because no staging copies exist. URLs can be overridden with `BASE_URL` and `API_URL` env vars, so a future private instance needs no code change. Any value can be overridden for one run with `-v NAME:value`, e.g. `-v HEADLESS:False`.

### 9.2 Browsers

| Browser | When | Rationale |
|---|---|---|
| Chromium | Every run | Largest market share; fastest |
| Firefox, WebKit | Manual `workflow_dispatch` | Cross-engine confidence without slowing every push |

Viewport: 1366×768 (the most common desktop resolution).

### 9.3 Test data

| Data | Source | Why |
|---|---|---|
| SauceDemo user names | Constants in `common.resource` | Fixed accounts defined by the SUT |
| Checkout customer (first/last name, postcode) | `DataGenerator.py` (Faker, `en_GB`) | Realistic and different every run, which catches hidden coupling to fixed values |
| Booking payloads | `DataGenerator.py`: unique names, price 50–2000, check-in 1–90 days ahead, 1–14 nights | Valid by construction; unique names prevent collisions on the shared public API |
| Invalid logins, invalid bookings | `data/*.csv` via DataDriver | Testers can add rows without coding |
| Reproducibility | `FAKER_SEED` env var | Re-create a failing CI run's data locally |
| Clean-up | Each API suite deletes the bookings it created in Suite Teardown | Good citizenship on a shared service |

**Data ownership rule:** a test only asserts on data it created itself, never on "the first booking in the list". restful-booker is shared and resets periodically.

### 9.4 Credential handling

| Secret | Env var | Default | CI source |
|---|---|---|---|
| SauceDemo password | `SAUCE_PASSWORD` | `secret_sauce` (published on the login page) | GitHub Secret, optional |
| restful-booker user | `BOOKER_USERNAME` | `admin` (published in the API docs) | GitHub Secret, optional |
| restful-booker password | `BOOKER_PASSWORD` | `password123` (published in the API docs) | GitHub Secret, optional |

- The password is typed with Browser's `Fill Secret`, so it never appears in `log.html`.
- *Assumption:* using the published demo values as code defaults is acceptable; no other secrets exist.

---

## 10. Defect management

### 10.1 Severity (impact on the product)

| Severity | Definition | SauceDemo / restful-booker example |
|---|---|---|
| **Critical** | Core function unusable, data loss or security breach, no workaround | Checkout cannot be completed; bookings can be deleted without a token |
| **Major** | Important function broken or wrong result; workaround is hard | Wrong order total; some products cannot be added to the cart; invalid data stored |
| **Minor** | Function works but behaves incorrectly; easy workaround | Sorting has no effect; API returns 500 instead of 400 for bad input |
| **Trivial** | Cosmetic, no functional impact | Typo in an error message; wrong product image |

### 10.2 Priority (urgency to fix)

| Priority | Definition |
|---|---|
| **P1 – Immediate** | Blocks release or a P1 test path; fix before the next build |
| **P2 – High** | Fix in the current iteration |
| **P3 – Normal** | Schedule into the backlog |
| **P4 – Low** | Fix when convenient |

Severity and priority are set separately. For example, a Trivial wrong logo on the login page could still be P1 for a brand launch.

### 10.3 Bug report template

Defects are tracked as GitHub Issues using this template (also used in the README "Bugs found" section).

```markdown
### BUG-<nnn>: <one-line summary stating actual vs expected>

| Field | Value |
|---|---|
| Severity / Priority | Major / P2 |
| Environment | https://www.saucedemo.com, Chromium 1xx, Windows 11 / ubuntu-latest |
| Account / data | problem_user / secret_sauce |
| Detected by | UI-CHK-901 (tests/ui/checkout.robot) |
| Frequency | Always (5/5) |
| Status | Open — test tagged known-bug |

**Preconditions**
1. …

**Steps to reproduce**
1. …
2. …

**Expected result**
…

**Actual result**
…

**Evidence**
Screenshot / log.html link from CI run #…
```

### 10.4 Defects and quirks found (2026-12-09)

| ID | Summary | Severity / Priority | Detected by |
|---|---|---|---|
| [BUG-001](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/1) | problem_user: all 6 products show the same placeholder image (`sl-404…jpg`) | Trivial / P3 | UI-INV-901 |
| [BUG-002](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/2) | problem_user: choosing a sort option does not re-order the products (name and price) | Minor / P3 | UI-INV-902, 903 |
| [BUG-003](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/3) | problem_user: "Add to cart" does nothing for Bolt T-Shirt, Fleece Jacket and Test.allTheThings() T-Shirt (Red); badge shows 3 after adding all 6 | Major / P2 | UI-CART-901 |
| [BUG-004](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/4) | problem_user: typing in "Last Name" overwrites "First Name" (First Name shows the last name; Last Name stays empty), so checkout cannot continue | Critical / P1 | UI-CHK-901 |
| [BUG-005](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/5) | restful-booker: a missing required booking field returns 500 instead of 400 | Minor / P3 | API-VAL-001…007 |
| [BUG-006](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/6) | restful-booker: wrong types and date formats are accepted and stored corrupted (`null`, coerced `true`, `"0NaN-aN-aN"`) | Major / P2 | API-VAL-008…010 |
| [BUG-007](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/7) | restful-booker: negative price and check-out before check-in are accepted | Major / P2 | API-VAL-011, 014 |
| [BUG-008](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/8) | restful-booker: PUT / DELETE on a non-existent booking returns 405 instead of 404 | Minor / P4 | API-BOOK-015 |
| [BUG-009](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/9) | problem_user: clicking a product opens the detail page of a different product (the next product ID); Fleece Jacket opens "ITEM NOT FOUND" | Major / P2 | UI-PROD-901 |
| [BUG-010](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/10) | error_user: choosing a sort option shows the alert "Sorting is broken!" and does not re-order the products | Minor / P3 | UI-INV-904 |
| [BUG-011](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/11) | error_user: "Add to cart" does nothing for Bolt T-Shirt, Fleece Jacket and Test.allTheThings() T-Shirt (Red); badge shows 3 after adding all 6 | Major / P2 | UI-CART-902 |
| [BUG-012](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/12) | error_user: "Remove" on the catalogue page does nothing (it works on the cart page) | Minor / P3 | UI-CART-903 |
| [BUG-013](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/13) | error_user: typing in "Last Name" has no effect; the field stays empty | Major / P2 | UI-CHK-902 |
| [BUG-014](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/14) | error_user: an empty "Last Name" is accepted and checkout continues to the overview | Major / P2 | UI-CHK-903 |
| [BUG-015](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/15) | error_user: "Finish" on the order overview does nothing, so no order can be placed | Critical / P1 | UI-CHK-904 |
| [BUG-016](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/16) | visual_user: catalogue prices are wrong and change on every login; detail page and cart show the real price | Critical / P1 | UI-PROD-902 |
| [BUG-017](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/17) | visual_user: Sauce Labs Backpack shows the placeholder image in the catalogue | Trivial / P3 | UI-PROD-903 |
| [BUG-018](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/18) | restful-booker: `GET /booking?checkin=` leaves out bookings that check in on that date; documented as "greater than or equal to" | Minor / P3 | API-FLT-002 |
| [BUG-019](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/19) | restful-booker: `GET /booking?checkout=` returns bookings that check out on or *before* the date; documented as "greater than or equal to" | Major / P2 | API-FLT-004, 006 |
| [BUG-020](https://github.com/ola20sarumi/ecommerce-test-automation-robot/issues/20) | restful-booker: an unreadable filter date (e.g. `checkin=31/12/2027`) returns 500 instead of 400 | Minor / P3 | API-FLT-007 |
| Q-001 | restful-booker `POST /auth` with bad credentials answers **200** with `{"reason":"Bad credentials"}` instead of 401 | Observation (documented API behaviour) | API-AUTH-002 |
| Q-002 | restful-booker `DELETE` answers **201 Created** instead of 200/204 | Observation | API-BOOK-006 |

Full write-ups (steps, expected and actual results) are in the README section "Bugs found".

---

## 11. Project risks and mitigations

| ID | Risk to the test project | L | I | Mitigation |
|---|---|:-:|:-:|---|
| PR-01 | **Flaky third-party sites:** Heroku cold starts and occasional 5xx from restful-booker | 3 | 2 | Session retries (`max_retries=3`, back-off); `/ping` precondition; suspension criterion SU-1 reports "environment blocked" rather than test failure |
| PR-02 | **Rate limiting** when Pabot runs many API requests at once | 2 | 2 | Suite-level split (API suites stay in one process each); clean-up limited to own data; SU-3 / RE-3 |
| PR-03 | **SUT changes without notice:** SauceDemo changes markup, texts or image paths; restful-booker changes behaviour | 2 | 3 | `data-test` locators only; locators in one place per page; no asserting on image file names; nightly run detects drift within 24 h |
| PR-04 | **Shared public data:** other users create or delete bookings, or the data resets | 3 | 1 | Tests own and assert only their own data (§9.3); unique Faker names |
| PR-05 | **Intentional bugs change:** SauceDemo alters problem_user behaviour | 2 | 1 | `known-bug` tests check the *correct* behaviour, so a change appears as PASS or a different failure message, both visible |
| PR-06 | **Toolchain churn:** Browser library and Playwright updates need `rfbrowser init`; Robotidy merged into Robocop | 2 | 2 | Pinned `requirements.txt`; weekly Dependabot pull requests; Docker image as a frozen reference environment |
| PR-07 | **Secrets leak into logs** | 1 | 2 | `Fill Secret`; only public demo credentials exist; secrets via env vars and GitHub Secrets |
| PR-08 | **TLS verification disabled by default** in RequestsLibrary sessions (spike run showed `InsecureRequestWarning`) | 3 | 1 | Resolved: `Create Session … verify=${TRUE}` |
| PR-09 | **Single maintainer** (solo project) | 3 | 1 | Documentation, Robocop gate, small focused commits |

---

## 12. Metrics and reporting

| Metric | Definition | Source | Target |
|---|---|---|---|
| Pass rate | Passed ÷ (executed − skipped `known-bug`) | `report.html` / `output.xml` | Smoke 100%, regression ≥ 95% |
| Execution time — sequential | Wall-clock of `robot` full run | CI log / README table | Baseline: 119.2 s local (87 tests); 31.8 s CI (measured with 65 tests) |
| Execution time — parallel | Wall-clock of `pabot --processes 4` | CI log / README table | ≥ 40% faster than sequential. **Met:** 42.8 s local (−64%, 87 tests); 18.6 s CI (−42%, measured with 65 tests) |
| Smoke duration | Wall-clock of `smoke.yml` job | GitHub Actions | < 3 min |
| Flaky rate | Tests that changed result between two consecutive nightly runs with no code change | "Flaky tests" section of the regression job summary (`tools/compare_results.py`) | 0; any flaky test gets a `flaky` tag + issue within 1 day |
| Known-defect count | Tests reporting SKIP via `known-bug` | `report.html` tag statistics | Matches open BUG-nnn issues |
| Coverage by risk | % of P1 / P2 / P3 tests implemented | §7 inventory | P1 100%, P2 100%, P3 ≥ 80% |
| Requirement coverage | Features in §4 with ≥ 1 passing positive and ≥ 1 negative test | Tag statistics (`login`, `cart`, …) | 100% |

**Reporting channels:**

- CI artifacts on every run (14 / 30 days).
- Nightly report published to GitHub Pages.
- README status badges for smoke, regression and the report link.
- Tag statistics in `report.html` give per-feature and per-layer totals.

---

## 13. Roles and responsibilities

This is a solo project; the roles are still separated so each responsibility is explicit.

| Role | Responsibility | Held by |
|---|---|---|
| Test manager / lead | Approve this plan, the risk ranking and the exit criteria | Project owner |
| Test analyst | Design test cases and data (§6, §7), write defect reports | Project owner |
| Automation engineer | Build the framework, keywords and CI (IMPLEMENTATION_PLAN) | Project owner (with AI pair-programming assistance) |
| Reviewer | Code review against Robocop and coding standards before merge | Project owner; Robocop as the automated gate |
| Environment owner | SauceDemo (Sauce Labs) and restful-booker (Mark Winteringham) are third-party; no control. Monitored via health checks | External |

---

## 14. Schedule and milestones

Effort assumes about 2 focused hours per day. Phases map to IMPLEMENTATION_PLAN §7.

| Milestone | Content | Exit / evidence | Target |
|---|---|---|---|
| M0 — Plan approved | TEST_PLAN and IMPLEMENTATION_PLAN reviewed | Approval recorded in change history v1.0 | Day 1 |
| M1 — Foundation | Phase 0: repo, tooling, lint, CI skeleton | Lint job green | Day 2 |
| M2 — First journey | Phase 1: framework core and login tests | Smoke green in CI | Day 3 |
| M3 — UI complete | Phase 2: inventory, cart, checkout, known bugs | All UI tests ✅/🐞 as in §7 | Day 5 |
| M4 — API complete | Phase 3: auth and CRUD | All API-AUTH / API-BOOK ✅ | Day 6 |
| M5 — Data-driven | Phase 4: DataGenerator, CSV suites | UI-LOGIN-1xx and API-VAL-* reported per row | Day 7 |
| M6 — Scale and publish | Phase 5: Pabot, Docker, nightly and Pages | Report live on Pages; timing measured | Day 8 |
| M7 — Release v1.0.0 | Phase 6: README, bug reports, final review | Project DoD met | Day 9 |

---

## 15. Assumptions and open decisions

| # | Assumption / decision | Section |
|---|---|---|
| A1 | Public demo credentials may be used as code defaults | §9.4 |
| A2 | API validation expectations (400 for bad input) are based on standard REST behaviour, because restful-booker publishes no rules | §7.7 |
| A3 | ~~`PUT` on a non-existent booking returns 405~~ Confirmed; tracked as BUG-008 | §7.6 |
| A4 | ~~Adding API-VAL-*~~ Approved 2026-12-09 | §5.2 |
| A5 | Desktop Chromium is enough for push/PR; other engines run on demand | §9.2 |
| A6 | Schedule assumes about 2 h/day | §14 |
