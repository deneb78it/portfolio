"""Sends a run in progress to the site (docs/test-runs.md, section 10).

As a Robot Framework listener it sends the tests and their steps:
    robot --listener scripts/LiveRun.py tests/sut.robot
From the workflow it sends the start and the end of the run:
    LiveRun.py start|end

Environment: LIVE_URL, RUNS_KEY, RUN_MODE, RUN_STARTED (set by "start"), GITHUB_RUN_ID, GITHUB_RUN_ATTEMPT.
Without LIVE_URL nothing is sent (SND-03, SND-04). An error is printed, but never stops the run (SND-02).
"""
import json
import os
import sys
import threading
import time
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

INTERVAL = 1.0   # seconds between two updates
TIMEOUT = 5      # seconds to wait for the site
MAX_STEPS = 100


def send(update: dict) -> bool:
    """Sends one update. Returns False if the site did not accept it."""
    body = {
        "run": os.environ.get("GITHUB_RUN_ID", ""),
        "attempt": int(os.environ.get("GITHUB_RUN_ATTEMPT", "1")),
        "mode": os.environ.get("RUN_MODE", ""),
        "started": os.environ.get("RUN_STARTED", ""),
        **update,
    }
    request = urllib.request.Request(os.environ["LIVE_URL"], data=json.dumps(body).encode(), headers={
        "Content-Type": "application/json", "X-Runs-Key": os.environ.get("RUNS_KEY", ""),
        "User-Agent": "portfolio-test-runs"})
    try:
        with urllib.request.urlopen(request, timeout=TIMEOUT):
            return True
    except Exception as error:   # any problem of the site or of the network (SND-02)
        print(f"Live update not sent: {error}", file=sys.stderr)
        return False


def send_with_retries(update: dict) -> None:
    for attempt in range(3):
        if send(update):
            return
        time.sleep(attempt + 1)


class LiveRun:
    """Collects the events of Robot Framework. A background thread sends the state about once per second."""

    ROBOT_LISTENER_API_VERSION = 2

    def __init__(self):
        self.enabled = bool(os.environ.get("LIVE_URL"))
        self.lock = threading.Lock()
        self.changed = threading.Event()
        self.closing = threading.Event()
        self.total = 0
        self.tests = []
        self.steps = []
        self.sequence = 0
        self.in_test = False
        self.depth = 0
        self.sender = threading.Thread(target=self._send_changes, daemon=True)
        if self.enabled:
            self.sender.start()

    def start_suite(self, name, attributes):
        with self.lock:
            self.total = max(self.total, attributes["totaltests"])   # the first suite contains all the others

    def start_test(self, name, attributes):
        with self.lock:
            self.in_test, self.depth, self.steps = True, 0, []
            self.tests.append({"name": name[:200], "status": "running", "message": ""})
        self.changed.set()

    def end_test(self, name, attributes):
        status = {"PASS": "passed", "FAIL": "failed"}.get(attributes["status"], "skipped")
        message = "" if status == "passed" else attributes["message"][:500]
        with self.lock:
            self.in_test, self.steps = False, []
            self.tests[-1].update(status=status, message=message)
        self.changed.set()

    def start_keyword(self, name, attributes):
        """Only the steps written in the test: those inside the keywords are in the report."""
        if not self.in_test:
            return
        self.depth += 1
        if self.depth == 1:
            with self.lock:
                self.steps = (self.steps + [self._describe(attributes)])[-MAX_STEPS:]
            self.changed.set()

    def end_keyword(self, name, attributes):
        if self.in_test:
            self.depth -= 1

    def close(self):
        """The last test ended: sends the complete list with the phase "publication"."""
        if not self.enabled:
            return
        self.closing.set()
        self.changed.set()
        self.sender.join(timeout=TIMEOUT + INTERVAL + 1)
        send_with_retries(self._state("publication"))

    @staticmethod
    def _describe(attributes) -> str:
        text = "    ".join([attributes["kwname"] or attributes["type"], *attributes["args"]])
        if attributes["type"] in ("SETUP", "TEARDOWN"):
            text = f"{attributes['type'].capitalize()}: {text}"
        return text[:300]

    def _state(self, phase: str) -> dict:
        with self.lock:
            self.sequence += 1
            return {"phase": phase, "sequence": self.sequence, "total": self.total,
                    "tests": [dict(test) for test in self.tests], "steps": list(self.steps)}

    def _send_changes(self):
        while True:
            self.changed.wait()
            if self.closing.is_set():
                return
            self.changed.clear()
            send(self._state("tests"))
            self.closing.wait(INTERVAL)


def main() -> None:
    if not os.environ.get("LIVE_URL"):
        print("LIVE_URL is not set: nothing to send")
        return
    if sys.argv[1] == "start":
        started = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
        os.environ["RUN_STARTED"] = started
        with open(os.environ["GITHUB_ENV"], "a", encoding="utf-8") as env:   # for the next steps
            env.write(f"RUN_STARTED={started}\n")
        send_with_retries({"phase": "preparation", "sequence": 0})
        return
    output = Path("results/output.xml")
    if os.environ.get("JOB_STATUS") == "cancelled" or not output.is_file():
        send_with_retries({"phase": "interrupted", "sequence": 0, "steps": []})
        return
    from publish_run import read_result
    result = read_result(output)
    send_with_retries({"phase": "finished", "sequence": 0, "steps": [],
                       "passed": int(result["passed"]), "failed": int(result["failed"])})


if __name__ == "__main__":
    main()
