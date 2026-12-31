*** Settings ***
Documentation     UI tests and API+DB tests for the card demo.
...
...               Each test is tagged with the requirements it verifies, described in ``docs/sut.md``, and with its level:
...               - ``UI``: the test uses only the web page. A setup may prepare the data with ``POST /reset``, on the session of the page.
...               - ``API+DB``: the test calls the API and reads the database. It does not open a browser.
...
...               To run one level only: ``robot --include UI tests/sut.robot`` or ``robot --include API+DB tests/sut.robot``.
...
...               The tests ``TC-LIM`` are described in ``docs/tests/limit/strategy.md``. In their documentation, T is the total expenses
...               and B is the balance, both read during the test.
...
...               With fault insertion on (``-v FAULTS:True``), the tests related to the faults are expected to fail.
Resource          ../libraries/UI_Keywords.robot
Resource          ../libraries/API_Keywords.robot
Resource          ../libraries/SQL_Keywords.robot

*** Variables ***
# Used by TC-LIM-08 only: its setup sets them, before the faults are turned on
${CARD_TOKEN}    ${EMPTY}    # Token of the card
${REAL_TOTAL}    ${EMPTY}    # Real total expenses

*** Test Cases ***
# UI tests

Total Equals The Sum Of All Expenses
    [Documentation]    Checks that the total shown in the summary equals the sum of the "Value in EUR" column across all the pages.
    ...
    ...    *Steps:* start from the 5 initial expenses, add 10 more to fill two pages, then sum the values of both pages.
    ...
    ...    *Expected result:* the total equals the sum.
    ...
    ...    *With faults on:* fails because of F-01, which leaves the most recent expense out of the total.
    [Tags]    EXP-04    UI
    [Setup]    Open The Card Demo
    Add Five Expenses    10
    Add Five Expenses    15
    ${sum}=    Sum Expenses On All Pages
    Get Text    [data-testid=total]    ==    ${sum} EUR

TC-LIM-01 Change The Limit On The Page
    [Documentation]    Verifies that the user can set a limit inside the allowed range and immediately sees the new limit and balance. This is the main use of the feature.
    ...
    ...    *Steps:* read the total expenses (T), change the limit to 1500.00, then reload the page.
    ...
    ...    *Expected result:* without a reload, the limit is 1,500.00 EUR, the total is still T, the balance is 1500.00 - T and there is no error. After the reload, the limit and the balance are the same.
    ...
    ...    *With faults on:* fails because of F-03: the new limit is submitted, but the current limit stays 3,000.00 EUR.
    [Tags]    TC-LIM-01    LIM-01    LIM-06    UI
    [Setup]    Open The Card Demo With Test Data
    Amount On Page Should Be    current-limit    3000.00
    ${total}=    Read Amount On Page    total
    Open Card Management
    Change Limit On Page    1500.00
    Amount On Page Should Be    current-limit    1500.00
    Amount On Page Should Be    total    ${total}
    ${balance}=    Subtract Amounts    1500.00    ${total}
    Amount On Page Should Be    balance    ${balance}
    Limit Error On Page Should Be    ${EMPTY}
    Reload
    Amount On Page Should Be    current-limit    1500.00
    Amount On Page Should Be    balance    ${balance}

TC-LIM-02 Restore The Maximum Limit On The Page
    [Documentation]    Verifies that the user can go back to the maximum limit after lowering it, and sees the limit and the balance updated.
    ...
    ...    *Steps:* read the total expenses (T), change the limit to 1500.00, then restore the maximum limit.
    ...
    ...    *Expected result:* without a reload, the limit is 3,000.00 EUR again, the balance is 3000.00 - T and there is no error.
    ...
    ...    *With faults on:* fails because of F-03: the limit cannot be lowered, so the restore cannot be tested.
    [Tags]    TC-LIM-02    LIM-05    LIM-06    UI
    [Setup]    Open The Card Demo With Test Data
    ${total}=    Read Amount On Page    total
    Open Card Management
    Change Limit On Page    1500.00
    Amount On Page Should Be    current-limit    1500.00
    Restore Maximum Limit On Page
    Amount On Page Should Be    current-limit    3000.00
    ${balance}=    Subtract Amounts    3000.00    ${total}
    Amount On Page Should Be    balance    ${balance}
    Limit Error On Page Should Be    ${EMPTY}

