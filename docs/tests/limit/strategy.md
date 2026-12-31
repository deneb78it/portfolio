# Test Strategy: Monthly limit

**Specification:** `docs/sut.md`, LIM-01 to LIM-09
**Date:** 2026-12-31
**Test specification for automation:** `spec.json`

## 1. How the feature works

The card has a monthly limit, called the current limit. It is the most the user can spend in the month.
In the "Card management" tab the user can change it to any value between the minimum limit (500.00 EUR) and the maximum limit (3,000.00 EUR). There is no confirmation window.
The new limit cannot be lower than the total expenses of the month, so the balance is never negative.
The balance is the current limit minus the total expenses.
The new limit must be a valid amount: only digits, with a point and one or two decimals if needed.
The user can also restore the maximum limit.
After every change or restore, the page shows the new current limit and the new balance.
If the new limit is not allowed, the user sees an error message that gives the reason, and the current limit and the balance stay the same.
While the card is blocked, the limit cannot be changed or restored: the field and the buttons are disabled, and the reason is shown. The API rejects the request too, whatever the value, and the limit stays the same.
At the start, the card is active, has the maximum limit and has 5 expenses.

## 2. Elements under test

### Web pages

| Page | Elements involved | Used for |
|---|---|---|
| Card demo, "Card management" tab | New limit, change of the limit, restore of the maximum limit, error message | Changing and restoring the limit, and verifying the exact error message when a limit is rejected |
| Card demo, "Card management" tab | Block reason, block of the card, card status, state of the limit field and of the change and restore buttons (enabled or disabled), reason why they are disabled | Verifying that the limit cannot be changed or restored while the card is blocked |
| Card demo, overview | Current limit, total expenses, balance | Values before and after each change, restore or rejection |
| Card demo, "Expenses" tab | Button that adds 5 random expenses | Test data only: raising the total expenses above the minimum limit |

### API

| Endpoint | Purpose | Responses to verify |
|---|---|---|
| `POST /limit` | Changes the monthly limit | 200 with schema `State`; 422 with schema `Error`, exact code and message; 409 with schema `Error`, exact code and message, while the card is blocked |
| `POST /restore-limit` | Restores the maximum limit | 200 with schema `State`; 409 with schema `Error`, exact code and message, while the card is blocked |
| `GET /state` | Reads the current limit, the total and the balance | 200 with schema `State` |
| `POST /block` | Blocks the card before trying to change and restore the limit | 200 with schema `State` |
| `POST /generate` | Test data only: adds expenses | 200 with schema `State` plus `added`, when it is a test step |
| `POST /reset` | Test data only: repeatable initial data | None: preparation, not under test |
| `POST /fault` | Test data only: turns the faults on | None: preparation, not under test |

### Database tables

| Table | Columns | Used for |
|---|---|---|
| `cards` | `token`, `current_limit`, `status` | Finding the card of the test by its token, verifying the limit that was saved and that the card is blocked |

The balance is not stored in the database, so it is verified on the page and in the API responses only.

## 3. Scope

- **Included:** change of the limit, both limits of the range, a limit equal to and just below the total expenses, valid and invalid formats of the amount, restore of the maximum limit, exact error messages and codes, state after a rejected change, rejection of the change and of the restore while the card is blocked.
- **Not included:**
  - Effect of the limit on the generation of expenses: it belongs to the area GEN.
  - Correctness of the total expenses: it belongs to EXP-04.
  - Rules for blocking and unblocking the card: they belong to the area CRD. Here the block only prepares the state in which the limit cannot be changed.
  - Change of the limit after the card is unblocked: it needs the unblock, which belongs to the area CRD.

## 4. Risks

