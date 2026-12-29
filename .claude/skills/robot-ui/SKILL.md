---
name: robot-ui
description: How to write UI tests in this project with Robot Framework and the Browser library (Playwright). Use it when a test step works on a page.
---

# UI tests with the Browser library

The library is `Browser` (robotframework-browser), based on Playwright. Do not use SeleniumLibrary keywords, such as `Open Browser` with `Click Element` or `Input Text`.

## Check a keyword before you use it

```bash
.venv/bin/python -m robot.libdoc Browser list                 # all the keywords
.venv/bin/python -m robot.libdoc Browser show "Get Text"      # arguments and examples
.venv/bin/python -m robot.libdoc libraries/UI_Keywords.robot list
```

## Conventions

- Start with `Open The Card Demo` from `libraries/UI_Keywords.robot`. It opens a new session with its own data, and turns the faults on if `FAULTS` is `True`.
- Locate elements by `data-testid`: `[data-testid=total]`. Find the IDs in `sut/index.html`; do not guess them. If one is missing, report it: do not change the page.
- Join selectors with ` >> `, for example `[data-testid=expense] >> td:nth-child(5)`.
- A selector that starts with `#` must be written `id=name`, because `#` starts a comment in Robot Framework.
- Check with the assertion of the getter, which waits until it is true: `Get Text    [data-testid=balance]    ==    1,500.00 EUR`. Do not read a value and then compare it, unless you need to calculate.
- After an action, check something that changes because of it before you go on.
- A `<dialog>` must be closed before you click elsewhere.