TC-LIM-03 Show An Error For A Limit Above The Maximum
    [Documentation]    Verifies that the first value above the maximum is rejected with a visible error, and that the amounts on the page do not change.
    ...
    ...    *Steps:* read the balance (B), then submit the limit 3000.01.
    ...
    ...    *Expected result:* the error is "The limit cannot be higher than 3,000.00 EUR.", the limit is still 3,000.00 EUR and the balance is still B.
    ...
    ...    *With faults on:* passes, because F-03 affects valid limits only.
    [Tags]    TC-LIM-03    LIM-02    LIM-07    UI
    [Setup]    Open The Card Demo With Test Data
    Amount On Page Should Be    current-limit    3000.00
    ${balance}=    Read Amount On Page    balance
    Open Card Management
    Change Limit On Page    3000.01
    Limit Error On Page Should Be    The limit cannot be higher than 3,000.00 EUR.
    Amount On Page Should Be    current-limit    3000.00
    Amount On Page Should Be    balance    ${balance}

TC-LIM-04 Show An Error For A Limit Below The Minimum
    [Documentation]    Verifies that the first value below the minimum is rejected with a visible error, and that the amounts on the page do not change.
    ...
    ...    *Steps:* read the balance (B), then submit the limit 499.99.
    ...
    ...    *Expected result:* the error is "The limit cannot be lower than 500.00 EUR.", the limit is still 3,000.00 EUR and the balance is still B.
    ...
    ...    *With faults on:* passes, because F-03 affects valid limits only.
    [Tags]    TC-LIM-04    LIM-03    LIM-07    UI
    [Setup]    Open The Card Demo With Test Data
    Amount On Page Should Be    current-limit    3000.00
    ${balance}=    Read Amount On Page    balance
    Open Card Management
    Change Limit On Page    499.99
    Limit Error On Page Should Be    The limit cannot be lower than 500.00 EUR.
    Amount On Page Should Be    current-limit    3000.00
    Amount On Page Should Be    balance    ${balance}

TC-LIM-05 Show An Error For A Limit Below The Total Expenses
    [Documentation]    Verifies that a limit 0.01 EUR below the total expenses is rejected with a visible error. Otherwise the user would see a negative balance.
    ...
    ...    *Steps:* add expenses until the total is at least 500.01 EUR, so that the minimum limit is not the reason of the error. Read the total (T) and the balance (B), then submit the limit T - 0.01.
    ...
    ...    *Expected result:* the error is "The limit cannot be lower than the total expenses.", the limit is still 3,000.00 EUR and the balance is still B.
    ...
    ...    *With faults on:* passes, because F-03 affects valid limits only. F-01 lowers the T shown, but T - 0.01 is still below the real total.
    [Tags]    TC-LIM-05    LIM-04    LIM-07    UI
    [Setup]    Open The Card Demo With Test Data
    Add Expenses On Page Until Total Is At Least    500.01    maximum_presses=30
    Amount On Page Should Be    current-limit    3000.00
    ${total}=    Read Amount On Page    total
    ${balance}=    Read Amount On Page    balance
    ${limit}=    Subtract Amounts    ${total}    0.01
    Open Card Management
    Change Limit On Page    ${limit}
    Limit Error On Page Should Be    The limit cannot be lower than the total expenses.
    Amount On Page Should Be    current-limit    3000.00
    Amount On Page Should Be    balance    ${balance}