| Risk | Impact | Covered by |
|---|---|---|
| A valid limit is submitted but not saved | High: the user believes a limit is in force, but it is not | TC-LIM-01, TC-LIM-06, TC-LIM-07, TC-LIM-08, TC-LIM-15 |
| A limit outside the range is accepted | High: the main rule of the feature is broken | TC-LIM-03, TC-LIM-04, TC-LIM-10, TC-LIM-11 |
| A limit below the total expenses is accepted, so the balance becomes negative | High: the card shows an impossible state | TC-LIM-05, TC-LIM-12 |
| A value exactly on a boundary is rejected | Medium: the user cannot set a limit that is allowed | TC-LIM-06, TC-LIM-07, TC-LIM-08 |
| The limit is updated but the balance is not | Medium: the page shows inconsistent amounts | TC-LIM-01, TC-LIM-02, TC-LIM-06, TC-LIM-07, TC-LIM-08, TC-LIM-09, TC-LIM-15 |
| An invalid amount is rounded or converted instead of rejected | Medium: a limit is saved that the user did not write | TC-LIM-13, TC-LIM-14 |
| A valid amount without two decimals is rejected or saved with a wrong value | Low: the user can write it with two decimals | TC-LIM-15 |
| The change is rejected with a wrong reason or without a reason | Medium: the user does not know what to correct | TC-LIM-03, TC-LIM-04, TC-LIM-05, TC-LIM-10, TC-LIM-11, TC-LIM-12, TC-LIM-13, TC-LIM-14, TC-LIM-16, TC-LIM-17 |
| The maximum limit is not restored | Medium: the user can still set it by hand | TC-LIM-02, TC-LIM-09 |
| The limit is changed or restored while the card is blocked, or the attempt unblocks the card | Medium: the limit of a blocked card must stay the same, and the card must stay blocked | TC-LIM-16, TC-LIM-17 |

## 5. Approach

**Levels.** UI tests and API+DB tests are separate. Every test case has one of two levels:

- **UI:** the steps use the web page only. They verify what the user sees: amounts, updates and error messages.
- **API+DB:** the steps call the API, then read the database to verify what was saved. They cover the exact boundaries, the status codes, the error codes and the response schemas.

No test case mixes UI steps with API or database steps. In this way a failure points to one side: if a UI test fails and the matching API+DB test passes, the defect is in the page. UI tests are also not slowed down or broken by the database connection.
The same rule can appear at both levels, because the two tests answer different questions: "does the user see the right thing?" and "is the right thing accepted and saved?". The accepted boundary values and the optional decimals are tested at API+DB level only.

**Techniques.** Boundary values for the minimum, the maximum and the total expenses; equivalence classes for a value inside the range and for the format of the amount; state transitions for the restore and for the blocked card.

**Preconditions.** The details of each test case refer to these numbers. In `spec.json` they are written in full in each test case.

1. New session, so a new card, prepared with `POST /reset` and data `{ "seed": 7, "now": "2026-12-15 12:00:00" }`, in test mode.
2. Active card, current limit 3000.00 EUR, 5 expenses, total expenses 405.15 EUR. If this is not true, the test stops before the first step.
3. Only in runs with faults on: fault insertion is turned on after the data preparation, and the pop-up is closed.
4. The page is open in the same session.
5. Only in runs with faults on: fault insertion is turned on after the data preparation.
6. As part of the data preparation, `POST /generate` is repeated until total is at least 500.01, with at most 30 calls. Then card.token and total (T) are recorded from the last response, before any fault is turned on.

UI test cases use 1, 2, 3 and 4. API+DB test cases use 1, 2 and 5. TC-LIM-08 also uses 6.
UI tests prepare their data with `POST /reset`, because the page cannot set the seed (DAT-07). This is not a test step and verifies nothing. The faults are turned on after it, because the reset turns them off.

**Test data.**

- With seed 7 the total expenses are 405.15 EUR. So 500.00 is a valid limit, and 499.99 is rejected only because of the minimum.
- **T** is the total expenses and **B** is the balance, both read during the test. Values such as T - 0.01 are calculated with two decimals.
- For the tests on the total expenses, T must be at least 500.01 EUR, so that T - 0.01 respects the minimum limit and is rejected only because of the total. Expenses are added until this is true. Each expense is worth at least 5.00 EUR, so 30 additions are always enough; T stays far below the maximum limit.
- For the tests on the blocked card, the limit is lowered to 1500.00 before the block. If it were still 3000.00, a restore accepted by mistake would change nothing and would not be seen. The API is then asked for 2000.00, a valid limit different from both 1500.00 and 3000.00, so the limit found at the end shows which request was saved by mistake.

**Runs with faults on.** Each result names the fault that makes the test fail first.

