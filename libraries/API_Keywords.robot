*** Settings ***
Documentation     Keywords for the API tests of the card demo, based on RequestsLibrary.
...
...               The contract of the API is ``sut/api/openapi.yaml``.
...
...               Variables that can be set from the command line:
...               - ``API_URL``: address of the API under test.
...               - ``FAULTS``: ``True`` runs the tests with fault insertion on.
Library           RequestsLibrary

*** Variables ***
${API_URL}     http://localhost:8080/sut/api/index.php
${FAULTS}      False    # True: run with fault insertion on (failures expected)
${CONTRACT}    ${CURDIR}/../sut/api/openapi.yaml

*** Keywords ***
Open API Session
    [Documentation]    Starts a new session named ``api``, with its own card and initial data (DAT-04, DAT-08).
    ...
    ...    The session keeps the cookie, so the next calls work on the same card.
    ...    Turns the faults on if ``FAULTS`` is ``True``. Returns the state of the card.
    Create Session    api    ${API_URL}    verify=${True}
    ${response}=    GET On Session    api    /state    expected_status=200
    IF    ${FAULTS}
        ${state}=    Turn API Faults On
    ELSE
        ${state}=    Set Variable    ${response.json()}
    END
    RETURN    ${state}

Open API Session With Test Data
    [Documentation]    Starts a new session named ``api``, with a new card and the same initial data at every run (DAT-07, DAT-08).
    ...
    ...    The data is prepared with ``POST /reset``. This is preparation, not a test step. The API must be in test mode.
    ...    Then checks the initial data: active card, limit 3000.00, 5 expenses, total 405.15.
    ...
    ...    The faults are off at the end, because the reset turns them off: use `Turn API Faults On` after the data
    ...    is ready, if ``FAULTS`` is ``True``. Returns the state of the card.
    Create Session    api    ${API_URL}    verify=${True}
    ${body}=    Create Dictionary    seed=${7}    now=2026-12-15 12:00:00
    ${response}=    POST On Session    api    /reset    json=${body}    expected_status=200
    ${state}=    Set Variable    ${response.json()}
    Should Be Equal    ${state}[card][status]    active    msg=Initial card status
    Should Be Equal    ${state}[limit][current]    3000.00    msg=Initial limit
    Should Be Equal    ${state}[total]    405.15    msg=Initial total
    ${expenses}=    GET On Session    api    /expenses    expected_status=200
    Should Be Equal As Integers    ${expenses.json()}[count]    5    msg=Initial number of expenses
    RETURN    ${state}

Turn API Faults On
    [Documentation]    Turns fault insertion on for the card of the session (FLT-01), and checks that it is on.
    ...
    ...    The session ``api`` must be open. Returns the state of the card.
    ${body}=    Create Dictionary    enabled=${True}
    ${response}=    POST On Session    api    /fault    json=${body}    expected_status=200
    Should Be True    ${response.json()}[fault]    msg=The faults are not on
    RETURN    ${response.json()}

Get State With API
    [Documentation]    Calls ``GET /state``, checks the status code 200 and the schema ``State``, and returns the state of the card.
    ...
    ...    The session ``api`` must be open.
    ${response}=    GET On Session    api    /state    expected_status=200
    Response Should Match Schema    ${response}    State
    RETURN    ${response.json()}

Change Limit With API
    [Documentation]    Calls ``POST /limit`` with a valid limit, checks the status code 200 and the schema ``State``.
    ...
    ...    ``limit`` is sent as text, exactly as written, for example ``1500.00``.
    ...
    ...    Returns the state of the card. Does not check that the limit changed: the test must do it.
    ...    The session ``api`` must be open.
    [Arguments]    ${limit}
    ${body}=    Create Dictionary    limit=${limit}
    ${response}=    POST On Session    api    /limit    json=${body}    expected_status=200
    Response Should Match Schema    ${response}    State
    RETURN    ${response.json()}