TC-LIM-13 Show An Error For A Value That Is Not A Valid Amount
    [Documentation]    Verifies that empty values, text, too many decimals and commas are rejected with a message that explains the format, and that the amounts on the page do not change.
    ...
    ...    *Steps:* read the balance (B), then submit an empty value, ``abc``, ``1500.005`` and ``1500,00``. Reload the page between two values, so that an old message cannot make the test pass.
    ...
    ...    *Expected result:* for each value the error is "Enter a valid amount, for example 1500.00.", the limit is still 3,000.00 EUR and the balance is still B. After each reload there is no error.
    ...
    ...    *With faults on:* passes, because F-03 affects valid limits only.
    [Tags]    TC-LIM-13    LIM-07    LIM-08    UI
    [Setup]    Open The Card Demo With Test Data
    Amount On Page Should Be    current-limit    3000.00
    ${balance}=    Read Amount On Page    balance
    Value Should Be Rejected On Page As Not Valid    ${EMPTY}    ${balance}
    Reload And Check That No Limit Error Is Shown
    Value Should Be Rejected On Page As Not Valid    abc    ${balance}
    Reload And Check That No Limit Error Is Shown
    Value Should Be Rejected On Page As Not Valid    1500.005    ${balance}
    Reload And Check That No Limit Error Is Shown
    Value Should Be Rejected On Page As Not Valid    1500,00    ${balance}

TC-LIM-16 Disable The Change And The Restore Of The Limit On The Page While The Card Is Blocked
    [Documentation]    Verifies that after blocking the card the user cannot change or restore the limit, sees the reason, and still finds the same limit. The limit is lowered first, so that the restore would have an effect.
    ...
    ...    *Steps:* read the total expenses (T), change the limit to 1500.00, block the card with the reason "lost", then reload the page.
    ...
    ...    *Expected result:* before the block, the limit field and the buttons to change and restore the limit are enabled. After the block, and again after the reload, they are disabled, the reason is "The card is blocked. Unblock it to change the limit.", the card is Blocked, the limit is 1,500.00 EUR and the balance is 1500.00 - T.
    ...
    ...    *With faults on:* fails because of F-03: the limit cannot be lowered, so the test stops before the block. F-04 would also make the next step fail, because the card stays Active.
    [Tags]    TC-LIM-16    LIM-09    UI
    [Setup]    Open The Card Demo With Test Data
    ${total}=    Read Amount On Page    total
    Open Card Management
    Change Limit On Page    1500.00
    Amount On Page Should Be    current-limit    1500.00
    ${balance}=    Subtract Amounts    1500.00    ${total}
    Amount On Page Should Be    balance    ${balance}
    Limit Controls On Page Should Be    enabled
    Block Card On Page    lost
    Limit Should Be Locked On Page    1500.00    ${balance}
    Reload
    Open Card Management
    Limit Should Be Locked On Page    1500.00    ${balance}

# API+DB tests

TC-LIM-06 Save A Limit Equal To The Minimum
    [Documentation]    Verifies that the lowest limit allowed is accepted and saved. A wrong comparison would reject it.
    ...
    ...    *Steps:* read the state and the total (T), change the limit to 500.00, then read the card in the database.
    ...
    ...    *Expected result:* the API returns the limit 500.00, the total T and the balance 500.00 - T. The saved limit is 500.00.
    ...
    ...    *With faults on:* fails because of F-03: the change is accepted, but the limit stays 3000.00.
    [Tags]    TC-LIM-06    LIM-01    LIM-06    API+DB
    [Setup]    Prepare API And Database
    ${state}=    Get State With API
    ${token}=    Set Variable    ${state}[card][token]
    Should Be Equal    ${state}[limit][current]    3000.00    msg=limit.current
    ${total}=    Set Variable    ${state}[total]
    ${state}=    Change Limit With API    500.00
    Should Be Equal    ${state}[limit][current]    500.00    msg=limit.current
    Should Be Equal    ${state}[total]    ${total}    msg=total
    ${balance}=    Subtract Amounts    500.00    ${total}
    Should Be Equal    ${state}[balance]    ${balance}    msg=balance
    Saved Limit Should Be    ${token}    500.00
    [Teardown]    Disconnect From Database

