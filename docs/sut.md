# System Under Test (SUT) Specification

This document specifies the demo application used as the System Under Test in the portfolio.

**Status:** approved on 2026-12-27. LIM-09 changed, approved on 2026-12-31.

## 1. Purpose

**Audience:** recruiters, colleagues and managers.

**Goals**

- Demonstrate test automation on a realistic application.
- Show that the tests detect real defects, by inserting faults on demand.
- Convey order, precision and clarity.

## 2. Theme

A simplified web application for managing a payment card and its monthly expenses.
Digital payments are the author's current professional field.

## 3. Definitions

| Term | Meaning |
|---|---|
| Expense | A card payment made in the current month |
| Total expenses | The sum of all expenses, in EUR |
| Maximum limit | The highest monthly limit allowed: 3,000.00 EUR |
| Minimum limit | The lowest monthly limit allowed: 500.00 EUR |
| Current limit | The limit in force, set by the user between the minimum and the maximum |
| Balance | Current limit minus total expenses |
| Fault | A defect inserted intentionally, on demand |

## 4. Functional requirements

The application has two tabs: **Expenses** and **Card management**.

### 4.1 Expenses overview (EXP)

- **EXP-01** The page shows the expenses of the current month only.
- **EXP-02** At least one expense is always present, even at the very start of the month.
- **EXP-03** The page shows the current limit, the total expenses and the balance.
- **EXP-04** The total equals the sum of the "Value in EUR" column across all pages, regardless of filters.
- **EXP-05** The total never exceeds the current limit, so the balance is never negative.

### 4.2 Expenses table (TAB)

- **TAB-01** The columns are: merchant, date, amount, currency, value in EUR.
- **TAB-02** Each page shows at most 10 expenses.
- **TAB-03** The user can move between pages. Previous and Next are disabled on the first and last page.
- **TAB-04** The user can sort by any column, in ascending or descending order.
- **TAB-05** The default order is by date, most recent first.
- **TAB-06** The user can filter by merchant (text), currency and date range.
- **TAB-07** If no expense matches the filters, the table shows "No expenses found".

### 4.3 Expense generation (GEN)

- **GEN-01** A button adds 5 random expenses each time it is pressed.
- **GEN-02** Each expense is worth between 5.00 and 150.00 EUR and never more than the balance.
- **GEN-03** If the balance falls below 5.00 EUR, generation stops, even if fewer than 5 expenses were added.
- **GEN-04** The button is disabled when the balance is below 5.00 EUR, and the reason is shown.
- **GEN-05** The button is disabled while the card is blocked.

### 4.4 Monthly limit (LIM)

- **LIM-01** The user can change the current limit.
- **LIM-02** A limit above the maximum is rejected with an error message.
- **LIM-03** A limit below the minimum is rejected with an error message.
- **LIM-04** A limit below the total expenses is rejected with an error message.
- **LIM-05** The user can restore the maximum limit.
- **LIM-06** After every change or restore, the current limit and the balance are updated.
- **LIM-07** After a rejected change, the current limit and the balance stay the same.
- **LIM-08** A value that is not a valid amount is rejected with an error message. A valid amount has only digits, with a point and one or two decimals if needed. Empty values, text, commas and more than two decimals are not valid.
- **LIM-09** While the card is blocked, the limit cannot be changed or restored. The field and the buttons are disabled, and the page shows the reason, with the text of the "Card blocked" error below. The API rejects the request too, whatever the value, and the limit stays the same.

The limit is changed and restored in the "Card management" tab, without a confirmation window. The error messages are:

| Case | API error code | Message |
|---|---|---|
| Above the maximum | `limit_above_maximum` | The limit cannot be higher than 3,000.00 EUR. |
| Below the minimum | `limit_below_minimum` | The limit cannot be lower than 500.00 EUR. |
| Below the total expenses | `limit_below_total` | The limit cannot be lower than the total expenses. |
| Not a valid amount | `invalid_limit` | Enter a valid amount, for example 1500.00. |
| Card blocked | `card_blocked` | The card is blocked. Unblock it to change the limit. |

### 4.5 Card block (CRD)

- **CRD-01** The page always shows the card status: Active or Blocked.
- **CRD-02** To block the card, the user must select a reason: stolen, damaged or lost.
- **CRD-03** A blocked card cannot be blocked again: the block action is not available.
- **CRD-04** To unblock the card, the user must enter a reason.
- **CRD-05** Any blocked card can be unblocked, whatever the block reason. This is a simplification for the demo.

### 4.6 Reset (RST)

- **RST-01** A button restores the initial data, the maximum limit and the active card, and disables fault insertion.
- **RST-02** The user must confirm before the reset.

