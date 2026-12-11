*** Settings ***
Documentation     Login behaviour of the SauceDemo shop: successful sign-in, blocked
...               accounts, slow but valid logins and logging out.
...               Invalid credential combinations live in invalid_login.robot (data-driven).

Resource          ../../resources/common.resource

Suite Setup       Start Browser Session
Suite Teardown    End Browser Session
Test Setup        Open Fresh Shop Page
Test Teardown     Close Test Context

Test Tags         ui    login    regression


*** Test Cases ***
Standard User Can Log In
    [Documentation]    UI-LOGIN-001. A customer with valid credentials lands on the product catalogue.
    [Tags]    id:UI-LOGIN-001    smoke
    Log In As    ${STANDARD_USER}
    Products Page Should Be Displayed

Locked Out User Is Refused Access
    [Documentation]    UI-LOGIN-002. A locked account is told why it cannot sign in and stays on the login page.
    [Tags]    id:UI-LOGIN-002    smoke    negative
    Log In As    ${LOCKED_OUT_USER}
    Login Error Should Be    Epic sadface: Sorry, this user has been locked out.
    Login Page Should Be Displayed

Performance Glitch User Can Log In Within Acceptable Time
    [Documentation]    UI-LOGIN-003. The slow account still reaches the catalogue, within an agreed upper limit.
    [Tags]    id:UI-LOGIN-003
    ${seconds}=    Log In And Measure Duration    ${PERFORMANCE_GLITCH_USER}
    Duration Should Be Below    ${seconds}    ${SLOW_LOGIN_LIMIT}

Logged In User Can Log Out
    [Documentation]    UI-LOGIN-004. Logging out returns the customer to the login page.
    [Tags]    id:UI-LOGIN-004
    Log In As    ${STANDARD_USER}
    Products Page Should Be Displayed
    Log Out
    Login Page Should Be Displayed