TC-LIM-07 Save A Limit Equal To The Maximum
    [Documentation]    Verifies that the highest limit allowed is accepted and saved. The limit is lowered first, because the card already starts from the maximum.
    ...
    ...    *Steps:* read the state and the total (T), change the limit to 1500.00, then to 3000.00. Read the card in the database after each change.
    ...
    ...    *Expected result:* the API returns the new limit, and the database has the same value. At the end the balance is 3000.00 - T.
    ...
    ...    *With faults on:* fails because of F-03: the first change to 1500.00 is accepted but not saved.
    [Tags]    TC-LIM-07    LIM-01    LIM-06    API+DB
    [Setup]    Prepare API And Database
    ${state}=    Get State With API
    ${token}=    Set Variable    ${state}[card][token]
    ${total}=    Set Variable    ${state}[total]
    ${state}=    Change Limit With API    1500.00
    Should Be Equal    ${state}[limit][current]    1500.00    msg=limit.current
    Saved Limit Should Be    ${token}    1500.00
    ${state}=    Change Limit With API    3000.00
    Should Be Equal    ${state}[limit][current]    3000.00    msg=limit.current
    ${balance}=    Subtract Amounts    3000.00    ${total}
    Should Be Equal    ${state}[balance]    ${balance}    msg=balance
    Saved Limit Should Be    ${token}    3000.00
    [Teardown]    Disconnect From Database

TC-LIM-08 Save A Limit Equal To The Total Expenses
    [Documentation]    Verifies that a limit equal to the total expenses is accepted and saved, with a balance of zero. Only a limit below the total must be rejected.
    ...
    ...    *Steps:* the setup adds expenses until the total is at least 500.01 EUR, and records the total (T) before any fault is turned on. Change the limit to T, read the card in the database, then read the state.
    ...
    ...    *Expected result:* the limit returned and the saved limit are T. The total is still T and the balance is 0.00.
    ...
    ...    *With faults on:* fails because of F-03: T is the real total, so the change is accepted, but the limit is not saved. The total and the balance, which F-01 also changes, are checked last.
    [Tags]    TC-LIM-08    LIM-01    LIM-06    API+DB
    [Setup]    Prepare API And Database With Total Above The Minimum Limit
    ${state}=    Change Limit With API    ${REAL_TOTAL}
    Should Be Equal    ${state}[limit][current]    ${REAL_TOTAL}    msg=limit.current
    Saved Limit Should Be    ${CARD_TOKEN}    ${REAL_TOTAL}
    ${state}=    Get State With API
    Should Be Equal    ${state}[limit][current]    ${REAL_TOTAL}    msg=limit.current
    Should Be Equal    ${state}[total]    ${REAL_TOTAL}    msg=total
    Should Be Equal    ${state}[balance]    0.00    msg=balance
    [Teardown]    Disconnect From Database

TC-LIM-09 Save The Maximum Limit After A Restore
    [Documentation]    Verifies that the restore saves the maximum limit after the limit was lowered, and returns the updated limit and balance.
    ...
    ...    *Steps:* read the state and the total (T), change the limit to 1500.00, then restore the maximum limit. Read the card in the database after each action.
    ...
    ...    *Expected result:* after the restore, the API returns the limit 3000.00 and the balance 3000.00 - T. The saved limit is 3000.00.
    ...
    ...    *With faults on:* fails because of F-03: the limit is not lowered, so the restore cannot be tested.
    [Tags]    TC-LIM-09    LIM-05    LIM-06    API+DB
    [Setup]    Prepare API And Database
    ${state}=    Get State With API
    ${token}=    Set Variable    ${state}[card][token]
    ${total}=    Set Variable    ${state}[total]
    ${state}=    Change Limit With API    1500.00
    Should Be Equal    ${state}[limit][current]    1500.00    msg=limit.current
    Saved Limit Should Be    ${token}    1500.00
    ${state}=    Restore Maximum Limit With API
    Should Be Equal    ${state}[limit][current]    3000.00    msg=limit.current
    ${balance}=    Subtract Amounts    3000.00    ${total}
    Should Be Equal    ${state}[balance]    ${balance}    msg=balance
    Saved Limit Should Be    ${token}    3000.00
    [Teardown]    Disconnect From Database