- **F-03** breaks every test that needs a valid change of the limit. Rejected changes are correct even with faults on. So the negative cases on an active card start from the initial limit and never need a previous change: they must pass in both modes. The negative cases on the blocked card, TC-LIM-16 and TC-LIM-17, are different: they lower the limit first, so F-03 makes them fail before the block.
- **F-04** also breaks the tests on the blocked card, because the card is never blocked. The block comes after the change of the limit, so F-03 is seen first. Both the change and the block are test steps, as the fault catalogue expects: LIM-09 is in "Also affected" for F-03 and for F-04.
- **F-01** lowers the total shown, and changes the balance accordingly. It must not decide the result of these tests:
  - Most cases read T or B with the faults already on, and compare them with values affected in the same way.
  - TC-LIM-05 and TC-LIM-12 also read T with the faults on, on purpose. T is at least 500.01 as shown, so T - 0.01 is above the minimum, and it is below the real total too: the change is rejected for the right reason in both modes.
  - TC-LIM-08 needs the real total, so T is recorded before the faults are turned on. The total and the balance are verified last, after the limit.

**Error messages.** UI tests verify the exact message. API+DB tests verify the exact code and message. In TC-LIM-13 the message is the same for every value, so the page is reloaded between two values: a message left from the previous value cannot make the test pass.

**Blocked card.** Change and restore are in the same test case, because both need the same preparation: a lower limit, then the block. On the page the field and the buttons are disabled, so the UI test verifies their state and submits nothing. The API+DB test sends the requests, with one valid value and two values that are not allowed: the error must be `card_blocked` for all of them, not the error of the value.

## 6. Test cases: overview

### Positive cases

| ID | Title | Requirements | Level | Priority | With faults on | Status |
|---|---|---|---|---|---|---|
| TC-LIM-01 | Change the limit on the page | LIM-01, LIM-06 | UI | high | fail, F-03 | Approved |
| TC-LIM-02 | Restore the maximum limit on the page | LIM-05, LIM-06 | UI | medium | fail, F-03 | Approved |
| TC-LIM-06 | Save a limit equal to the minimum | LIM-01, LIM-06 | API+DB | high | fail, F-03 | Approved |
| TC-LIM-07 | Save a limit equal to the maximum | LIM-01, LIM-06 | API+DB | medium | fail, F-03 | Approved |
| TC-LIM-08 | Save a limit equal to the total expenses | LIM-01, LIM-06 | API+DB | high | fail, F-03 | Approved |
| TC-LIM-09 | Save the maximum limit after a restore | LIM-05, LIM-06 | API+DB | medium | fail, F-03 | Approved |
| TC-LIM-15 | Save a limit with no decimals or one decimal | LIM-01, LIM-06 | API+DB | low | fail, F-03 | Approved |

### Negative cases

| ID | Title | Requirements | Level | Priority | With faults on | Status |
|---|---|---|---|---|---|---|
| TC-LIM-03 | Show an error for a limit above the maximum | LIM-02, LIM-07 | UI | high | pass | Approved |
| TC-LIM-04 | Show an error for a limit below the minimum | LIM-03, LIM-07 | UI | high | pass | Approved |
| TC-LIM-05 | Show an error for a limit below the total expenses | LIM-04, LIM-07 | UI | high | pass | Approved |
| TC-LIM-10 | Do not save a limit above the maximum | LIM-02, LIM-07 | API+DB | high | pass | Approved |
| TC-LIM-11 | Do not save a limit below the minimum | LIM-03, LIM-07 | API+DB | high | pass | Approved |
| TC-LIM-12 | Do not save a limit below the total expenses | LIM-04, LIM-07 | API+DB | high | pass | Approved |
| TC-LIM-13 | Show an error for a value that is not a valid amount | LIM-07, LIM-08 | UI | medium | pass | Approved |
| TC-LIM-14 | Do not save a value that is not a valid amount | LIM-07, LIM-08 | API+DB | medium | pass | Approved |
| TC-LIM-16 | Disable the change and the restore of the limit on the page while the card is blocked | LIM-09 | UI | medium | fail, F-03 | Approved |
| TC-LIM-17 | Do not save a change or a restore of the limit while the card is blocked | LIM-09 | API+DB | medium | fail, F-03 | Approved |

The status is only in these tables. To approve a test case, change `Proposed` to `Approved`.

## 7. Test cases: details

### TC-LIM-01: Change the limit on the page

