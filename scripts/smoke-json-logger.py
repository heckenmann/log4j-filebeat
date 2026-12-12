"""Start the packaged application and verify it writes Filebeat-ready JSON lines."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import time


def main():
    root = Path(__file__).resolve().parents[1]
    command = [
        "java",
        "-Dlog4j.configurationFile=" + (root / "log4j2.properties").as_uri(),
        "-jar",
        str(root / "target" / "logger.jar"),
    ]
    with tempfile.TemporaryDirectory() as temp_dir:
        log_dir = Path(temp_dir)
        log_file = log_dir / "log.json"
        with (log_dir / "console.txt").open("w+") as console:
            process = subprocess.Popen(
                command, cwd=root, env={**os.environ, "LOG_PATH": temp_dir},
                stdout=console, stderr=subprocess.STDOUT,
            )
            try:
                deadline = time.monotonic() + 15
                while time.monotonic() < deadline and process.poll() is None:
                    if log_file.exists():
                        lines = log_file.read_text(encoding="utf-8").split("\n")[:-1]
                        if len(lines) >= 2:
                            events = [json.loads(line) for line in lines[:2]]
                            for index, event in enumerate(events):
                                if (event.get("message") != "Hello"
                                        or event.get("contextMap", {}).get("counter") != str(index)):
                                    raise AssertionError(f"Unexpected log event: {event!r}")
                            print("Packaged logger wrote two valid JSON events")
                            return
                    time.sleep(0.1)
                console.seek(0)
                raise AssertionError("Logger did not produce two JSON events:\n" + console.read())
            finally:
                if process.poll() is None:
                    process.terminate()
                    try:
                        process.wait(timeout=3)
                    except subprocess.TimeoutExpired:
                        process.kill()
                        process.wait()


if __name__ == "__main__":
    main()
