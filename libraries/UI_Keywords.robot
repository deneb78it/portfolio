*** Settings ***
Documentation     Keywords for the UI tests of the card demo, based on the Browser library.
...
...               Elements are located by their ``data-testid`` attribute, so that changes
...               to the text or the style of the page do not break the tests.
...
...               Variables that can be set from the command line:
...               - ``SUT_URL``: address of the application under test.
...               - ``FAULTS``: ``True`` runs the tests with fault insertion on.
Library           Browser    run_on_failure=Take Screenshot \ EMBED    # inside the log, not in a separate file

*** Variables ***
${SUT_URL}    http://localhost:8080/sut/
${FAULTS}     False    # True: run with fault insertion on (failures expected)

*** Keywords ***
Open The Card Demo
    [Documentation]    Opens the application in a new browser, with a new session and so with its own data (DAT-08).
    ...
    ...    Checks that the 5 initial expenses are shown (DAT-04). Turns the faults on if ``FAULTS`` is ``True``.
    Open The Page In A New Session
    IF    ${FAULTS}    Turn Faults On

Open The Card Demo With Test Data
    [Documentation]    Opens the application in a new session, with the same initial data at every run (DAT-07).
    ...
    ...    The data is prepared with ``POST /reset``, sent by the page itself, so on the same session: the page cannot set
    ...    the random seed. This is preparation, not a test step. The API must be in test mode.
    ...
    ...    Then checks the initial data on the page: active card, limit 3,000.00 EUR, 5 expenses, total 405.15 EUR.
    ...    Turns the faults on if ``FAULTS`` is ``True``, after the reset, because the reset turns them off.
    Open The Page In A New Session
    ${body}=    Create Dictionary    seed=${7}    now=2026-12-15 12:00:00
    ${response}=    Http    api/index.php/reset    method=POST    body=${body}
    Should Be Equal As Integers    ${response.status}    200    msg=The test data was not prepared
    Reload
    Get Element Count    [data-testid=expense]    ==    5
    Amount On Page Should Be    current-limit    3000.00
    Amount On Page Should Be    total    405.15
    Card Status On Page Should Be    Active
    IF    ${FAULTS}    Turn Faults On

Open The Page In A New Session
    [Documentation]    Opens the application in a new browser context, so with new cookies and a new card (DAT-08).
    ...
    ...    Checks that the 5 initial expenses are shown (DAT-04). The browser is started only if it is not already open.
    ...    The Browser library closes the context at the end of the test, and the browser at the end of the run.
    New Browser    chromium    headless=True
    New Context
    New Page    ${SUT_URL}
    Get Element Count    [data-testid=expense]    ==    5

Turn Faults On
    [Documentation]    Turns fault insertion on, closes the pop-up and checks that the bug icon is visible (FLT-02, FLT-03, FLT-04).
    Click    [data-testid=fault-toggle]
    Click    [data-testid=fault-dialog-close]
    Get Element States    [data-testid=fault-icon]    contains    visible

