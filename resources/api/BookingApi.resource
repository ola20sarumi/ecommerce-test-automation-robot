*** Settings ***
Documentation    Service object for the restful-booker API: session handling,
...              authentication, booking CRUD and response checks.
...
...              Test suites never call RequestsLibrary directly; they use the
...              business-level keywords below.

Library          Collections
Library          RequestsLibrary
Library          ../../libraries/DataGenerator.py


*** Variables ***
${API_URL}                    https://restful-booker.herokuapp.com
${API_SESSION}                booker
${API_TIMEOUT}                30
${BOOKER_USERNAME}            %{BOOKER_USERNAME=admin}
${BOOKER_PASSWORD}            %{BOOKER_PASSWORD=password123}
${NON_EXISTENT_BOOKING_ID}    999999999
${AUTH_TOKEN}                 ${EMPTY}
${DATE_PATTERN}               ^\\d{4}-\\d{2}-\\d{2}$


*** Keywords ***
# ---------- Suite lifecycle ----------

Open Booking Api Session
    [Documentation]    Suite Setup: creates the HTTP session (TLS verified, with retries),
    ...    an empty list that records every booking the suite creates for clean-up, and
    ...    checks the API is up (entry criterion EN-4).
    VAR    &{headers}=    Content-Type=application/json    Accept=application/json
    Create Session    ${API_SESSION}    ${API_URL}    headers=${headers}    verify=${TRUE}
    ...    timeout=${API_TIMEOUT}    max_retries=3    backoff_factor=0.5
    VAR    @{CREATED_BOOKING_IDS}=    @{EMPTY}    scope=SUITE    # robocop: off=no-suite-variable
    Booking Api Should Be Healthy

Open Authenticated Booking Api Session
    [Documentation]    Suite Setup for suites that change bookings: also stores an auth
    ...    token in ``${AUTH_TOKEN}``.
    Open Booking Api Session
    ${token}=    Get Auth Token
    VAR    ${AUTH_TOKEN}=    ${token}    scope=SUITE    # robocop: off=no-suite-variable

Close Booking Api Session
    [Documentation]    Suite Teardown: deletes bookings created by the suite (ignoring
    ...    ones the tests already deleted) and closes the HTTP session.
    FOR    ${booking_id}    IN    @{CREATED_BOOKING_IDS}
        Try To Delete Booking    ${booking_id}    ${AUTH_TOKEN}
    END
    Delete All Sessions

