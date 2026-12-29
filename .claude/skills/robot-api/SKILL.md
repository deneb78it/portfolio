---
name: robot-api
description: How to write API tests in this project with Robot Framework and RequestsLibrary, including the check of the JSON response schema. Use it when a test step calls an API.
---

# API tests with RequestsLibrary

The library is `RequestsLibrary` (robotframework-requests). The contract is `sut/api/openapi.yaml`.

## Check a keyword before you use it

```bash
.venv/bin/python -m robot.libdoc RequestsLibrary list
.venv/bin/python -m robot.libdoc RequestsLibrary show "POST On Session"
.venv/bin/python -m robot.libdoc libraries/API_Keywords.robot list
```

Use the keywords that end with `On Session`. The old ones, such as `Get Request` and `Post Request`, are deprecated.

## Conventions

- Start with `Open API Session` from `libraries/API_Keywords.robot`. It creates the session `api`, keeps the cookie, and turns the faults on if `FAULTS` is `True`. It returns the state of the card.
- Always give the expected status, also for errors: without it, an error status makes the keyword fail.
- **Always check the response schema** with `Response Should Match Schema`. The schema comes from the contract: do not copy it into the tests.
- Then check the values. The schema proves the structure, not the content.
- Amounts are strings with two decimals, for example `"1500.00"`. To calculate, use `decimal.Decimal` in `Evaluate`, never floating point numbers.
- For errors, check `error.code`, and `error.message` only if the test case asks for it.

```robotframework
Open API Session
${body}=    Create Dictionary    limit=3000.01
${response}=    POST On Session    api    /limit    json=${body}    expected_status=422
Response Should Match Schema    ${response}    Error
Should Be Equal    ${response.json()}[error][code]    limit_above_maximum
```

POST endpoints without data need an empty JSON object: `${body}=    Create Dictionary`.

`POST /reset` turns the faults off: do not use it in a test that must run with faults on. A new session already has the initial data.
