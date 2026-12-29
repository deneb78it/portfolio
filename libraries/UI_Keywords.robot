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
    New Browser    chromium    headless=True
    New Page    ${SUT_URL}
    Get Element Count    [data-testid=expense]    ==    5
    IF    ${FAULTS}    Turn Faults On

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
