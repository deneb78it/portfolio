*** Settings ***
Library           Browser
Suite Setup       Apri il CV
Suite Teardown    Close Browser

*** Variables ***
${BASE_URL}    http://localhost:8000

*** Test Cases ***
Il CV mostra tutte le esperienze
    Get Element Count    [data-testid=esperienza]    ==    5

Il filtro Robot Framework mostra una sola esperienza
    Click    button >> text="Robot Framework"
    Get Element Count    [data-testid=esperienza]    ==    1
    Click    button >> text="Tutte"

La versione inglese traduce il conteggio
    Click       button >> text="EN"
    Get Text    [data-testid=conta]    ==    5 roles

*** Keywords ***
Apri il CV
    New Browser    chromium    headless=True
    New Page       ${BASE_URL}/index.html
