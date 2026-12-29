*** Settings ***
Documentation     UI tests for the CV page.
Library           Browser
Suite Setup       Open The CV
Suite Teardown    Close Browser

*** Variables ***
${BASE_URL}    http://localhost:8000

*** Test Cases ***
The CV Shows All The Jobs
    [Documentation]    Checks that all 5 jobs are shown when no filter is active.
    Get Element Count    [data-testid=job]    ==    5

The Robot Framework Filter Shows One Job
    [Documentation]    Checks that the filter shows only the jobs with the selected tag, then removes it.
    Click    button >> text="Robot Framework"
    Get Element Count    [data-testid=job]    ==    1
    Click    button >> text="All"

The CV Opens In English And Can Be Read In Italian
    [Documentation]    Checks the default language and the language buttons.
    Get Text    [data-testid=count]    ==    5 roles
    Click       button >> text="IT"
    Get Text    [data-testid=count]    ==    5 esperienze

*** Keywords ***
Open The CV
    [Documentation]    Opens the CV page in a new browser.
    New Browser    chromium    headless=True
    New Page       ${BASE_URL}/index.html
