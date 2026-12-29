"""Sends the result and the report of a test run to the site (docs/test-runs.md, PUB-01).

Usage: publish_run.py RESULTS_FOLDER no-faults|faults
Environment: RUNS_URL, RUNS_KEY, GITHUB_RUN_ID, GITHUB_RUN_ATTEMPT
"""
import os
import sys
import urllib.error
import urllib.request
import uuid
import xml.etree.ElementTree as ET
from datetime import datetime, timezone
from pathlib import Path


def read_result(output: Path) -> dict:
    root = ET.parse(output).getroot()
    total = root.find("statistics/total/stat")
    suite = root.find("suite/status")
    # Robot Framework writes local time without a time zone
    started = datetime.fromisoformat(suite.get("start")).astimezone(timezone.utc)
    return {
        "passed": total.get("pass"),
        "failed": total.get("fail"),
        "started": started.strftime("%Y-%m-%dT%H:%M:%SZ"),
        "seconds": f"{float(suite.get('elapsed')):.1f}",
    }


def multipart(fields: dict, files: dict) -> tuple[bytes, str]:
    boundary = uuid.uuid4().hex
    parts = []
    for name, value in fields.items():
        parts.append(f'--{boundary}\r\nContent-Disposition: form-data; name="{name}"\r\n\r\n{value}\r\n'.encode())
    for name, path in files.items():
        header = f'--{boundary}\r\nContent-Disposition: form-data; name="{name}"; filename="{path.name}"\r\nContent-Type: text/html\r\n\r\n'
        parts.append(header.encode() + path.read_bytes() + b"\r\n")
    parts.append(f"--{boundary}--\r\n".encode())
    return b"".join(parts), f"multipart/form-data; boundary={boundary}"


def main() -> None:
    results, mode = Path(sys.argv[1]), sys.argv[2]
    fields = {
        "mode": mode,
        "run": os.environ["GITHUB_RUN_ID"],
        "attempt": os.environ["GITHUB_RUN_ATTEMPT"],
        **read_result(results / "output.xml"),
    }
    body, content_type = multipart(fields, {name: results / f"{name}.html" for name in ("report", "log")})
    request = urllib.request.Request(os.environ["RUNS_URL"], data=body, headers={
        "Content-Type": content_type, "X-Runs-Key": os.environ["RUNS_KEY"], "User-Agent": "portfolio-test-runs"})
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            print(response.status, response.read(500).decode(errors="replace"))
    except urllib.error.HTTPError as error:
        sys.exit(f"Not published: HTTP {error.code} {error.read(500).decode(errors='replace')}")


if __name__ == "__main__":
    main()
