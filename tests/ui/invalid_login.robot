*** Settings ***
Documentation     Data-driven negative login checks (UI-LOGIN-101 to 107).
...
...               DataDriver turns every row of data/invalid_logins.csv into its own test
...               case, so each combination is reported separately. It lives in its own
...               suite because DataDriver replaces all test cases of the suite it runs in.

Library           DataDriver    file=${CURDIR}/../../data/invalid_logins.csv    dialect=excel    encoding=utf-8
Resource          ../../resources/common.resource

Suite Setup       Start Browser Session
Suite Teardown    End Browser Session
Test Setup        Open Fresh Shop Page
Test Teardown     Close Test Context
Test Template     Invalid Login Should Be Rejected

Test Tags         ui    login    regression    negative


*** Test Cases ***
Invalid Login With ${username} And ${password}
    [Documentation]    Template test; DataDriver replaces it with one test per CSV row.
    ${username}    ${password}    ${expected_error}


*** Keywords ***
Invalid Login Should Be Rejected
    [Documentation]    Template keyword. DataDriver requires it to be defined in this suite file,
    ...    so it delegates to the page-object keyword.
    [Arguments]    ${username}    ${password}    ${expected_error}
    Login Should Fail With Error    ${username}    ${password}    ${expected_error}
