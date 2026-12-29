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
        ${body}=    Create Dictionary    enabled=${True}
        ${response}=    POST On Session    api    /fault    json=${body}    expected_status=200
    END
    RETURN    ${response.json()}

Response Should Match Schema
    [Documentation]    Checks the JSON body of a response against a schema of the API contract.
    ...
    ...    ``schema`` is a name in ``components/schemas`` of ``openapi.yaml``: ``State``, ``ExpenseList`` or ``Error``.
    [Arguments]    ${response}    ${schema}
    ${components}=    Evaluate    yaml.safe_load(open($CONTRACT, encoding='utf-8'))['components']    modules=yaml
    Should Contain    ${components}[schemas]    ${schema}    msg=Schema not found in the API contract
    ${body}=    Set Variable    ${response.json()}
    Evaluate    openapi_schema_validator.OAS30Validator({'allOf': [{'$ref': '#/components/schemas/' + $schema}], 'components': $components}).validate($body)    modules=openapi_schema_validator
