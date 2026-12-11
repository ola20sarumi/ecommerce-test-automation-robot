*** Settings ***
Documentation     Filtering the booking list by date: ``GET /booking?checkin=...`` and ``?checkout=...``
...               (API-FLT-001 to 007).
...
...               The API documentation says both filters return bookings whose date is
...               *greater than or equal to* the given date (format CCYY-MM-DD). Each test creates
...               its own booking and filters on the day before, the same day or the day after
...               that booking's date (boundary value analysis), so other users' bookings
...               cannot affect the result.

Resource          ../../resources/api/BookingApi.resource

Suite Setup       Open Authenticated Booking Api Session
Suite Teardown    Close Booking Api Session
Test Template     Date Filter Should Treat Booking As

Test Tags         api    booking    filter    regression


*** Test Cases ***
Check-In Filter Includes Bookings Starting After The Date
    [Documentation]    API-FLT-001. A booking that checks in the day after the filter date is returned.
    [Tags]    id:API-FLT-001
    checkin    -1    included
Check-In Filter Includes Bookings Starting On The Date
    [Documentation]    API-FLT-002. A booking that checks in on the filter date itself is returned
    ...    ("greater than or equal to"). KNOWN BUG (BUG-018): it is left out.
    [Tags]    id:API-FLT-002    known-bug    issue-18
    checkin    0    included
Check-In Filter Excludes Bookings Starting Before The Date
    [Documentation]    API-FLT-003. A booking that checks in the day before the filter date is not returned.
    [Tags]    id:API-FLT-003
    checkin    1    excluded
Check-Out Filter Includes Bookings Ending After The Date
    [Documentation]    API-FLT-004. A booking that checks out the day after the filter date is returned.
    ...    KNOWN BUG (BUG-019): the checkout filter works the other way round and leaves it out.
    [Tags]    id:API-FLT-004    known-bug    issue-19
    checkout    -1    included
Check-Out Filter Includes Bookings Ending On The Date
    [Documentation]    API-FLT-005. A booking that checks out on the filter date itself is returned.
    [Tags]    id:API-FLT-005
    checkout    0    included
Check-Out Filter Excludes Bookings Ending Before The Date
    [Documentation]    API-FLT-006. A booking that checks out the day before the filter date is not returned.
    ...    KNOWN BUG (BUG-019): the checkout filter works the other way round and returns it.
    [Tags]    id:API-FLT-006    known-bug    issue-19
    checkout    1    excluded
Badly Formatted Filter Date Is Rejected
    [Documentation]    API-FLT-007. A filter date that cannot be read as CCYY-MM-DD is a client error (400).
    ...    KNOWN BUG (BUG-020): the API answers 500 Internal Server Error.
    [Tags]    id:API-FLT-007    negative    known-bug    issue-20
    [Template]    NONE
    ${response}=    Try To Get Booking Ids    checkin=31/12/2027
    Response Status Should Be    ${response}    400
