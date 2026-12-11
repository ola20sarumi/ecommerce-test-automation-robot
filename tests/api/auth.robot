*** Settings ***
Documentation     restful-booker authentication: issuing tokens and refusing bad credentials.

Resource          ../../resources/api/BookingApi.resource

Suite Setup       Open Booking Api Session
Suite Teardown    Close Booking Api Session

Test Tags         api    auth    regression


*** Test Cases ***
Valid Credentials Return An Auth Token
    [Documentation]    API-AUTH-001. The admin account receives a non-empty token.
    [Tags]    id:API-AUTH-001    smoke
    ${body}=    Request Auth Token
    Auth Response Should Contain A Token    ${body}

Wrong Password Does Not Return A Token
    [Documentation]    API-AUTH-002. A wrong password is refused with "Bad credentials" and no token.
    [Tags]    id:API-AUTH-002    negative
    ${body}=    Request Auth Token    password=not-the-password
    Auth Response Should Report Bad Credentials    ${body}

Unknown User Does Not Return A Token
    [Documentation]    API-AUTH-003. An account that does not exist is refused with "Bad credentials".
    [Tags]    id:API-AUTH-003    negative
    ${body}=    Request Auth Token    username=no-such-user
    Auth Response Should Report Bad Credentials    ${body}

Empty Credentials Do Not Return A Token
    [Documentation]    API-AUTH-004. Empty username and password are refused with "Bad credentials".
    [Tags]    id:API-AUTH-004    negative
    ${body}=    Request Auth Token    username=${EMPTY}    password=${EMPTY}
    Auth Response Should Report Bad Credentials    ${body}