TC-LIM-10 Do Not Save A Limit Above The Maximum
    [Documentation]    Verifies that the API rejects the first value above the maximum, even without the checks of the page, and that the saved limit does not change.
    ...
    ...    *Steps:* read the state and the balance (B), send the limit 3000.01, then read the state again and the card in the database.
    ...
    ...    *Expected result:* status code 422, code ``limit_above_maximum`` and message "The limit cannot be higher than 3,000.00 EUR.". The limit is still 3000.00, also in the database, and the balance is still B.
    ...
    ...    *With faults on:* passes, because F-03 affects valid limits only.
    [Tags]    TC-LIM-10    LIM-02    LIM-07    API+DB
    [Setup]    Prepare API And Database
    ${state}=    Get State With API
    ${token}=    Set Variable    ${state}[card][token]
    Should Be Equal    ${state}[limit][current]    3000.00    msg=limit.current
    ${balance}=    Set Variable    ${state}[balance]
    Limit Should Be Rejected By API    3000.01    limit_above_maximum    The limit cannot be higher than 3,000.00 EUR.
    ${state}=    Get State With API
    Should Be Equal    ${state}[limit][current]    3000.00    msg=limit.current
    Should Be Equal    ${state}[balance]    ${balance}    msg=balance
    Saved Limit Should Be    ${token}    3000.00
    [Teardown]    Disconnect From Database

TC-LIM-11 Do Not Save A Limit Below The Minimum
    [Documentation]    Verifies that the API rejects the first value below the minimum, even without the checks of the page, and that the saved limit does not change.
    ...
    ...    *Steps:* read the state and the balance (B), send the limit 499.99, then read the state again and the card in the database.
    ...
    ...    *Expected result:* status code 422, code ``limit_below_minimum`` and message "The limit cannot be lower than 500.00 EUR.". The limit is still 3000.00, also in the database, and the balance is still B.
    ...
    ...    *With faults on:* passes, because F-03 affects valid limits only.
    [Tags]    TC-LIM-11    LIM-03    LIM-07    API+DB
    [Setup]    Prepare API And Database
    ${state}=    Get State With API
    ${token}=    Set Variable    ${state}[card][token]
    Should Be Equal    ${state}[limit][current]    3000.00    msg=limit.current
    ${balance}=    Set Variable    ${state}[balance]
    Limit Should Be Rejected By API    499.99    limit_below_minimum    The limit cannot be lower than 500.00 EUR.
    ${state}=    Get State With API
    Should Be Equal    ${state}[limit][current]    3000.00    msg=limit.current
    Should Be Equal    ${state}[balance]    ${balance}    msg=balance
    Saved Limit Should Be    ${token}    3000.00
    [Teardown]    Disconnect From Database

