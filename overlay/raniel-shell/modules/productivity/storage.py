"""Private, versioned storage. JSON lines over local pipes, never shell arguments."""
import datetime as dt
import fcntl
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

LIMIT = 16 * 1024 * 1024
CATEGORIES = ("Personal", "Work", "Church", "Projects")


def validate(data):
    if not isinstance(data, dict) or set(data) != {"version", "notes", "tasks"} or type(data["version"]) is not int or data["version"] != 1:
        raise ValueError("Unsupported backup version")
    ids = set()
    for kind in ("notes", "tasks"):
        if not isinstance(data[kind], list):
            raise ValueError("Expected a list")
        for item in data[kind]:
            flags = {"pinned"} if kind == "notes" else {"priority", "due", "reminder", "completed", "sent"}
            if not isinstance(item, dict) or set(item) != {"id", "title", "body", "category"} | flags:
                raise ValueError("Invalid record")
            if any(not isinstance(v, str) for k, v in item.items() if k != "pinned"):
                raise ValueError("Invalid text")
            if not item["id"] or item["id"] in ids or item["category"] not in CATEGORIES:
                raise ValueError("Invalid ID or category")
            ids.add(item["id"])
            if kind == "notes":
                if type(item["pinned"]) is not bool:
                    raise ValueError("Invalid pin")
                continue
            if item["priority"] not in ("High", "Medium", "Low"):
                raise ValueError("Invalid priority")
            for key in ("due", "completed", "reminder", "sent"):
                value = item[key]
                if value:
                    fmt = "%Y-%m-%d" if key in ("due", "completed") else "%Y-%m-%d %H:%M"
                    if dt.datetime.strptime(value, fmt).strftime(fmt) != value:
                        raise ValueError("Invalid date")
    return data


def read(path):
    with path.open("rb") as stream:
        raw = stream.read(LIMIT + 1)
    if len(raw) > LIMIT:
        raise ValueError("File exceeds 16 MiB")
    return validate(json.loads(raw.decode("utf-8")))


def write(path, data):
    raw = json.dumps(validate(data), ensure_ascii=False).encode()
    if len(raw) > LIMIT:
        raise ValueError("File exceeds 16 MiB")
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as tmp:
        try:
            tmp.write(raw)
            tmp.flush()
            os.fsync(tmp.fileno())
            os.replace(tmp.name, path)
            fd = os.open(path.parent, os.O_DIRECTORY)
            try:
                os.fsync(fd)
            finally:
                os.close(fd)
        finally:
            Path(tmp.name).unlink(missing_ok=True)


class Store:
    def __init__(self, root):
        root.mkdir(parents=True, mode=0o700, exist_ok=True)
        self.lock = (root / ".lock").open("a")
        fcntl.flock(self.lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        self.path = root / "hub.json"
        self.data = read(self.path) if self.path.exists() else dict(version=1, notes=[], tasks=[])

    def backup(self):
        path = self.path.with_name(dt.datetime.now().strftime("backup-%Y%m%d-%H%M%S-%f.json"))
        write(path, self.data)
        return path.name

    def handle(self, request):
        op = request["op"]
        if op == "backup":
            return {"message": self.backup()}
        if op in ("export", "import"):
            path = Path(request["path"])
            if not path.is_absolute() or path.suffix.lower() != ".json" or path.resolve() == self.path.resolve():
                raise ValueError("Choose a separate local JSON file")
            if op == "export":
                write(path, self.data)
                return {"message": "Exported JSON"}
            data = read(path)
            name = self.backup()
            write(self.path, data)
            self.data = data
            return {"data": data, "message": "Imported · previous data in " + name}
        if op == "save":
            data = request["data"]
            write(self.path, data)
            self.data = data
            if not request.get("notify"):
                return {"saved": True}
            # Persist the delivery claim before dispatch, including across restart.
            try:
                subprocess.run(["notify-send", "--app-name=Raniel Shell", "--", "Task reminder",
                                "Open Productivity Hub to review your tasks."], timeout=5, check=True)
            except (OSError, subprocess.SubprocessError):
                return {"saved": True, "error": "Reminder unavailable. Check notify-send and Plasma."}
            return {"saved": True}
        raise ValueError("Unknown operation")


def serve():
    os.umask(0o077)
    root = Path(os.getenv("XDG_DATA_HOME") or Path.home() / ".local/share")
    try:
        store = Store(root / "raniel-shell/productivity")
    except (OSError, ValueError, RecursionError):
        print(json.dumps({"error": "Storage locked or invalid. Original data preserved."}), flush=True)
        return
    print(json.dumps({"data": store.data}, ensure_ascii=False), flush=True)
    for line in sys.stdin:
        request = {}
        try:
            request = json.loads(line)
            reply = store.handle(request)
        except (ValueError, KeyError, TypeError, OSError, RecursionError, subprocess.SubprocessError):
            reply = {"error": "Operation failed. Check file, permissions and data format."}
        reply["op"] = request.get("op") if isinstance(request, dict) else None
        print(json.dumps(reply, ensure_ascii=False), flush=True)


if __name__ == "__main__":
    serve()
