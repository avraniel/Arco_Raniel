"""Report only Codex quota windows from recent local session tails."""
import json
import os
from pathlib import Path
import time


def latest(root, now):
    files = []
    for path in root.glob("*/*/*/rollout-*.jsonl"):
        try:
            files.append((path.stat().st_mtime, path))
        except OSError:
            continue
    newest = ""
    result = {}
    for _, path in sorted(files, reverse=True)[:6]:
        try:
            with path.open("rb") as stream:
                size = stream.seek(0, 2)
                stream.seek(max(0, size - 512 * 1024))
                lines = stream.read().splitlines()
        except OSError:
            continue
        for line in reversed(lines):
            if b'"token_count"' not in line:
                continue
            try:
                event = json.loads(line)
                data = event["payload"]
                if event["type"] != "event_msg" or data["type"] != "token_count":
                    continue
                limits = data["rate_limits"]
                if not limits or limits.get("limit_id") not in (None, "codex"):
                    continue
                stamp = event["timestamp"]
                if stamp <= newest:
                    break
                windows = {}
                for key in ("primary", "secondary"):
                    window = limits.get(key)
                    if not window:
                        continue
                    reset = int(window["resets_at"])
                    used = float(window["used_percent"])
                    minutes = int(window["window_minutes"])
                    if reset > now and 0 <= used <= 100 and minutes > 0:
                        windows[key] = dict(left=100-used, reset=reset, minutes=minutes)
                plan = limits.get("plan_type")
                if windows and isinstance(plan, str) and plan.isalpha() and len(plan) <= 16:
                    windows["plan"] = plan.capitalize()
                newest, result = stamp, windows
                break
            except (ValueError, KeyError, TypeError, AttributeError, OverflowError):
                continue
    return result


if __name__ == "__main__":
    home = Path(os.environ.get("CODEX_HOME") or Path.home() / ".codex")
    print(json.dumps(latest(home / "sessions", time.time())))