Limit Should Be Rejected By API
    [Documentation]    Calls ``POST /limit`` with a limit that is not allowed, and checks the status code 422, the schema ``Error``, the exact code and the exact message.
    ...
    ...    ``limit`` is sent as text, exactly as written. It can be empty. ``code`` and ``message`` are the expected ``error.code`` and ``error.message``.
    ...
    ...    The session ``api`` must be open.
    [Arguments]    ${limit}    ${code}    ${message}
    ${body}=    Create Dictionary    limit=${limit}
    ${response}=    POST On Session    api    /limit    json=${body}    expected_status=422
    Response Should Match Schema    ${response}    Error
    Should Be Equal    ${response.json()}[error][code]    ${code}    msg=error.code
    Should Be Equal    ${response.json()}[error][message]    ${message}    msg=error.message

Restore Maximum Limit With API
    [Documentation]    Calls ``POST /restore-limit``, checks the status code 200 and the schema ``State``, and returns the state of the card.
    ...
    ...    Does not check that the limit changed: the test must do it. The session ``api`` must be open.
    ${body}=    Create Dictionary
    ${response}=    POST On Session    api    /restore-limit    json=${body}    expected_status=200
    Response Should Match Schema    ${response}    State
    RETURN    ${response.json()}

Block Card With API
    [Documentation]    Calls ``POST /block``, checks the status code 200 and the schema ``State``, and returns the state of the card.
    ...
    ...    ``reason`` is ``stolen``, ``damaged`` or ``lost``.
    ...
    ...    Does not check that the card is blocked: the test must do it. The session ``api`` must be open and the card must be active.
    [Arguments]    ${reason}
    ${body}=    Create Dictionary    reason=${reason}
    ${response}=    POST On Session    api    /block    json=${body}    expected_status=200
    Response Should Match Schema    ${response}    State
    RETURN    ${response.json()}

Add Expenses With API Until Total Is At Least
    [Documentation]    Calls ``POST /generate`` until the total returned reaches a value. Fails if it is never reached.
    ...
    ...    ``minimum`` is the total to reach, for example ``500.01``. ``maximum_calls`` is the highest number of calls.
    ...    At least one call is always made. Checks the status code 200 and the schema of every response.
    ...
    ...    Returns the last state of the card. The session ``api`` must be open and the card must be active.
    [Arguments]    ${minimum}    ${maximum_calls}=30
    ${body}=    Create Dictionary
    FOR    ${call}    IN RANGE    ${maximum_calls}
        ${response}=    POST On Session    api    /generate    json=${body}    expected_status=200
        Response Should Match Endpoint Schema    ${response}    /generate    post
        ${state}=    Set Variable    ${response.json()}
        IF    ${state}[total] >= ${minimum}    RETURN    ${state}
    END
    Fail    The total is ${state}[total] after ${maximum_calls} calls, expected at least ${minimum}

Response Should Match Schema
    [Documentation]    Checks the JSON body of a response against a schema of the API contract.
    ...
    ...    ``schema`` is a name in ``components/schemas`` of ``openapi.yaml``: ``State``, ``ExpenseList`` or ``Error``.
    [Arguments]    ${response}    ${schema}
    ${components}=    Evaluate    yaml.safe_load(open($CONTRACT, encoding='utf-8'))['components']    modules=yaml
    Should Contain    ${components}[schemas]    ${schema}    msg=Schema not found in the API contract
    ${body}=    Set Variable    ${response.json()}
    Evaluate    openapi_schema_validator.OAS30Validator({'allOf': [{'$ref': '#/components/schemas/' + $schema}], 'components': $components}).validate($body)    modules=openapi_schema_validator

Response Should Match Endpoint Schema
    [Documentation]    Checks the JSON body of a response with status 200 against the schema written inside its endpoint in the API contract.
    ...
    ...    Use it for the endpoints whose response is not a named schema, such as ``/generate``, which returns ``State`` plus ``added``.
    ...    For the others use `Response Should Match Schema`.
    ...
    ...    ``path`` is the endpoint as in ``openapi.yaml``, for example ``/generate``. ``method`` is ``get`` or ``post``.
    [Arguments]    ${response}    ${path}    ${method}
    ${contract}=    Evaluate    yaml.safe_load(open($CONTRACT, encoding='utf-8'))    modules=yaml
    ${schema}=    Set Variable    ${contract}[paths][${path}][${method}][responses][200][content][application/json][schema]
    ${body}=    Set Variable    ${response.json()}
    Evaluate    openapi_schema_validator.OAS30Validator({'allOf': [$schema], 'components': $contract['components']}).validate($body)    modules=openapi_schema_validator
