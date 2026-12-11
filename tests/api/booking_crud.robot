*** Settings ***
Documentation     restful-booker booking lifecycle: create, read, full update (PUT),
...               partial update (PATCH) and delete, plus authorisation and not-found cases.
...
...               Every test creates its own booking, so tests are independent and can
...               run in any order or in parallel. The suite teardown deletes leftovers.

Resource          ../../resources/api/BookingApi.resource

Suite Setup       Open Authenticated Booking Api Session
Suite Teardown    Close Booking Api Session

Test Tags         api    booking    regression


*** Test Cases ***
Booking Can Be Created
    [Documentation]    API-BOOK-001. Creating a booking returns a numeric id and echoes every field sent.
    [Tags]    id:API-BOOK-001    smoke
    ${payload}=    Generate Booking Payload
    ${body}=    Create Booking    ${payload}
    Created Booking Response Should Be Valid    ${body}    ${payload}

Created Booking Can Be Retrieved
    [Documentation]    API-BOOK-002. Reading a booking back returns exactly what was stored.
    [Tags]    id:API-BOOK-002    smoke
    ${booking_id}    ${payload}=    Create Random Booking
    ${booking}=    Get Booking    ${booking_id}
    Booking Should Match    ${booking}    ${payload}

Booking Fields Have The Correct Types
    [Documentation]    API-BOOK-003. Strings, numbers, booleans and ISO dates come back with the right types.
    [Tags]    id:API-BOOK-003
    ${booking_id}    ${_}=    Create Random Booking
    ${booking}=    Get Booking    ${booking_id}
    Booking Fields Should Have Correct Types    ${booking}

Booking Can Be Fully Updated
    [Documentation]    API-BOOK-004. PUT replaces every field, and the change is persisted.
    [Tags]    id:API-BOOK-004
    ${booking_id}    ${_}=    Create Random Booking
    ${replacement}=    Generate Booking Payload
    ${updated}=    Replace Booking    ${booking_id}    ${replacement}
    Booking Should Match    ${updated}    ${replacement}
    ${stored}=    Get Booking    ${booking_id}
    Booking Should Match    ${stored}    ${replacement}

Booking Can Be Partially Updated
    [Documentation]    API-BOOK-005. PATCH changes only the fields sent and leaves the rest untouched.
    [Tags]    id:API-BOOK-005
    ${booking_id}    ${original}=    Create Random Booking
    ${changes}=    Generate Partial Booking Update
    ${updated}=    Partially Update Booking    ${booking_id}    ${changes}
    Booking Should Contain Changes    ${updated}    ${original}    ${changes}

Booking Can Be Deleted
    [Documentation]    API-BOOK-006. A deleted booking can no longer be retrieved.
    [Tags]    id:API-BOOK-006    smoke
    ${booking_id}    ${_}=    Create Random Booking
    Delete Booking    ${booking_id}
    ${response}=    Try To Get Booking    ${booking_id}
    Response Status Should Be    ${response}    404

Update Without Auth Token Is Forbidden
    [Documentation]    API-BOOK-007. PUT without a token is refused with 403 and the booking is unchanged.
    [Tags]    id:API-BOOK-007    negative
    ${booking_id}    ${original}=    Create Random Booking
    ${replacement}=    Generate Booking Payload
    ${response}=    Try To Replace Booking    ${booking_id}    ${replacement}
    Response Status Should Be    ${response}    403
    ${stored}=    Get Booking    ${booking_id}
    Booking Should Match    ${stored}    ${original}

Update With Invalid Auth Token Is Forbidden
    [Documentation]    API-BOOK-008. PUT with a made-up token is refused with 403.
    [Tags]    id:API-BOOK-008    negative
    ${booking_id}    ${original}=    Create Random Booking
    ${response}=    Try To Replace Booking    ${booking_id}    ${original}    token=invalid-token
    Response Status Should Be    ${response}    403

Delete Without Auth Token Is Forbidden
    [Documentation]    API-BOOK-009. DELETE without a token is refused with 403 and the booking still exists.
    [Tags]    id:API-BOOK-009    negative
    ${booking_id}    ${original}=    Create Random Booking
    ${response}=    Try To Delete Booking    ${booking_id}
    Response Status Should Be    ${response}    403
    ${stored}=    Get Booking    ${booking_id}
    Booking Should Match    ${stored}    ${original}

Non-Existent Booking Is Not Found
    [Documentation]    API-BOOK-010. Reading a booking id that does not exist returns 404.
    [Tags]    id:API-BOOK-010    negative
    ${response}=    Try To Get Booking    ${NON_EXISTENT_BOOKING_ID}
    Response Status Should Be    ${response}    404

Health Check Responds
    [Documentation]    API-HEALTH-001. The API health check answers 201 Created (restful-booker convention).
    [Tags]    id:API-HEALTH-001    smoke
    Booking Api Should Be Healthy

Booking List Returns Booking Ids
    [Documentation]    API-BOOK-011. Listing bookings returns a non-empty list of numeric booking ids.
    [Tags]    id:API-BOOK-011
    ${entries}=    Get Booking Ids
    Booking Id List Should Be Valid    ${entries}

Bookings Can Be Filtered By Name
    [Documentation]    API-BOOK-012. Filtering by first and last name finds the booking just created.
    [Tags]    id:API-BOOK-012
    ${booking_id}    ${payload}=    Create Random Booking
    ${entries}=    Get Booking Ids    firstname=${payload}[firstname]    lastname=${payload}[lastname]
    Booking Id List Should Contain    ${entries}    ${booking_id}

Partial Update Without Auth Token Is Forbidden
    [Documentation]    API-BOOK-013. PATCH without a token is refused with 403 and the booking is unchanged.
    [Tags]    id:API-BOOK-013    negative
    ${booking_id}    ${original}=    Create Random Booking
    ${changes}=    Generate Partial Booking Update
    ${response}=    Try To Partially Update Booking    ${booking_id}    ${changes}
    Response Status Should Be    ${response}    403
    ${stored}=    Get Booking    ${booking_id}
    Booking Should Match    ${stored}    ${original}

Delete With Invalid Auth Token Is Forbidden
    [Documentation]    API-BOOK-014. DELETE with a made-up token is refused with 403.
    [Tags]    id:API-BOOK-014    negative
    ${booking_id}    ${_}=    Create Random Booking
    ${response}=    Try To Delete Booking    ${booking_id}    token=invalid-token
    Response Status Should Be    ${response}    403

Updating A Non-Existent Booking Is Not Found
    [Documentation]    API-BOOK-015. KNOWN BUG (BUG-008): PUT on an id that does not exist should answer 404,
    ...    but restful-booker answers 405 Method Not Allowed.
    [Tags]    id:API-BOOK-015    negative    known-bug    issue-8
    ${replacement}=    Generate Booking Payload
    ${response}=    Try To Replace Booking    ${NON_EXISTENT_BOOKING_ID}    ${replacement}    token=${AUTH_TOKEN}
    Response Status Should Be    ${response}    404
