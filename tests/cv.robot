*** Settings ***
Documentation     UI tests for the home page.
Library           Browser
Suite Setup       Open The Home Page
Suite Teardown    Close Browser

*** Variables ***
${BASE_URL}    http://localhost:8000

*** Test Cases ***
The Home Page Shows The Four Chapters Of The Path
    [Documentation]    Checks that all 4 chapters are shown, from the most recent.
    Get Element Count    [data-testid=chapter]    ==    4
    Get Text    [data-testid=chapter] >> nth=0    contains    Fincons
    Get Text    [data-testid=chapter] >> nth=3    contains    Siemens

The Home Page Links The CV, The Demo, The Test Runs And The Photos
    [Documentation]    Checks the address of the main links. The PDF is not opened, because it is not in the repository.
    Get Attribute    [data-testid=download]    href    ==    cv/MASSIMO_SANTO_Resume2026.pdf
    Get Attribute    [data-testid=demo]    href    ==    sut/index.html
    Get Attribute    [data-testid=runs]    href    ==    runs/index.html
    Get Attribute    [data-testid=photo]    href    ==    photo/index.html

The Home Page Opens In English And Can Be Read In Italian
    [Documentation]    Checks the default language and the language buttons.
    Get Text    [data-testid=lead]    ==    Passion and persistence, one test at a time
    Click       button >> text="IT"
    Get Text    [data-testid=lead]    ==    Passione e tenacia, un test alla volta

*** Keywords ***
Open The Home Page
    [Documentation]    Opens the home page in a new browser.
    New Browser    chromium    headless=True
    New Page       ${BASE_URL}/index.html
