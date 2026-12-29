*** Settings ***
Documentation     UI tests for the card demo. Requirement IDs refer to docs/sut.md.
Library           Browser
Suite Setup       Open The Card Demo
Suite Teardown    Close Browser

*** Variables ***
${SUT_URL}    http://localhost:8080/sut/
${FAULTS}     False    # True: run with fault insertion on (failures expected)

*** Test Cases ***
Total Equals The Sum Of All Expenses
    [Documentation]    More than one page of expenses, so that the sum covers all the pages.
    [Tags]    EXP-04
    Add Five Expenses    10
    Add Five Expenses    15
    ${sum}=    Sum Expenses On All Pages
    Get Text    [data-testid=total]    ==    ${sum} EUR

*** Keywords ***
Open The Card Demo
    New Browser    chromium    headless=True
    New Page    ${SUT_URL}
    Get Element Count    [data-testid=expense]    ==    5
    IF    ${FAULTS}    Turn Faults On

Turn Faults On
    Click    [data-testid=fault-toggle]
    Click    [data-testid=fault-dialog-close]
    Get Element States    [data-testid=fault-icon]    contains    visible

Add Five Expenses
    [Arguments]    ${expected_count}
    ${pages}=    Evaluate    -(-${expected_count} // 10)
    Click    [data-testid=generate]
    Get Text    [data-testid=page]    ==    Page 1 of ${pages}
    ${rows}=    Evaluate    min(${expected_count}, 10)
    Get Element Count    [data-testid=expense]    ==    ${rows}

Sum Expenses On All Pages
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