Booking Api Should Be Healthy
    [Documentation]    Verifies ``GET /ping`` answers 201 (restful-booker's health check).
    GET On Session    ${API_SESSION}    /ping    expected_status=201

# ---------- Authentication ----------

Request Auth Token
    [Documentation]    Calls ``POST /auth`` and returns the JSON body.
    [Arguments]    ${username}=${BOOKER_USERNAME}    ${password}=${BOOKER_PASSWORD}
    VAR    &{credentials}=    username=${username}    password=${password}
    ${response}=    POST On Session    ${API_SESSION}    /auth    json=${credentials}    expected_status=200
    RETURN    ${response.json()}

Get Auth Token
    [Documentation]    Returns a valid auth token for the configured admin user.
    ${body}=    Request Auth Token
    Auth Response Should Contain A Token    ${body}
    RETURN    ${body}[token]

Auth Response Should Contain A Token
    [Documentation]    Verifies the auth response holds a non-empty string token.
    [Arguments]    ${body}
    Dictionary Should Contain Key    ${body}    token
    Value Should Be Of Type    ${body}[token]    str
    Should Not Be Empty    ${body}[token]

Auth Response Should Report Bad Credentials
    [Documentation]    Verifies the auth response refuses the credentials and issues no token.
    ...    Note: restful-booker answers HTTP 200 here, with the reason in the body.
    [Arguments]    ${body}
    Dictionary Should Not Contain Key    ${body}    token
    Should Be Equal    ${body}[reason]    Bad credentials

# ---------- Booking CRUD ----------

Create Booking
    [Documentation]    Calls ``POST /booking`` and returns the JSON body. The new booking
    ...    is recorded for clean-up in the suite teardown.
    [Arguments]    ${payload}
    ${response}=    POST On Session    ${API_SESSION}    /booking    json=${payload}    expected_status=200
    VAR    ${body}=    ${response.json()}
    Append To List    ${CREATED_BOOKING_IDS}    ${body}[bookingid]
    RETURN    ${body}

Create Random Booking
    [Documentation]    Creates a booking from generated data and returns its id and the payload sent.
    ${payload}=    Generate Booking Payload
    ${body}=    Create Booking    ${payload}
    RETURN    ${body}[bookingid]    ${payload}

Get Booking Ids
    [Documentation]    Calls ``GET /booking`` with optional filters (e.g. ``firstname=Jane``)
    ...    and returns the list of ``{"bookingid": n}`` entries.
    [Arguments]    &{filters}
    ${response}=    GET On Session    ${API_SESSION}    /booking    params=${filters}    expected_status=200
    RETURN    ${response.json()}

Try To Get Booking Ids
    [Documentation]    Calls ``GET /booking`` with optional filters, without asserting the status;
    ...    returns the response.
    [Arguments]    &{filters}
    ${response}=    GET On Session    ${API_SESSION}    /booking    params=${filters}    expected_status=any
    RETURN    ${response}

Get Booking
    [Documentation]    Calls ``GET /booking/{id}`` and returns the booking.
    [Arguments]    ${booking_id}
    ${response}=    GET On Session    ${API_SESSION}    /booking/${booking_id}    expected_status=200
    RETURN    ${response.json()}

Replace Booking
    [Documentation]    Calls ``PUT /booking/{id}`` (full update) and returns the updated booking.
    [Arguments]    ${booking_id}    ${payload}    ${token}=${AUTH_TOKEN}
    ${headers}=    Auth Headers    ${token}
    ${response}=    PUT On Session    ${API_SESSION}    /booking/${booking_id}    json=${payload}
    ...    headers=${headers}    expected_status=200
    RETURN    ${response.json()}

Partially Update Booking
    [Documentation]    Calls ``PATCH /booking/{id}`` with only some fields and returns the updated booking.
    [Arguments]    ${booking_id}    ${changes}    ${token}=${AUTH_TOKEN}
    ${headers}=    Auth Headers    ${token}
    ${response}=    PATCH On Session    ${API_SESSION}    /booking/${booking_id}    json=${changes}
    ...    headers=${headers}    expected_status=200
    RETURN    ${response.json()}

Delete Booking
    [Documentation]    Calls ``DELETE /booking/{id}``. restful-booker answers 201 on success.
    [Arguments]    ${booking_id}    ${token}=${AUTH_TOKEN}
    ${headers}=    Auth Headers    ${token}
    DELETE On Session    ${API_SESSION}    /booking/${booking_id}    headers=${headers}    expected_status=201

# ---------- Requests expected to fail (return the raw response) ----------

Try To Get Booking
    [Documentation]    Calls ``GET /booking/{id}`` without asserting the status; returns the response.
    [Arguments]    ${booking_id}
    ${response}=    GET On Session    ${API_SESSION}    /booking/${booking_id}    expected_status=any
    RETURN    ${response}

Try To Create Booking
    [Documentation]    Calls ``POST /booking`` without asserting the status; returns the response.
    ...    A booking that is created anyway is recorded for clean-up.
    [Arguments]    ${payload}
    ${response}=    POST On Session    ${API_SESSION}    /booking    json=${payload}    expected_status=any
    IF    ${response.status_code} == 200
        Append To List    ${CREATED_BOOKING_IDS}    ${response.json()}[bookingid]
    END
    RETURN    ${response}

Try To Partially Update Booking
    [Documentation]    Calls ``PATCH /booking/{id}`` with an optional token, without asserting the status.
    [Arguments]    ${booking_id}    ${changes}    ${token}=${NONE}
    ${headers}=    Auth Headers    ${token}
    ${response}=    PATCH On Session    ${API_SESSION}    /booking/${booking_id}    json=${changes}
    ...    headers=${headers}    expected_status=any
    RETURN    ${response}

Try To Replace Booking
    [Documentation]    Calls ``PUT /booking/{id}`` with an optional token, without asserting the status.
    [Arguments]    ${booking_id}    ${payload}    ${token}=${NONE}
    ${headers}=    Auth Headers    ${token}
    ${response}=    PUT On Session    ${API_SESSION}    /booking/${booking_id}    json=${payload}
    ...    headers=${headers}    expected_status=any
    RETURN    ${response}

Try To Delete Booking
    [Documentation]    Calls ``DELETE /booking/{id}`` with an optional token, without asserting the status.
    [Arguments]    ${booking_id}    ${token}=${NONE}
    ${headers}=    Auth Headers    ${token}
    ${response}=    DELETE On Session    ${API_SESSION}    /booking/${booking_id}
    ...    headers=${headers}    expected_status=any
    RETURN    ${response}

Auth Headers
    [Documentation]    Returns a Cookie header for ``token``, or no extra headers when it is ``None``.
    [Arguments]    ${token}
    IF    $token is None    RETURN    &{EMPTY}
    VAR    &{headers}=    Cookie=token=${token}
    RETURN    ${headers}

# ---------- Response checks ----------

Response Status Should Be
    [Documentation]    Verifies the HTTP status code of a response.
    [Arguments]    ${response}    ${expected_status}
    Should Be Equal As Integers    ${response.status_code}    ${expected_status}
    ...    msg=Expected HTTP ${expected_status} but got ${response.status_code}: ${response.text}

Created Booking Response Should Be Valid
    [Documentation]    Verifies ``POST /booking`` returned an integer id and echoed the payload.
    [Arguments]    ${body}    ${payload}
    Value Should Be Of Type    ${body}[bookingid]    int
    Booking Should Match    ${body}[booking]    ${payload}

Booking Id List Should Be Valid
    [Documentation]    Verifies a ``GET /booking`` result is a non-empty list of ``{"bookingid": int}``.
    [Arguments]    ${entries}
    Should Not Be Empty    ${entries}
    FOR    ${entry}    IN    @{entries}
        Value Should Be Of Type    ${entry}[bookingid]    int
    END

Booking Id List Should Contain
    [Documentation]    Verifies the booking id appears in a ``GET /booking`` result.
    [Arguments]    ${entries}    ${booking_id}    ${msg}=${NONE}
    ${ids}=    Evaluate    [entry['bookingid'] for entry in $entries]
    List Should Contain Value    ${ids}    ${booking_id}    msg=${msg}

Booking Id List Should Not Contain
    [Documentation]    Verifies the booking id does not appear in a ``GET /booking`` result.
    [Arguments]    ${entries}    ${booking_id}    ${msg}=${NONE}
    ${ids}=    Evaluate    [entry['bookingid'] for entry in $entries]
    List Should Not Contain Value    ${ids}    ${booking_id}    msg=${msg}

Date Filter Should Treat Booking As
    [Documentation]    Creates a booking, then calls ``GET /booking`` with the ``filter`` parameter
    ...    (``checkin`` or ``checkout``) set to the booking's own date of that kind moved by ``days``
    ...    (-1, 0 or 1), and verifies the booking is ``included`` or ``excluded`` in the result.
    [Arguments]    ${filter}    ${days}    ${expected}
    ${booking_id}    ${payload}=    Create Random Booking
    VAR    ${booking_date}=    ${payload}[bookingdates][${filter}]
    ${filter_date}=    Evaluate
    ...    (datetime.date.fromisoformat($booking_date) + datetime.timedelta(days=int($days))).isoformat()
    ...    modules=datetime
    VAR    &{params}=    ${filter}=${filter_date}
    ${entries}=    Get Booking Ids    &{params}
    VAR    ${context}=    booking ${booking_id} with ${filter} ${booking_date}, filter ?${filter}=${filter_date}
    IF    $expected == 'included'
        Booking Id List Should Contain    ${entries}    ${booking_id}    msg=Expected ${context} to include it.
    ELSE
        Booking Id List Should Not Contain    ${entries}    ${booking_id}    msg=Expected ${context} to exclude it.
    END

Booking Should Match
    [Documentation]    Verifies every field of a booking equals the expected values.
    [Arguments]    ${actual}    ${expected}
    Dictionaries Should Be Equal    ${actual}    ${expected}

Booking Fields Should Have Correct Types
    [Documentation]    Verifies the type and format of every field in a booking.
    [Arguments]    ${booking}
    Value Should Be Of Type    ${booking}[firstname]    str
    Value Should Be Of Type    ${booking}[lastname]    str
    Value Should Be Of Type    ${booking}[totalprice]    int
    Value Should Be Of Type    ${booking}[depositpaid]    bool
    Value Should Be Of Type    ${booking}[bookingdates]    dict
    Value Should Be Of Type    ${booking}[additionalneeds]    str
    Should Match Regexp    ${booking}[bookingdates][checkin]    ${DATE_PATTERN}
    Should Match Regexp    ${booking}[bookingdates][checkout]    ${DATE_PATTERN}

Booking Should Contain Changes
    [Documentation]    Verifies a PATCH changed the given fields and left every other field as it was.
    [Arguments]    ${updated}    ${original}    ${changes}
    ${expected}=    Copy Dictionary    ${original}    deepcopy=${TRUE}
    Set To Dictionary    ${expected}    &{changes}
    Booking Should Match    ${updated}    ${expected}

Value Should Be Of Type
    [Documentation]    Verifies the Python type name of ``value``, e.g. ``int`` or ``str``.
    [Arguments]    ${value}    ${expected_type}
    ${actual_type}=    Evaluate    type($value).__name__
    Should Be Equal    ${actual_type}    ${expected_type}
    ...    msg=Expected ${expected_type} but got ${actual_type} (${value}).