- **Description:** Verifies that the user can set a limit inside the allowed range and immediately sees the new limit and balance. This is the main use of the feature.
- **Technique:** equivalence class
- **Preconditions:** 1, 2, 3, 4 (section 5)
- **With faults on:** fail, F-03. The new limit is submitted, but the current limit stays 3,000.00 EUR.

| Step | Action | Data | Expected result |
|---|---|---|---|
| 1 | Read the current limit, the total expenses (T) and the balance | – | The current limit is 3,000.00 EUR |
| 2 | In the Card management tab, enter the new limit and submit it | limit: 1500.00 | Without reloading the page, the current limit is 1,500.00 EUR<br>The total expenses are still T<br>The balance is 1500.00 - T<br>No error message is shown |
| 3 | Reload the page | – | The current limit is 1,500.00 EUR<br>The balance is 1500.00 - T |

### TC-LIM-02: Restore the maximum limit on the page

- **Description:** Verifies that the user can go back to the maximum limit after lowering it, and sees the limit and the balance updated.
- **Technique:** state transition
- **Preconditions:** 1, 2, 3, 4 (section 5)
- **With faults on:** fail, F-03. The limit cannot be lowered in step 2, so the restore cannot be tested.

| Step | Action | Data | Expected result |
|---|---|---|---|
| 1 | Read the total expenses (T) | – | – |
| 2 | In the Card management tab, enter the new limit and submit it | limit: 1500.00 | The current limit is 1,500.00 EUR |
| 3 | In the Card management tab, restore the maximum limit | – | Without reloading the page, the current limit is 3,000.00 EUR<br>The balance is 3000.00 - T<br>No error message is shown |

### TC-LIM-03: Show an error for a limit above the maximum

- **Description:** Verifies that the first value above the maximum is rejected with a visible error, and that the amounts on the page do not change.
- **Technique:** boundary value
- **Preconditions:** 1, 2, 3, 4 (section 5)
- **With faults on:** pass. F-03 affects valid limits only.

| Step | Action | Data | Expected result |
|---|---|---|---|
| 1 | Read the current limit and the balance (B) | – | The current limit is 3,000.00 EUR |
| 2 | In the Card management tab, enter the new limit and submit it | limit: 3000.01 | The error message is "The limit cannot be higher than 3,000.00 EUR."<br>The current limit is 3,000.00 EUR<br>The balance is still B |

### TC-LIM-04: Show an error for a limit below the minimum

- **Description:** Verifies that the first value below the minimum is rejected with a visible error, and that the amounts on the page do not change.
- **Technique:** boundary value
- **Preconditions:** 1, 2, 3, 4 (section 5)
- **With faults on:** pass. F-03 affects valid limits only.

| Step | Action | Data | Expected result |
|---|---|---|---|
| 1 | Read the current limit and the balance (B) | – | The current limit is 3,000.00 EUR |
| 2 | In the Card management tab, enter the new limit and submit it | limit: 499.99 | The error message is "The limit cannot be lower than 500.00 EUR."<br>The current limit is 3,000.00 EUR<br>The balance is still B |

### TC-LIM-05: Show an error for a limit below the total expenses

- **Description:** Verifies that a limit 0.01 EUR below the total expenses is rejected with a visible error. Otherwise the user would see a negative balance.
- **Technique:** boundary value
- **Preconditions:** 1, 2, 3, 4 (section 5)
- **With faults on:** pass. F-03 affects valid limits only. F-01 lowers the T shown, but T - 0.01 is still below the real total.

| Step | Action | Data | Expected result |
|---|---|---|---|
| 1 | Press the button that adds 5 expenses until the total expenses are at least 500.01 EUR | maximum_presses: 30 | The total expenses are at least 500.01 EUR |
| 2 | Read the current limit, the total expenses (T) and the balance (B) | – | The current limit is 3,000.00 EUR |
| 3 | In the Card management tab, enter the new limit and submit it | limit: T - 0.01 | The error message is "The limit cannot be lower than the total expenses."<br>The current limit is 3,000.00 EUR<br>The balance is still B |

### TC-LIM-06: Save a limit equal to the minimum

- **Description:** Verifies that the lowest limit allowed is accepted and saved. A wrong comparison would reject it.
- **Technique:** boundary value
- **Preconditions:** 1, 2, 5 (section 5)
- **With faults on:** fail, F-03. The change is accepted, but the saved limit stays 3000.00.