### 4.7 Access

- There is no login and there is only one type of user.

## 5. Fault insertion

### 5.1 Behaviour (FLT)

- **FLT-01** Fault insertion is off by default. One button turns all the faults on or off.
- **FLT-02** When it is turned on, a pop-up shows: "A fault has been intentionally inserted. The related tests will fail."
- **FLT-03** The user must close the pop-up to continue.
- **FLT-04** While it is on, a bug icon and a different page colour stay visible.
- **FLT-05** When it is turned off, the icon and the colour return to normal and all features work correctly.
- **FLT-06** Faulty features give no further warning: finding the defect is the job of the tests.

### 5.2 Fault catalogue

| ID | Area | Defect | Requirements violated | Also affected |
|---|---|---|---|---|
| F-01 | Overview | The total leaves out the most recent expense, so the balance is wrong too | EXP-04 | – |
| F-02 | Table | Sorting by date ignores the direction: the most recent expense is always first | TAB-04 | – |
| F-03 | Limit | The user confirms a valid new limit, but it does not change | LIM-01, LIM-06 | LIM-05, LIM-09, RST-01 |
| F-04 | Card | The user confirms the block, but the card stays active | CRD-02 | CRD-01, CRD-03, CRD-04, CRD-05, GEN-05, LIM-09, RST-01 |

"Also affected" lists requirements that are implemented correctly, but whose tests need a step that the fault breaks. For example, with F-04 the card is never blocked, so unblocking cannot be tested.

With faults on, only the tests related to the requirements in the last two columns are expected to fail.

## 6. Data

- **DAT-01** No real data is ever used or shown.
- **DAT-02** Personal names are clearly fake.
- **DAT-03** Full card numbers (PANs) are never stored or shown. The card is identified by a token, and the page shows a masked number, e.g. `**** **** **** 1234`.
- **DAT-04** The initial data is one active card, the maximum limit and 5 expenses.
- **DAT-05** Expenses are dated between the start of the current month and now, in the Europe/Rome time zone.
- **DAT-06** Exchange rates are fixed sample values, not live rates.
- **DAT-07** Tests can set the random seed and the current date, so that results are repeatable.
- **DAT-08** Each visitor and each test run works on separate data.

## 7. Tests and results

### 7.1 Test scope

- UI tests with Robot Framework and playwright library.
- API tests that compare the API responses with the data in the SQL database.
- Main UI topics: dynamic elements, tables, modals and notifications, dates.

### 7.2 Running the tests (RUN)

- **RUN-01** Visitors can start the full test suite with one click, with or without fault insertion. Every run executes all the tests.
- **RUN-02** The chosen mode is passed to the runner when the run starts. It does not depend on the state of the visitor's page.
- **RUN-03** Visitors can follow the logs in real time.
- **RUN-04** When the run ends, visitors can open the Robot Framework report, which covers all the tests.
- **RUN-05** A link opens the GitHub Actions page.
- **RUN-06** Only one run of the suite can be in progress at a time. If a visitor starts another, they see the run in progress. There is a limit on how often runs can be started.
- **RUN-07** Results of runs with faults are labelled "Failures expected".

### 7.3 Architecture (ARC)

- **ARC-01** The front end uses plain HTML, CSS and JavaScript. The API is written in PHP and the database is MySQL.
- **ARC-02** The public demo runs on Aruba, which provides PHP and MySQL.
- **ARC-03** The test suite runs on a GitHub-hosted runner, against a copy of the same application and a temporary MySQL database started on the runner.
- **ARC-04** A PHP script on Aruba starts the GitHub Actions workflow. The GitHub token stays only on the server, never in the repository or in the page.
- **ARC-05** During the run, a Robot Framework listener sends each step to a protected PHP endpoint, and the page displays it.
- **ARC-06** At the end of the run, the report is published on Aruba.

## 8. Look and feel

- Same visual style as the portfolio site.
- Clean layout inspired by online banking sites, without copying the brand or design of any of them.
- English only in the first version.

## 9. Out of scope for the first version

- Updating personal data.
- Adding new cards.
- Months other than the current one.

## 10. Open questions

1. Should this document be public in the repository?

## Appendix A. Related documents

| Document | Content | Relation with this one |
|---|---|---|
| [`test-runs.md`](test-runs.md) | The page with the results, the runs in real time and their start | Details sections 7.2 and 7.3 |
| [`tests/limit/strategy.md`](tests/limit/strategy.md) | Test strategy and test cases for the monthly limit | Covers section 4.4 |
| [`photo.md`](photo.md) | The photo gallery of the portfolio | Separate part of the site, not under test |
