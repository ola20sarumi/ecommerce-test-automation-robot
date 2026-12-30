*** Settings ***
Documentation    Shared browser lifecycle and keywords for every UI suite.
...
...              Import only this file from UI test suites: it pulls in all page objects.
...              Environment-specific values come from a variable file
...              (``-V config/dev.py`` or ``-V config/test.py``); the defaults below
...              let a suite run without one.

Library          Browser
Resource         pages/LoginPage.resource
Resource         pages/InventoryPage.resource
Resource         pages/ProductPage.resource
Resource         pages/CartPage.resource
Resource         pages/CheckoutPage.resource


*** Variables ***
${BASE_URL}                   https://www.saucedemo.com
${BROWSER}                    chromium
${HEADLESS}                   ${TRUE}
${TIMEOUT}                    10s
${SLOW_LOGIN_LIMIT}           15
# For known-bug tests where the shop never responds: the step runs entirely in the browser, so
# waiting the full ${TIMEOUT} would only make the longest suites, and so the parallel run, slower.
${NO_RESPONSE_TIMEOUT}        5s
${VIEWPORT}                   {'width': 1366, 'height': 768}

${STANDARD_USER}              standard_user
${LOCKED_OUT_USER}            locked_out_user
${PROBLEM_USER}               problem_user
${PERFORMANCE_GLITCH_USER}    performance_glitch_user
${ERROR_USER}                 error_user
${VISUAL_USER}                visual_user
${SAUCE_PASSWORD}             %{SAUCE_PASSWORD=secret_sauce}


*** Keywords ***
Start Browser Session
    [Documentation]    Suite Setup: starts one browser per suite (per process under Pabot).
    ...    Screenshots are taken by the test teardown instead of Browser's own
    ...    run-on-failure hook, so failed BuiltIn assertions get one too, without duplicates.
    Set Browser Timeout    ${TIMEOUT}
    Register Keyword To Run On Failure    ${NONE}
    New Browser    ${BROWSER}    headless=${HEADLESS}

End Browser Session
    [Documentation]    Suite Teardown: closes every browser the suite opened.
    Close Browser    ALL

Open Fresh Shop Page
    [Documentation]    Test Setup: opens a brand-new browser context, so no cookies,
    ...    local storage or cart contents leak from one test into the next.
    New Context    viewport=${VIEWPORT}
    New Page    ${BASE_URL}
    Login Page Should Be Displayed

Open Shop As
    [Documentation]    Test Setup: opens the catalogue in a fresh context, already logged in as the
    ...    given user. Sets the session cookie instead of using the login form, which only the
    ...    login suites need to exercise.
    [Arguments]    ${username}
    New Context    viewport=${VIEWPORT}
    Set Session Cookie For    ${username}
    New Page    ${BASE_URL}${INVENTORY_PATH}
    Products Page Should Be Displayed

Close Test Context
    [Documentation]    Test Teardown: takes a full-page screenshot unless the test passed,
    ...    then closes the context opened by the test setup. "Unless passed" (rather than
    ...    "if failed") also captures evidence for known-bug tests, which ``--skiponfailure``
    ...    has already turned into SKIP by the time the teardown runs.
    IF    $TEST_STATUS != 'PASS'    Take Screenshot    fullPage=${TRUE}
    Close Context

Duration Should Be Below
    [Documentation]    Fails if ``seconds`` is not below ``limit`` seconds.
    [Arguments]    ${seconds}    ${limit}
    Should Be True    ${seconds} < ${limit}
    ...    msg=Took ${seconds}s, expected under ${limit}s.

List Should Be Sorted
    [Documentation]    Fails unless ``values`` are in ``ascending`` or ``descending`` order.
    [Arguments]    ${values}    ${order}
    Should Contain Any    ${order}    ascending    descending
    ${expected}=    Evaluate    sorted($values, reverse=$order == 'descending')
    Lists Should Be Equal    ${values}    ${expected}
    ...    msg=Values are not in ${order} order.    values=${FALSE}