| Step | Action | Data | Expected result |
|---|---|---|---|
| 1 | GET /state | – | Status code 200<br>The response matches the schema State<br>limit.current is "3000.00"<br>Record card.token and total (T) |
| 2 | POST /limit | limit: 500.00 | Status code 200<br>The response matches the schema State<br>limit.current is "500.00"<br>total is still T<br>balance is 500.00 - T |
| 3 | Read cards.current_limit where cards.token is the recorded card.token | – | One row is found<br>current_limit is 500.00 |

### TC-LIM-07: Save a limit equal to the maximum

- **Description:** Verifies that the highest limit allowed is accepted and saved. The limit is lowered first, because the card already starts from the maximum.
- **Technique:** boundary value
- **Preconditions:** 1, 2, 5 (section 5)
- **With faults on:** fail, F-03. The first change to 1500.00 is accepted but not saved.

| Step | Action | Data | Expected result |
|---|---|---|---|
| 1 | GET /state | – | Status code 200<br>The response matches the schema State<br>Record card.token and total (T) |
| 2 | POST /limit | limit: 1500.00 | Status code 200<br>The response matches the schema State<br>limit.current is "1500.00" |
| 3 | Read cards.current_limit where cards.token is the recorded card.token | – | One row is found<br>current_limit is 1500.00 |
| 4 | POST /limit | limit: 3000.00 | Status code 200<br>The response matches the schema State<br>limit.current is "3000.00"<br>balance is 3000.00 - T |
| 5 | Read cards.current_limit where cards.token is the recorded card.token | – | One row is found<br>current_limit is 3000.00 |

### TC-LIM-08: Save a limit equal to the total expenses

- **Description:** Verifies that a limit equal to the total expenses is accepted and saved, with a balance of zero. Only a limit below the total must be rejected.
- **Technique:** boundary value
- **Preconditions:** 1, 2, 6, 5 (section 5)
- **With faults on:** fail, F-03. T is the real total, so the change is accepted, but the limit is not saved: step 1 or 2 fails. The total and the balance, which F-01 also changes, are verified only in step 3.

| Step | Action | Data | Expected result |
|---|---|---|---|
| 1 | POST /limit | limit: T | Status code 200<br>The response matches the schema State<br>limit.current is T |
| 2 | Read cards.current_limit where cards.token is the recorded card.token | – | One row is found<br>current_limit is T |
| 3 | GET /state | – | Status code 200<br>The response matches the schema State<br>limit.current is T<br>total is still T<br>balance is "0.00" |

### TC-LIM-09: Save the maximum limit after a restore

- **Description:** Verifies that the restore saves the maximum limit after the limit was lowered, and returns the updated limit and balance.
- **Technique:** state transition
- **Preconditions:** 1, 2, 5 (section 5)
- **With faults on:** fail, F-03. The limit is not lowered in steps 2 and 3, so the restore cannot be tested.

| Step | Action | Data | Expected result |
|---|---|---|---|
| 1 | GET /state | – | Status code 200<br>The response matches the schema State<br>Record card.token and total (T) |
| 2 | POST /limit | limit: 1500.00 | Status code 200<br>The response matches the schema State<br>limit.current is "1500.00" |
| 3 | Read cards.current_limit where cards.token is the recorded card.token | – | One row is found<br>current_limit is 1500.00 |
| 4 | POST /restore-limit with an empty JSON object | – | Status code 200<br>The response matches the schema State<br>limit.current is "3000.00"<br>balance is 3000.00 - T |
| 5 | Read cards.current_limit where cards.token is the recorded card.token | – | One row is found<br>current_limit is 3000.00 |

### TC-LIM-10: Do not save a limit above the maximum

- **Description:** Verifies that the API rejects the first value above the maximum, even without the checks of the page, and that the saved limit does not change.
- **Technique:** boundary value
- **Preconditions:** 1, 2, 5 (section 5)
- **With faults on:** pass. F-03 affects valid limits only.

