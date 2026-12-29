*** Settings ***
Documentation     Keywords that read the database of the card demo, based on DatabaseLibrary.
...
...               The structure of the tables is in ``sut/db/schema.sql``. The tests only read the database: they never change it.
...               The default values are those of the local Docker environment, used on the GitHub runner too.
Library           DatabaseLibrary

*** Variables ***
${DB_HOST}        127.0.0.1
${DB_PORT}        3307
${DB_NAME}        sut
${DB_USER}        sut
${DB_PASSWORD}    sut-local

*** Keywords ***
Open Database Connection
    [Documentation]    Connects to the database. Every query then reads the latest saved data.
    Connect To Database    pymysql    db_name=${DB_NAME}    db_user=${DB_USER}    db_password=${DB_PASSWORD}
    ...    db_host=${DB_HOST}    db_port=${DB_PORT}
    Set Auto Commit    ${True}

Get Card From Database
    [Documentation]    Returns the row of the table ``cards`` with the given token, as a dictionary.
    ...
    ...    The token is in the field ``card.token`` of the API state.
    [Arguments]    ${token}
    ${parameters}=    Create List    ${token}
    ${rows}=    Query    SELECT * FROM cards WHERE token = %s    return_dict=True    parameters=${parameters}
    Length Should Be    ${rows}    1    msg=The card is not in the database
    RETURN    ${rows}[0]