Add Five Expenses
    [Documentation]    Adds 5 random expenses and waits until the table is updated.
    ...
    ...    ``expected_count`` is the number of expenses expected after the addition. It is used to check
    ...    the number of pages and the rows on the first page, at most 10 (TAB-02).
    ...
    ...    The first page must be open, with no filters.
    [Arguments]    ${expected_count}
    ${pages}=    Evaluate    -(-${expected_count} // 10)
    Click    [data-testid=generate]
    Get Text    [data-testid=page]    ==    Page 1 of ${pages}
    ${rows}=    Evaluate    min(${expected_count}, 10)
    Get Element Count    [data-testid=expense]    ==    ${rows}

Sum Expenses On All Pages
    [Documentation]    Returns the sum of the "Value in EUR" column across all the pages, formatted as on the page, e.g. ``1,234.50``.
    ...
    ...    The first page must be open. At the end, the last page is open.
    ...    The sum uses decimal numbers, to avoid rounding errors.
    ${page_text}=    Get Text    [data-testid=page]
    ${pages}=    Evaluate    int($page_text.split()[-1])
    VAR    @{values}
    FOR    ${page}    IN RANGE    1    ${pages + 1}
        Get Text    [data-testid=page]    ==    Page ${page} of ${pages}
        ${cells}=    Get Elements    [data-testid=expense] >> td:nth-child(5)
        FOR    ${cell}    IN    @{cells}
            ${value}=    Get Text    ${cell}
            VAR    @{values}    @{values}    ${value}
        END
        IF    ${page} < ${pages}    Click    [data-testid=next]
    END
    ${sum}=    Evaluate    format(sum(decimal.Decimal(v.replace(',', '')) for v in $values), ',.2f')    modules=decimal
    RETURN    ${sum}

Open Card Management
    [Documentation]    Opens the "Card management" tab and checks that the field for the new limit is visible.
    ...
    ...    The application must be open. After a reload the page shows the "Expenses" tab again, so this keyword is needed again.
    Click    id=tab-card
    Get Element States    [data-testid=limit-input]    contains    visible

Change Limit On Page
    [Documentation]    Writes a new monthly limit and submits it. Does not check the result.
    ...
    ...    ``limit`` is the text to write, for example ``1500.00``. It can be empty or not valid.
    ...
    ...    The "Card management" tab must be open.
    [Arguments]    ${limit}
    Fill Text    [data-testid=limit-input]    ${limit}
    Click    [data-testid=limit-save]

Restore Maximum Limit On Page
    [Documentation]    Presses the button that restores the maximum limit. Does not check the result.
    ...
    ...    The "Card management" tab must be open.
    Click    [data-testid=limit-restore]

Block Card On Page
    [Documentation]    Selects a reason and blocks the card. Does not check the result.
    ...
    ...    ``reason`` is ``stolen``, ``damaged`` or ``lost``.
    ...
    ...    The "Card management" tab must be open and the card must be active.
    [Arguments]    ${reason}
    Select Options By    [data-testid=block-reason]    value    ${reason}
    Click    [data-testid=block]

Read Amount On Page
    [Documentation]    Returns an amount of the summary as plain text with two decimals: ``1,234.50 EUR`` becomes ``1234.50``.
    ...
    ...    ``name`` is the ``data-testid`` of the amount: ``current-limit``, ``total`` or ``balance``.
    ...
    ...    The amount must be already loaded and up to date: this keyword does not wait for a change.
    [Arguments]    ${name}
    ${text}=    Get Text    [data-testid=${name}]
    ${amount}=    Evaluate    $text.removesuffix(' EUR').replace(',', '')
    RETURN    ${amount}

Amount On Page Should Be
    [Documentation]    Checks an amount of the summary, in the format of the page. Waits until it is right, without reloading the page.
    ...
    ...    ``name`` is the ``data-testid`` of the amount: ``current-limit``, ``total`` or ``balance``.
    ...    ``amount`` is the expected value as plain text: ``1500.00`` is compared with ``1,500.00 EUR``.
    [Arguments]    ${name}    ${amount}
    ${expected}=    Evaluate    format(decimal.Decimal($amount), ',.2f') + ' EUR'    modules=decimal
    Get Text    [data-testid=${name}]    ==    ${expected}
    ...    message=${name} on the page is {value}, expected {expected}

Card Status On Page Should Be
    [Documentation]    Checks the card status in the summary. Waits until it is right.
    ...
    ...    ``status`` is ``Active`` or ``Blocked``.
    [Arguments]    ${status}
    Get Text    [data-testid=card-status]    ==    ${status}
    ...    message=card status on the page is {value}, expected {expected}

Limit Error On Page Should Be
    [Documentation]    Checks the exact error message of the monthly limit. Waits until it is right.
    ...
    ...    ``message`` is the whole message, or ``${EMPTY}`` if no error must be shown.
    ...    For an empty message, first check something that changed because of the last action.
    [Arguments]    ${message}
    Get Text    [data-testid=limit-error]    ==    ${message}
    ...    message=limit error on the page is {value}, expected {expected}

Add Expenses On Page Until Total Is At Least
    [Documentation]    Presses the button that adds 5 expenses until the total shown reaches a value. Fails if it is never reached.
    ...
    ...    ``minimum`` is the total to reach, for example ``500.01``. ``maximum_presses`` is the highest number of presses.
    ...
    ...    The "Expenses" tab must be open. The button is disabled while the request is in progress: when it is enabled again,
    ...    the total is up to date.
    [Arguments]    ${minimum}    ${maximum_presses}=30
    FOR    ${press}    IN RANGE    ${maximum_presses}
        ${total}=    Read Amount On Page    total
        IF    ${total} >= ${minimum}    RETURN
        Click    [data-testid=generate]
        Get Element States    [data-testid=generate]    contains    enabled
    END
    ${total}=    Read Amount On Page    total
    Should Be True    ${total} >= ${minimum}    msg=The total is ${total} after ${maximum_presses} presses, expected at least ${minimum}