| Step | Action | Data | Expected result |
|---|---|---|---|
| 1 | GET /state | – | Status code 200<br>The response matches the schema State<br>limit.current is "3000.00"<br>Record card.token and balance (B) |
| 2 | POST /limit | limit: 3000.01 | Status code 422<br>The response matches the schema Error<br>error.code is "limit_above_maximum"<br>error.message is "The limit cannot be higher than 3,000.00 EUR." |
| 3 | GET /state | – | Status code 200<br>The response matches the schema State<br>limit.current is "3000.00"<br>balance is still B |
| 4 | Read cards.current_limit where cards.token is the recorded card.token | – | One row is found<br>current_limit is 3000.00 |

### TC-LIM-11: Do not save a limit below the minimum

- **Description:** Verifies that the API rejects the first value below the minimum, even without the checks of the page, and that the saved limit does not change.
- **Technique:** boundary value
- **Preconditions:** 1, 2, 5 (section 5)
- **With faults on:** pass. F-03 affects valid limits only.

| Step | Action | Data | Expected result |
|---|---|---|---|
| 1 | GET /state | – | Status code 200<br>The response matches the schema State<br>limit.current is "3000.00"<br>Record card.token and balance (B) |
| 2 | POST /limit | limit: 499.99 | Status code 422<br>The response matches the schema Error<br>error.code is "limit_below_minimum"<br>error.message is "The limit cannot be lower than 500.00 EUR." |
| 3 | GET /state | – | Status code 200<br>The response matches the schema State<br>limit.current is "3000.00"<br>balance is still B |
| 4 | Read cards.current_limit where cards.token is the recorded card.token | – | One row is found<br>current_limit is 3000.00 |

### TC-LIM-12: Do not save a limit below the total expenses

- **Description:** Verifies that the API rejects a limit 0.01 EUR below the total expenses, and that the saved limit does not change. Otherwise the balance would be negative.
- **Technique:** boundary value
- **Preconditions:** 1, 2, 5 (section 5)
- **With faults on:** pass. F-03 affects valid limits only. F-01 lowers the T returned, but T - 0.01 is still below the real total.

| Step | Action | Data | Expected result |
|---|---|---|---|
| 1 | POST /generate, repeated until total is at least 500.01 | maximum_calls: 30 | Status code 200 for every call<br>Every response matches the schema State plus added<br>total is at least 500.01 |
| 2 | GET /state | – | Status code 200<br>The response matches the schema State<br>limit.current is "3000.00"<br>Record card.token, total (T) and balance (B) |
| 3 | POST /limit | limit: T - 0.01 | Status code 422<br>The response matches the schema Error<br>error.code is "limit_below_total"<br>error.message is "The limit cannot be lower than the total expenses." |
| 4 | GET /state | – | Status code 200<br>The response matches the schema State<br>limit.current is "3000.00"<br>balance is still B |
| 5 | Read cards.current_limit where cards.token is the recorded card.token | – | One row is found<br>current_limit is 3000.00 |

### TC-LIM-13: Show an error for a value that is not a valid amount

- **Description:** Verifies that empty values, text, too many decimals and commas are rejected with a message that explains the format, and that the amounts on the page do not change.
- **Technique:** equivalence class
- **Preconditions:** 1, 2, 3, 4 (section 5)
- **With faults on:** pass. F-03 affects valid limits only.

| Step | Action | Data | Expected result |
|---|---|---|---|
| 1 | Read the current limit and the balance (B) | – | The current limit is 3,000.00 EUR |
| 2 | In the Card management tab, enter the new limit and submit it | limit: (empty) | The error message is "Enter a valid amount, for example 1500.00."<br>The current limit is 3,000.00 EUR<br>The balance is still B |
| 3 | Reload the page | – | No error message is shown |
| 4 | In the Card management tab, enter the new limit and submit it | limit: abc | The error message is "Enter a valid amount, for example 1500.00."<br>The current limit is 3,000.00 EUR<br>The balance is still B |
| 5 | Reload the page | – | No error message is shown |
| 6 | In the Card management tab, enter the new limit and submit it | limit: 1500.005 | The error message is "Enter a valid amount, for example 1500.00."<br>The current limit is 3,000.00 EUR<br>The balance is still B |
| 7 | Reload the page | – | No error message is shown |
| 8 | In the Card management tab, enter the new limit and submit it | limit: 1500,00 | The error message is "Enter a valid amount, for example 1500.00."<br>The current limit is 3,000.00 EUR<br>The balance is still B |