TC-LIM-12 Do Not Save A Limit Below The Total Expenses
    [Documentation]    Verifies that the API rejects a limit 0.01 EUR below the total expenses, and that the saved limit does not change. Otherwise the balance would be negative.
    ...
    ...    *Steps:* add expenses until the total is at least 500.01 EUR, so that the minimum limit is not the reason of the error. Read the total (T) and the balance (B), send the limit T - 0.01, then read the state again and the card in the database.
    ...
    ...    *Expected result:* status code 422, code ``limit_below_total`` and message "The limit cannot be lower than the total expenses.". The limit is still 3000.00, also in the database, and the balance is still B.
    ...
    ...    *With faults on:* passes, because F-03 affects valid limits only. F-01 lowers the T returned, but T - 0.01 is still below the real total.
    [Tags]    TC-LIM-12    LIM-04    LIM-07    API+DB
    [Setup]    Prepare API And Database
    Add Expenses With API Until Total Is At Least    500.01    maximum_calls=30
    ${state}=    Get State With API
    ${token}=    Set Variable    ${state}[card][token]
    Should Be Equal    ${state}[limit][current]    3000.00    msg=limit.current
    ${balance}=    Set Variable    ${state}[balance]
    ${limit}=    Subtract Amounts    ${state}[total]    0.01
    Limit Should Be Rejected By API    ${limit}    limit_below_total    The limit cannot be lower than the total expenses.
    ${state}=    Get State With API
    Should Be Equal    ${state}[limit][current]    3000.00    msg=limit.current
    Should Be Equal    ${state}[balance]    ${balance}    msg=balance
    Saved Limit Should Be    ${token}    3000.00
    [Teardown]    Disconnect From Database

TC-LIM-14 Do Not Save A Value That Is Not A Valid Amount
    [Documentation]    Verifies that the API rejects empty values, text, too many decimals and commas, without rounding or converting them, and that the saved limit does not change.
    ...
    ...    *Steps:* read the state and the balance (B), send an empty value, ``abc``, ``1500.005`` and ``1500,00``, then read the state again and the card in the database.
    ...
    ...    *Expected result:* for each value: status code 422, code ``invalid_limit`` and message "Enter a valid amount, for example 1500.00.". The limit is still 3000.00, also in the database, and the balance is still B.
    ...
    ...    *With faults on:* passes, because F-03 affects valid limits only.
    [Tags]    TC-LIM-14    LIM-07    LIM-08    API+DB
    [Setup]    Prepare API And Database
    ${state}=    Get State With API
    ${token}=    Set Variable    ${state}[card][token]
    Should Be Equal    ${state}[limit][current]    3000.00    msg=limit.current
    ${balance}=    Set Variable    ${state}[balance]
    FOR    ${limit}    IN    ${EMPTY}    abc    1500.005    1500,00
        Limit Should Be Rejected By API    ${limit}    invalid_limit    Enter a valid amount, for example 1500.00.
    END
    ${state}=    Get State With API
    Should Be Equal    ${state}[limit][current]    3000.00    msg=limit.current
    Should Be Equal    ${state}[balance]    ${balance}    msg=balance
    Saved Limit Should Be    ${token}    3000.00
    [Teardown]    Disconnect From Database

TC-LIM-15 Save A Limit With No Decimals Or One Decimal
    [Documentation]    Verifies that amounts written without decimals or with one decimal are accepted and saved with the right value. Decimals are optional, so a check that is too strict would reject valid amounts.
    ...
    ...    *Steps:* read the state and the total (T), change the limit to 1500, then to 1600.5. Read the card in the database after each change.
    ...
    ...    *Expected result:* the API returns and the database has 1500.00 and then 1600.50. The balance is the limit minus T.
    ...
    ...    *With faults on:* fails because of F-03: the first change to 1500 is accepted but not saved.
    [Tags]    TC-LIM-15    LIM-01    LIM-06    API+DB
    [Setup]    Prepare API And Database
    ${state}=    Get State With API
    ${token}=    Set Variable    ${state}[card][token]
    ${total}=    Set Variable    ${state}[total]
    ${state}=    Change Limit With API    1500
    Should Be Equal    ${state}[limit][current]    1500.00    msg=limit.current
    ${balance}=    Subtract Amounts    1500.00    ${total}
    Should Be Equal    ${state}[balance]    ${balance}    msg=balance
    Saved Limit Should Be    ${token}    1500.00
    ${state}=    Change Limit With API    1600.5
    Should Be Equal    ${state}[limit][current]    1600.50    msg=limit.current
    ${balance}=    Subtract Amounts    1600.50    ${total}
    Should Be Equal    ${state}[balance]    ${balance}    msg=balance
    Saved Limit Should Be    ${token}    1600.50
    [Teardown]    Disconnect From Database

