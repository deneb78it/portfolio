# Test Runs Page Specification

This document specifies the page of the portfolio that shows the results of the automated tests.
It details the requirements RUN and ARC of `docs/sut.md`, sections 7.2 and 7.3, and does not replace them.

**Status:** version 1 approved on 2026-12-29. Version 2 (section 10) approved on 2026-12-30.

## 1. Purpose

**Audience:** recruiters, colleagues and managers, with or without a technical background.

**Goals**

- Show the results of real test runs, without a GitHub account.
- Make clear that the tests pass when the application is correct, and fail when it has faults.
- Give access to the full Robot Framework report.

## 2. Definitions

| Term | Meaning |
|---|---|
| Run | One execution of the full demo test suite on GitHub Actions |
| Mode | Without faults, or with faults |
| Result | The number of tests passed and failed in a run |
| Report | The files `report.html` and `log.html` created by Robot Framework |

## 3. Versions

The page is built in three steps. Each version is complete and useful on its own.

| Version | Content | Requirements in `docs/sut.md` |
|---|---|---|
| **1** | Latest results and reports | RUN-04, RUN-05, RUN-07, ARC-06 |
| 2 | Tests in progress, in real time | RUN-03, ARC-05 |
| 3 | Start of a run from the page | RUN-01, RUN-02, RUN-06, ARC-04 |

Sections 4 to 9 specify version 1, section 10 specifies version 2. Version 3 will be specified before it is built.

## 4. Functional requirements, version 1

### 4.1 Page (PAG)

- **PAG-01** The page is at `/runs/` and is linked from the CV page and from the demo.
- **PAG-02** The page shows two boxes: the latest run without faults and the latest run with faults.
- **PAG-03** Each box shows the result, the date and time of the run in the Europe/Rome time zone, and its duration.
- **PAG-04** The box of the run with faults is labelled "Failures expected", with one sentence that explains why.
- **PAG-05** The result is shown with text, not only with colour.
- **PAG-06** If there is no run for a mode, its box shows "No runs yet".
- **PAG-07** If the results cannot be loaded, the page shows an error message.

### 4.2 Explanation on the CV page (HOW)

- **HOW-01** The CV page has a box that explains how the demo works: requirements, application, tests and results.
- **HOW-02** The box links the demo, the test runs page and the code on GitHub.
- **HOW-03** The text is in English and Italian, and follows the language of the page.

### 4.3 Report (REP)

- **REP-01** Each box has an "Open report" button, which opens the Robot Framework report in a new tab, without login.
- **REP-02** Each box has a "View on GitHub" link, which opens that run on GitHub Actions.
- **REP-03** The result, the date and the report in a box always belong to the same run.

### 4.4 Publication (PUB)

- **PUB-01** At the end of a run, GitHub Actions sends the result and the report to the site.
- **PUB-02** A run is published also when tests fail.
- **PUB-03** If the tests did not start, for example because the application did not start, nothing is published and the previous run stays visible.
- **PUB-04** Only runs of the `main` branch are published.
- **PUB-05** For each mode only the latest run is kept. It replaces the previous one only after it has been received completely.

## 5. Security (SEC)

- **SEC-01** The site accepts results only from requests with a secret key.
- **SEC-02** The key is stored in the GitHub Secrets and in the settings file on the server, never in the repository.
- **SEC-03** The site accepts only the expected files, up to a maximum size, and never a file that the server could execute.
- **SEC-04** The report contains no passwords, keys or personal data.

## 6. Architecture

1. The **Tests** workflow runs the suite on the GitHub runner.
2. Its last step sends the result, `report.html` and `log.html` to a PHP endpoint on the site.
3. The endpoint checks the key and the files, then saves them in a folder of the site.
4. The page, in plain HTML, CSS and JavaScript, reads the result and shows it.

No database is needed in version 1.

## 7. Look and feel

- Same visual style as the portfolio site.
- English only, except the box on the CV page.
- Usable on a phone.

## 8. Out of scope for version 1

- History of the previous runs.
- Results of the CV tests and of the live site check.
- Real-time log and start of a run from the page.

## 9. Decisions

- The page is at `/runs/`, with the title "Test runs".
- Only the latest run for each mode is shown. The full history is on GitHub.

## 10. Version 2: tests in progress, in real time

In version 2 the runs are still started by hand on GitHub. The page shows a run while it is in progress.
The requirements of version 1 stay valid.

### 10.1 Page (LIV)

- **LIV-01** While a run is in progress, the page shows a "Run in progress" box above the two boxes of the latest runs. When no run is in progress, the box is not shown.
- **LIV-02** The box shows the mode. For a run with faults it also shows the label "Failures expected".
- **LIV-03** The box shows the current phase and the time since the start of the run:

| Phase | Text on the page | Starts when |
|---|---|---|
| Preparation | Preparing the environment | The GitHub runner starts to work |
| Tests | Running test 5 of 18 | The first test starts |
| Publication | Publishing the report | The last test ends |

- **LIV-04** The box lists the tests already started, in order of execution, each with its status: running, passed or failed. The status is shown with text, not only with colour.
- **LIV-05** Under the running test, the page shows its steps as they are executed. For a failed test, it shows the error message.
- **LIV-06** The page updates without a reload. A new run appears within 15 seconds. After that, each change is visible within 3 seconds of when it happens.
- **LIV-07** A visitor who opens the page during a run sees everything that happened since its start.
- **LIV-08** When the run ends, the box shows the final result, and the box of the latest run for that mode is updated without a reload.
- **LIV-09** If no update arrives for 3 minutes, the page shows "Run interrupted" and stops waiting. The latest results stay visible.
- **LIV-10** The tests are never slowed down to make them easier to follow.

### 10.2 Sending the updates (SND)

- **SND-01** The workflow sends the phases. A Robot Framework listener sends the tests and their steps.
- **SND-02** If the site does not answer, the tests continue and their result does not change.
- **SND-03** Only runs of the `main` branch are sent, as in PUB-04.
- **SND-04** Runs on a local computer send nothing.
- **SND-05** An update that arrives late or out of order never replaces a more recent one.

### 10.3 Security

SEC-01, SEC-02 and SEC-04 apply to the updates too. In addition:

- **SEC-05** The site accepts only the expected fields, up to a maximum size.
- **SEC-06** Names, steps and messages are shown as plain text, never as HTML.

### 10.4 Architecture

1. The workflow sends the start of the run to a new PHP endpoint, `runs/live.php`, with the same key as the publication.
2. The listener collects the events and sends the updated state about once per second, in the background.
3. The endpoint checks the key and the data, then saves the state of the run in one file, `runs/data/live.json`.
4. The page reads that file every second during a run, and every 10 seconds when there is none. It stops while its tab is hidden.

No database and no new passwords or keys are needed.

### 10.5 Out of scope for version 2

- Start of a run from the page, and the "Queued" phase: version 3. Before the runner starts, nobody can tell the site that a run is waiting.
- History of the runs.
- The steps inside the keywords: they are in the report.

### 10.6 Decisions

1. The steps are shown only under the running test. When it ends, only its result stays, so that the list remains short.
2. The arguments of the steps are shown, for example "Change Limit On Page 1500.00", because they make the test easy to understand. They are already public in the report.
