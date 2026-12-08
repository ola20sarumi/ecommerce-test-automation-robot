*** Settings ***
Documentation    Page object for the SauceDemo login page.

Library          Browser


*** Variables ***
${LOGIN_USERNAME_INPUT}    [data-test="username"]
${LOGIN_PASSWORD_INPUT}    [data-test="password"]
${LOGIN_BUTTON}            [data-test="login-button"]
${LOGIN_ERROR_MESSAGE}     [data-test="error"]


*** Keywords ***
Login Page Should Be Displayed
    [Documentation]    Verifies the login form is visible.
    Wait For Elements State    ${LOGIN_BUTTON}    visible

Log In As
    [Documentation]    Submits the login form. The password defaults to ``${SAUCE_PASSWORD}``
    ...    and is typed with ``Fill Secret`` so it never appears in the log.
    [Arguments]    ${username}    ${password}=${SAUCE_PASSWORD}
    Fill Text    ${LOGIN_USERNAME_INPUT}    ${username}
    Fill Secret    ${LOGIN_PASSWORD_INPUT}    $password
    Click    ${LOGIN_BUTTON}

Log In And Measure Duration
    [Documentation]    Logs in, waits for the product catalogue and returns the elapsed seconds.
    [Arguments]    ${username}
    ${start}=    Get Time    epoch
    Log In As    ${username}
    Products Page Should Be Displayed
    ${end}=    Get Time    epoch
    ${seconds}=    Evaluate    $end - $start
    Log    Login took ${seconds}s
    RETURN    ${seconds}

Login Error Should Be
    [Documentation]    Verifies the error banner shown under the login form.
    [Arguments]    ${expected_message}
    Get Text    ${LOGIN_ERROR_MESSAGE}    ==    ${expected_message}

Login Should Fail With Error
    [Documentation]    Template keyword for data-driven negative logins: the user must stay
    ...    on the login page and see ``expected_error``.
    [Arguments]    ${username}    ${password}    ${expected_error}
    Log In As    ${username}    ${password}
    Login Error Should Be    ${expected_error}
    Login Page Should Be Displayed