TC-LIM-17 Do Not Save A Change Or A Restore Of The Limit While The Card Is Blocked
    [Documentation]    Verifies that the API rejects every change and the restore of the limit on a blocked card, even without the checks of the page, and that the saved limit and the block do not change. The error is about the block also when the value is not allowed.
    ...
    ...    *Steps:* read the state and the total (T), change the limit to 1500.00, block the card with the reason "lost", send the limits 2000.00, 3000.01 and ``abc``, then restore the maximum limit. Read the state and the card in the database at the end.
    ...
    ...    *Expected result:* for each of the four requests on the blocked card: status code 409, code ``card_blocked`` and message "The card is blocked. Unblock it to change the limit.". The limit is still 1500.00 and the card is still blocked, also in the database, and the balance is 1500.00 - T.
    ...
    ...    *With faults on:* fails because of F-03: the change to 1500.00 is accepted but not saved, so the test stops before the block. F-04 would also make the next steps fail, because the card stays active.
    [Tags]    TC-LIM-17    LIM-09    API+DB
    [Setup]    Prepare API And Database
    ${state}=    Get State With API
    ${token}=    Set Variable    ${state}[card][token]
    ${total}=    Set Variable    ${state}[total]
    ${state}=    Change Limit With API    1500.00
    Should Be Equal    ${state}[limit][current]    1500.00    msg=limit.current
    Saved Limit Should Be    ${token}    1500.00
    ${state}=    Block Card With API    lost
    Should Be Equal    ${state}[card][status]    blocked    msg=card.status
    Saved Card Status Should Be    ${token}    blocked
    Request Should Be Rejected Because The Card Is Blocked    /limit    limit=2000.00
    Request Should Be Rejected Because The Card Is Blocked    /limit    limit=3000.01
    Request Should Be Rejected Because The Card Is Blocked    /limit    limit=abc
    Request Should Be Rejected Because The Card Is Blocked    /restore-limit
    ${state}=    Get State With API
    Should Be Equal    ${state}[limit][current]    1500.00    msg=limit.current
    ${balance}=    Subtract Amounts    1500.00    ${total}
    Should Be Equal    ${state}[balance]    ${balance}    msg=balance
    Should Be Equal    ${state}[card][status]    blocked    msg=card.status
    Saved Limit Should Be    ${token}    1500.00
    Saved Card Status Should Be    ${token}    blocked
    [Teardown]    Disconnect From Database

*** Keywords ***
Prepare API And Database
    [Documentation]    Setup of the API+DB tests: connects to the database and opens an API session with the test data.
    ...
    ...    Turns the faults on if ``FAULTS`` is ``True``, after the data is ready. Close the connection in the teardown of the test.
    Open Database Connection
    Open API Session With Test Data
    IF    ${FAULTS}    Turn API Faults On

Prepare API And Database With Total Above The Minimum Limit
    [Documentation]    Setup of TC-LIM-08: like `Prepare API And Database`, but it also adds expenses until the total is at least 500.01 EUR.
    ...
    ...    Sets two variables for the test, before the faults are turned on: ``CARD_TOKEN``, the token of the card, and ``REAL_TOTAL``,
    ...    the real total expenses. With the faults on, the total returned by the API would be wrong (F-01).
    Open Database Connection
    Open API Session With Test Data
    ${state}=    Add Expenses With API Until Total Is At Least    500.01    maximum_calls=30
    VAR    ${CARD_TOKEN}    ${state}[card][token]    scope=TEST
    VAR    ${REAL_TOTAL}    ${state}[total]    scope=TEST
    IF    ${FAULTS}    Turn API Faults On

