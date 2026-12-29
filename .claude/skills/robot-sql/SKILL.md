---
name: robot-sql
description: How to read and check the MySQL database in this project with Robot Framework and DatabaseLibrary. Use it when a test step verifies saved data.
---

# Database checks with DatabaseLibrary

The library is `DatabaseLibrary` (robotframework-databaselibrary) with the `pymysql` driver. The tables are in `sut/db/schema.sql`: read it before you write a query, and do not guess columns.

## Check a keyword before you use it

```bash
.venv/bin/python -m robot.libdoc DatabaseLibrary list
.venv/bin/python -m robot.libdoc DatabaseLibrary show "Check Query Result"
.venv/bin/python -m robot.libdoc libraries/SQL_Keywords.robot list
```

## Conventions

- Connect once with `Open Database Connection` from `libraries/SQL_Keywords.robot`, and close with `Disconnect From Database`.
- **Read only.** Never insert, update or delete: data is changed only through the UI or the API.
- Only the local database and the one on the GitHub runner. Never the public site.
- Find the card with `Get Card From Database` and the token in the field `card.token` of the API state. Never read rows that belong to other sessions.
- Pass values with `parameters=` and `%s`. Do not build a query by joining strings.
- `DECIMAL` columns are returned as `Decimal`: compare them with `Should Be Equal As Strings` and two decimals, or with `Should Be Equal As Numbers`.

```robotframework
${state}=    Open API Session
${card}=    Get Card From Database    ${state}[card][token]
Should Be Equal As Strings    ${card}[current_limit]    3000.00
```
