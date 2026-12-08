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
    [Tags]    smoke
    ${payload}=    Generate Booking Payload
    ${body}=    Create Booking    ${payload}
    Created Booking Response Should Be Valid    ${body}    ${payload}

Created Booking Can Be Retrieved
    [Documentation]    API-BOOK-002. Reading a booking back returns exactly what was stored.
    [Tags]    smoke
    ${booking_id}    ${payload}=    Create Random Booking
    ${booking}=    Get Booking    ${booking_id}
    Booking Should Match    ${booking}    ${payload}

Booking Fields Have The Correct Types
    [Documentation]    API-BOOK-003. Strings, numbers, booleans and ISO dates come back with the right types.
    ${booking_id}    ${_}=    Create Random Booking
    ${booking}=    Get Booking    ${booking_id}
    Booking Fields Should Have Correct Types    ${booking}

Booking Can Be Fully Updated
    [Documentation]    API-BOOK-004. PUT replaces every field, and the change is persisted.
    ${booking_id}    ${_}=    Create Random Booking
    ${replacement}=    Generate Booking Payload
    ${updated}=    Replace Booking    ${booking_id}    ${replacement}
    Booking Should Match    ${updated}    ${replacement}
    ${stored}=    Get Booking    ${booking_id}
    Booking Should Match    ${stored}    ${replacement}

Booking Can Be Partially Updated
    [Documentation]    API-BOOK-005. PATCH changes only the fields sent and leaves the rest untouched.
    ${booking_id}    ${original}=    Create Random Booking
    ${changes}=    Generate Partial Booking Update
    ${updated}=    Partially Update Booking    ${booking_id}    ${changes}
    Booking Should Contain Changes    ${updated}    ${original}    ${changes}

Booking Can Be Deleted
    [Documentation]    API-BOOK-006. A deleted booking can no longer be retrieved.
    [Tags]    smoke
    ${booking_id}    ${_}=    Create Random Booking
    Delete Booking    ${booking_id}
    ${response}=    Try To Get Booking    ${booking_id}
    Response Status Should Be    ${response}    404

Health Check Responds
    [Documentation]    API-HEALTH-001. The API health check answers 201 Created (restful-booker convention).
    [Tags]    smoke
    Booking Api Should Be Healthy

Booking List Returns Booking Ids
    [Documentation]    API-BOOK-011. Listing bookings returns a non-empty list of numeric booking ids.
    ${entries}=    Get Booking Ids
    Booking Id List Should Be Valid    ${entries}

Bookings Can Be Filtered By Name
    [Documentation]    API-BOOK-012. Filtering by first and last name finds the booking just created.
    ${booking_id}    ${payload}=    Create Random Booking
    ${entries}=    Get Booking Ids    firstname=${payload}[firstname]    lastname=${payload}[lastname]
    Booking Id List Should Contain    ${entries}    ${booking_id}
