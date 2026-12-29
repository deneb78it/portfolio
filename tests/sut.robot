*** Settings ***
Documentation     UI tests for the card demo.
...
...               Each test is tagged with the requirements it verifies, described in ``docs/sut.md``.
...               With fault insertion on (``-v FAULTS:True``), the tests related to the faults are expected to fail.
Resource          ../libraries/UI_Keywords.robot
Suite Setup       Open The Card Demo
Suite Teardown    Close Browser

*** Test Cases ***
Total Equals The Sum Of All Expenses
    [Documentation]    Checks that the total shown in the summary equals the sum of the "Value in EUR" column across all the pages.
    ...
    ...    *Steps:* start from the 5 initial expenses, add 10 more to fill two pages, then sum the values of both pages.
    ...
    ...    *Expected result:* the total equals the sum.
    ...
    ...    *With faults on:* fails because of F-01, which leaves the most recent expense out of the total.
    [Tags]    EXP-04
    Add Five Expenses    10
    Add Five Expenses    15
    ${sum}=    Sum Expenses On All Pages
    Get Text    [data-testid=total]    ==    ${sum} EUR