### TC-LIM-14: Do not save a value that is not a valid amount

- **Description:** Verifies that the API rejects empty values, text, too many decimals and commas, without rounding or converting them, and that the saved limit does not change.
- **Technique:** equivalence class
- **Preconditions:** 1, 2, 5 (section 5)
- **With faults on:** pass. F-03 affects valid limits only.

| Step | Action | Data | Expected result |
|---|---|---|---|
| 1 | GET /state | – | Status code 200<br>The response matches the schema State<br>limit.current is "3000.00"<br>Record card.token and balance (B) |
| 2 | POST /limit | limit: (empty) | Status code 422<br>The response matches the schema Error<br>error.code is "invalid_limit"<br>error.message is "Enter a valid amount, for example 1500.00." |
| 3 | POST /limit | limit: abc | Status code 422<br>The response matches the schema Error<br>error.code is "invalid_limit"<br>error.message is "Enter a valid amount, for example 1500.00." |
| 4 | POST /limit | limit: 1500.005 | Status code 422<br>The response matches the schema Error<br>error.code is "invalid_limit"<br>error.message is "Enter a valid amount, for example 1500.00." |
| 5 | POST /limit | limit: 1500,00 | Status code 422<br>The response matches the schema Error<br>error.code is "invalid_limit"<br>error.message is "Enter a valid amount, for example 1500.00." |
| 6 | GET /state | – | Status code 200<br>The response matches the schema State<br>limit.current is "3000.00"<br>balance is still B |
| 7 | Read cards.current_limit where cards.token is the recorded card.token | – | One row is found<br>current_limit is 3000.00 |

### TC-LIM-15: Save a limit with no decimals or one decimal

- **Description:** Verifies that amounts written without decimals or with one decimal are accepted and saved with the right value. Decimals are optional, so a check that is too strict would reject valid amounts.
- **Technique:** equivalence class
- **Preconditions:** 1, 2, 5 (section 5)
- **With faults on:** fail, F-03. The first change to 1500 is accepted but not saved.

| Step | Action | Data | Expected result |
|---|---|---|---|
| 1 | GET /state | – | Status code 200<br>The response matches the schema State<br>Record card.token and total (T) |
| 2 | POST /limit | limit: 1500 | Status code 200<br>The response matches the schema State<br>limit.current is "1500.00"<br>balance is 1500.00 - T |
| 3 | Read cards.current_limit where cards.token is the recorded card.token | – | One row is found<br>current_limit is 1500.00 |
| 4 | POST /limit | limit: 1600.5 | Status code 200<br>The response matches the schema State<br>limit.current is "1600.50"<br>balance is 1600.50 - T |
| 5 | Read cards.current_limit where cards.token is the recorded card.token | – | One row is found<br>current_limit is 1600.50 |

### TC-LIM-16: Disable the change and the restore of the limit on the page while the card is blocked

- **Description:** Verifies that after blocking the card the user cannot change or restore the limit, sees the reason, and still finds the same limit. The limit is lowered first, so that the restore would have an effect.
- **Technique:** state transition
- **Preconditions:** 1, 2, 3, 4 (section 5)
- **With faults on:** fail, F-03. The limit cannot be lowered, so step 2 fails first. F-04 would also make step 3 fail, because the card stays active.

| Step | Action | Data | Expected result |
|---|---|---|---|
| 1 | Read the total expenses (T) | – | – |
| 2 | In the Card management tab, enter the new limit and submit it | limit: 1500.00 | The current limit is 1,500.00 EUR<br>The balance is 1500.00 - T<br>The new limit field, the change button and the restore button are enabled |
| 3 | Select the reason and block the card | reason: lost | The card status is Blocked<br>The new limit field, the change button and the restore button are disabled<br>The reason shown is "The card is blocked. Unblock it to change the limit."<br>The current limit is 1,500.00 EUR<br>The balance is 1500.00 - T |
| 4 | Reload the page and open the Card management tab | – | The card status is Blocked<br>The new limit field, the change button and the restore button are disabled<br>The reason shown is "The card is blocked. Unblock it to change the limit."<br>The current limit is 1,500.00 EUR<br>The balance is 1500.00 - T |

### TC-LIM-17: Do not save a change or a restore of the limit while the card is blocked

