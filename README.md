# Massimo Santo · Software QA portfolio

The code of [www.massimosanto.com](https://www.massimosanto.com), and a [demo application](https://www.massimosanto.com/sut/) built to be tested.

## What is here

| Path | Content |
|---|---|
| `index.html`, `css/`, `js/` | The CV page, in English and Italian |
| `docs/sut.md` | Requirements of the demo application, with its fault catalogue |
| `docs/test-runs.md` | Requirements of the test runs page |
| `docs/photo.md` | Requirements of the photo gallery |
| `sut/` | The demo application: a payment card and its monthly expenses (HTML, JavaScript, PHP, MySQL) |
| `runs/` | The page to start the [test runs](https://www.massimosanto.com/runs/), follow them live and read the reports |
| `photo/` | The [photo gallery](https://www.massimosanto.com/photo/). The photos are not in the repository |
| `tests/` | Robot Framework tests |
| `libraries/` | Shared keywords |
| `scripts/` | Live updates and publication of the results, preparation of the photos |
| `.github/workflows/` | Test runs on GitHub Actions |
| `.claude/` | AI agents and skills that support test design and automation |

## Testing against known faults

The demo can insert defects on demand. The same tests run in two modes:

- **without faults**, every test must pass;
- **with faults**, the tests related to the defects must fail.

A test suite that never fails proves little: this shows that the tests detect real defects.
For example, fault F-01 leaves the most recent expense out of the total, and the test for requirement EXP-04 finds the difference.

## Run it locally

Requirements: Docker, Python 3.14 and Node.js.

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
rfbrowser init chromium

docker compose -f sut/docker-compose.yml up -d --build --wait

robot -d results tests/sut.robot                    # without faults
robot -d results -v FAULTS:True tests/sut.robot     # with faults: failures expected
robot -d results -v BASE_URL:http://localhost:8080 tests/cv.robot
```

- Demo: http://localhost:8080/sut/
- API documentation: http://localhost:8080/sut/api/docs/

## Run it on GitHub Actions

- **Tests** starts the application and a temporary database on the runner, then tests them. Fault insertion is an option. Visitors can also start it from the [test runs page](https://www.massimosanto.com/runs/).
- **Live site check** runs the CV tests against the public site.

The Robot Framework report is attached to each run.

## How tests are designed

1. The **test architect** agent reads the specification of a feature, the API contract and the database tables. It writes a test strategy with the test cases, and a JSON specification with the steps to automate.
2. **I review the test cases**, and approve or correct each one.
3. The **test automator** agent implements the approved test cases only, and runs them with and without faults.

The strategies are in `docs/tests/` and follow the [same template](docs/templates/test-strategy.md). The agents and their skills (UI, API and SQL) are in `.claude/`.
The agents are tools: the decisions and the responsibility for the tests are mine.

## Status

Work in progress. The demo has 18 automated tests, 17 of them on the monthly limit. Visitors can start them, follow them live and read the reports.

Next: tests for the other features of the demo.
