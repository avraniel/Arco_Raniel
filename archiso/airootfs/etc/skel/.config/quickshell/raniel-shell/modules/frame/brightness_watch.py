#!/usr/bin/env python3
"""Emit normalized backlight brightness changes on stdout. Exits immediately if no backlight exists."""
import json
from pathlib import Path
import sys
import time


def find_backlight():
    root = Path('/sys/class/backlight')
    if not root.is_dir():
        return None
    for entry in sorted(root.iterdir()):
        cur = entry / 'brightness'
        mx = entry / 'max_brightness'
        if cur.is_file() and mx.is_file():
            return cur, mx
    return None


def read_percent(cur, mx):
    try:
        value = int(cur.read_text(encoding='utf-8').strip())
        maximum = int(mx.read_text(encoding='utf-8').strip())
        if maximum <= 0:
            return None
        return max(0, min(100, round(value * 100 / maximum)))
    except (OSError, ValueError):
        return None


def main():
    found = find_backlight()
    if found is None:
        return 0
    cur, mx = found
    last = read_percent(cur, mx)
    while True:
        time.sleep(0.35)
        pct = read_percent(cur, mx)
        if pct is not None and pct != last:
            last = pct
            print(json.dumps({'kind': 'brightness', 'percent': pct}), flush=True)


if __name__ == '__main__':
    try:
        sys.exit(main())
    except KeyboardInterrupt:
        sys.exit(0)