- **Description:** Verifies that the API rejects every change and the restore of the limit on a blocked card, even without the checks of the page, and that the saved limit and the block do not change. The error is about the block also when the value is not allowed.
- **Technique:** state transition
- **Preconditions:** 1, 2, 5 (section 5)
- **With faults on:** fail, F-03. The change to 1500.00 is accepted but not saved, so step 2 or 3 fails first. F-04 would also make step 4 or 5 fail, because the card stays active, and then steps 6 to 9, because the requests are not rejected for the block.

| Step | Action | Data | Expected result |
|---|---|---|---|
| 1 | GET /state | – | Status code 200<br>The response matches the schema State<br>Record card.token and total (T) |
| 2 | POST /limit | limit: 1500.00 | Status code 200<br>The response matches the schema State<br>limit.current is "1500.00" |
| 3 | Read cards.current_limit where cards.token is the recorded card.token | – | One row is found<br>current_limit is 1500.00 |
| 4 | POST /block | reason: lost | Status code 200<br>The response matches the schema State<br>card.status is "blocked" |
| 5 | Read cards.status where cards.token is the recorded card.token | – | One row is found<br>status is blocked |
| 6 | POST /limit | limit: 2000.00 | Status code 409<br>The response matches the schema Error<br>error.code is "card_blocked"<br>error.message is "The card is blocked. Unblock it to change the limit." |
| 7 | POST /limit | limit: 3000.01 | Status code 409<br>The response matches the schema Error<br>error.code is "card_blocked"<br>error.message is "The card is blocked. Unblock it to change the limit." |
| 8 | POST /limit | limit: abc | Status code 409<br>The response matches the schema Error<br>error.code is "card_blocked"<br>error.message is "The card is blocked. Unblock it to change the limit." |
| 9 | POST /restore-limit with an empty JSON object | – | Status code 409<br>The response matches the schema Error<br>error.code is "card_blocked"<br>error.message is "The card is blocked. Unblock it to change the limit." |
| 10 | GET /state | – | Status code 200<br>The response matches the schema State<br>limit.current is "1500.00"<br>balance is 1500.00 - T<br>card.status is "blocked" |
| 11 | Read cards.current_limit and cards.status where cards.token is the recorded card.token | – | One row is found<br>current_limit is 1500.00<br>status is blocked |

## 8. Requirements coverage

| Requirement | Test cases | Notes |
|---|---|---|
| LIM-01 | TC-LIM-01, TC-LIM-06, TC-LIM-07, TC-LIM-08, TC-LIM-15 | – |
| LIM-02 | TC-LIM-03, TC-LIM-10 | The accepted side of the boundary, 3000.00, is in TC-LIM-07 |
| LIM-03 | TC-LIM-04, TC-LIM-11 | The accepted side of the boundary, 500.00, is in TC-LIM-06 |
| LIM-04 | TC-LIM-05, TC-LIM-12 | The accepted side of the boundary, a limit equal to the total, is in TC-LIM-08 |
| LIM-05 | TC-LIM-02, TC-LIM-09 | – |
| LIM-06 | TC-LIM-01, TC-LIM-02, TC-LIM-06, TC-LIM-07, TC-LIM-08, TC-LIM-09, TC-LIM-15 | – |
| LIM-07 | TC-LIM-03, TC-LIM-04, TC-LIM-05, TC-LIM-10, TC-LIM-11, TC-LIM-12, TC-LIM-13, TC-LIM-14 | TC-LIM-17 also verifies the limit and the balance after a rejected change. It is linked only to LIM-09, because it fails with F-03 and LIM-07 is not affected by any fault |
| LIM-08 | TC-LIM-13, TC-LIM-14 | The valid formats, with no decimals or one decimal, are in TC-LIM-15. That case is linked to LIM-01, because it fails with F-03 and LIM-08 is not affected by any fault |
| LIM-09 | TC-LIM-16, TC-LIM-17 | – |

## 9. Existing test cases to review

None. There are no other strategies in `docs/tests/`, and this feature does not change the behaviour of the others.

## 10. Open questions

None. The previous questions were answered by Massimo on 2026-12-29, and the one on the text of the reason shown on a blocked card (LIM-09) on 2026-12-31. The answers are in `docs/sut.md`, section 4.4, and in section 5 of this document.