Subtract Amounts
    [Documentation]    Returns ``amount`` minus ``subtracted``, as plain text with two decimals, for example ``1094.85``.
    ...
    ...    Both arguments are plain text without thousands separators. Uses decimal numbers, to avoid rounding errors.
    ...    It is here, and not in ``libraries``, because the tests of both levels use it.
    [Arguments]    ${amount}    ${subtracted}
    ${result}=    Evaluate    format(decimal.Decimal($amount) - decimal.Decimal($subtracted), '.2f')    modules=decimal
    RETURN    ${result}

Value Should Be Rejected On Page As Not Valid
    [Documentation]    Used by TC-LIM-13: submits a value that is not a valid amount, then checks the error message and that the limit and the balance are the same.
    ...
    ...    ``value`` is the text to submit, also empty. ``balance`` is the balance read before, for example ``2594.85``.
    ...
    ...    The current limit must be 3,000.00 EUR and no limit error must be visible, otherwise an old message could be read.
    [Arguments]    ${value}    ${balance}
    Open Card Management
    Change Limit On Page    ${value}
    Limit Error On Page Should Be    Enter a valid amount, for example 1500.00.
    Amount On Page Should Be    current-limit    3000.00
    Amount On Page Should Be    balance    ${balance}

Reload And Check That No Limit Error Is Shown
    [Documentation]    Used by TC-LIM-13: reloads the page, waits until the data is loaded and checks that no limit error is shown.
    ...
    ...    The current limit must be 3,000.00 EUR.
    Reload
    Amount On Page Should Be    current-limit    3000.00
    Limit Error On Page Should Be    ${EMPTY}

Limit Controls On Page Should Be
    [Documentation]    Used by TC-LIM-16: checks that the field for the new limit, the button that changes it and the button that restores the maximum are all enabled or all disabled. Waits until it is true.
    ...
    ...    ``state`` is ``enabled`` or ``disabled``.
    ...
    ...    The "Card management" tab must be open. First check something that changed because of the last action.
    [Arguments]    ${state}
    FOR    ${control}    IN    limit-input    limit-save    limit-restore
        Get Element States    [data-testid=${control}]    contains    ${state}
        ...    message=${control} on the page is {value}, expected {expected}
    END

Limit Should Be Locked On Page
    [Documentation]    Used by TC-LIM-16: checks that the page shows a blocked card, whose limit cannot be changed or restored. Waits until it is true.
    ...
    ...    Checks the card status, the disabled field and buttons, the reason shown, the current limit and the balance.
    ...
    ...    ``limit`` and ``balance`` are the expected amounts as plain text, for example ``1500.00``.
    ...
    ...    The "Card management" tab must be open.
    [Arguments]    ${limit}    ${balance}
    Card Status On Page Should Be    Blocked
    Limit Controls On Page Should Be    disabled
    # The text is always in the page, hidden while the card is active: so its visibility is checked too
    Get Element States    [data-testid=limit-blocked]    contains    visible
    ...    message=the reason on the page is {value}, expected {expected}
    Get Text    [data-testid=limit-blocked]    ==    The card is blocked. Unblock it to change the limit.
    ...    message=the reason on the page is {value}, expected {expected}
    Amount On Page Should Be    current-limit    ${limit}
    Amount On Page Should Be    balance    ${balance}

Request Should Be Rejected Because The Card Is Blocked
    [Documentation]    Used by TC-LIM-17: sends a POST request and checks the status code 409, the schema ``Error``, the code ``card_blocked`` and the exact message.
    ...
    ...    ``path`` is the endpoint, ``/limit`` or ``/restore-limit``. ``data`` is the body, as named arguments sent as text,
    ...    for example ``limit=2000.00``. Without them, the body is an empty JSON object.
    ...
    ...    The session ``api`` must be open and the card must be blocked.
    [Arguments]    ${path}    &{data}
    ${response}=    POST On Session    api    ${path}    json=${data}    expected_status=409
    Response Should Match Schema    ${response}    Error
    Should Be Equal    ${response.json()}[error][code]    card_blocked    msg=error.code
    Should Be Equal    ${response.json()}[error][message]    The card is blocked. Unblock it to change the limit.    msg=error.message
