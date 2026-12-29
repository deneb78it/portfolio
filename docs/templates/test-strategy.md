# Test Strategy: <feature>

> Template for the test architect. Keep the sections and their order. Replace the text in angle brackets and delete these notes.
> If a section does not apply, write "None" and the reason.

**Specification:** <file and requirement IDs>
**Date:** <YYYY-MM-DD>
**Test specification for automation:** `spec.json`

## 1. How the feature works

<A summary in plain language, 5 to 10 lines: what the user can do, the main rules and the limits. Based on the specification only.>

## 2. Elements under test

### Web pages

| Page | Elements involved | Used for |
|---|---|---|
| <page and tab> | <fields, buttons, messages> | <what is verified here> |

### API

| Endpoint | Purpose | Responses to verify |
|---|---|---|
| <method and path> | <what it does> | <status codes and schemas> |

### Database tables

| Table | Columns | Used for |
|---|---|---|
| <table> | <columns> | <what is verified here> |

## 3. Scope

- **Included:** <what is tested>
- **Not included:** <what is not tested, and why>

## 4. Risks

| Risk | Impact | Covered by |
|---|---|---|
| <what could go wrong> | <high, medium or low, and why> | <test case IDs> |

## 5. Approach

<Levels (UI, API, DB) and why, techniques, test data, preconditions common to all the test cases.>

## 6. Test cases: overview

### Positive cases

| ID | Title | Requirements | Level | Priority | With faults on | Status |
|---|---|---|---|---|---|---|
| <TC-XXX-01> | <title> | <IDs> | <level> | <priority> | <pass, or fail and fault ID> | Proposed |

### Negative cases

| ID | Title | Requirements | Level | Priority | With faults on | Status |
|---|---|---|---|---|---|---|
| <TC-XXX-02> | <title> | <IDs> | <level> | <priority> | <pass, or fail and fault ID> | Proposed |

The status is only in these tables. To approve a test case, change `Proposed` to `Approved`.

## 7. Test cases: details

### <TC-XXX-01>: <title>

- **Description:** <what it verifies and why it matters, in one or two sentences>
- **Technique:** <boundary value, equivalence class, state transition or other>
- **Preconditions:** <data and state>
- **With faults on:** <pass or fail, and the reason>

| Step | Action | Data | Expected result |
|---|---|---|---|
| 1 | <one action> | <exact values> | <observable and exact> |

## 8. Requirements coverage

| Requirement | Test cases | Notes |
|---|---|---|
| <ID> | <test case IDs, or "Not covered"> | <reason, if not covered> |

## 9. Existing test cases to review

<Test cases of other features affected by this one, with the reason. "None" if there are none.>

## 10. Open questions

<Ambiguous or contradictory points, numbered. "None" if there are none.>
