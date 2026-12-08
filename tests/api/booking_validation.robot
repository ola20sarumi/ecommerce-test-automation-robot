*** Settings ***
Documentation     Data-driven validation and boundary checks for ``POST /booking``
...               (API-VAL-001 to 014).
...
...               Each row of data/invalid_bookings.csv changes one field of an otherwise
...               valid generated booking. Expected results follow standard REST behaviour
...               (400 for invalid input); rows where restful-booker differs are tagged
...               known-bug and linked to a bug report in the README.

Library           DataDriver    file=${CURDIR}/../../data/invalid_bookings.csv    dialect=excel    encoding=utf-8
Resource          ../../resources/api/BookingApi.resource

Suite Setup       Open Authenticated Booking Api Session
Suite Teardown    Close Booking Api Session
Test Template     Booking With Changed Field Should Get Status

Test Tags         api    validation    regression    negative


*** Test Cases ***
Booking With ${field} Set To ${value}
    [Documentation]    Template test; DataDriver replaces it with one test per CSV row.
    ${field}    ${value}    ${expected_status}


*** Keywords ***
Booking With Changed Field Should Get Status
    [Documentation]    Template keyword: sends a valid booking with one field changed and
    ...    checks the status code. DataDriver requires it to be defined in this suite file.
    [Arguments]    ${field}    ${value}    ${expected_status}
    ${payload}=    Generate Booking Payload With    ${field}    ${value}
    ${response}=    Try To Create Booking    ${payload}
    Response Status Should Be    ${response}    ${expected_status}
