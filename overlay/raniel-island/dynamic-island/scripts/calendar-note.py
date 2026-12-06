#!/usr/bin/env python3
"""Local calendar note editor. Standard-library only; notes never leave the device."""
import datetime
import json
import os
import pathlib
import sqlite3
import sys
import tkinter as tk
from tkinter import messagebox


def cli(action, day, body=None):
    day = datetime.date.fromisoformat(day).isoformat()
    data_dir = pathlib.Path(os.environ.get('XDG_DATA_HOME', pathlib.Path.home() / '.local/share')) / 'raniel-island'
    db = data_dir / 'calendar-notes.sqlite3'
    if action == 'load' and not db.exists():
        print(json.dumps({'day': day, 'body': ''}), flush=True)
        return
    data_dir.mkdir(parents=True, exist_ok=True, mode=0o700)
    with sqlite3.connect(db) as con:
        con.execute('CREATE TABLE IF NOT EXISTS notes (day TEXT PRIMARY KEY, body TEXT NOT NULL)')
        if action == 'load':
            row = con.execute('SELECT body FROM notes WHERE day=?', (day,)).fetchone()
            print(json.dumps({'day': day, 'body': row[0] if row else ''}), flush=True)
        elif action == 'save':
            if body and body.strip():
                con.execute('INSERT INTO notes(day,body) VALUES(?,?) ON CONFLICT(day) DO UPDATE SET body=excluded.body', (day, body))
            else:
                con.execute('DELETE FROM notes WHERE day=?', (day,))
        elif action == 'delete':
            con.execute('DELETE FROM notes WHERE day=?', (day,))
    db.chmod(0o600)


def reminder_cli(action, day=None, enabled=None, clock=None):
    import subprocess
    data_dir = pathlib.Path(os.environ.get('XDG_DATA_HOME', pathlib.Path.home() / '.local/share')) / 'raniel-island'
    db = data_dir / 'calendar-notes.sqlite3'
    if action == 'get' and not db.exists():
        print(json.dumps({'enabled': False, 'time': '09:00'}), flush=True)
        return
    if action == 'check' and not db.exists():
        return
    data_dir.mkdir(parents=True, exist_ok=True, mode=0o700)
    with sqlite3.connect(db, timeout=10) as con:
        con.execute('CREATE TABLE IF NOT EXISTS notes (day TEXT PRIMARY KEY, body TEXT NOT NULL)')
        con.execute('CREATE TABLE IF NOT EXISTS reminders (day TEXT PRIMARY KEY, enabled INTEGER NOT NULL, clock TEXT NOT NULL, delivered_at TEXT)')
        if action == 'get':
            day = datetime.date.fromisoformat(day).isoformat()
            row = con.execute('SELECT enabled,clock FROM reminders WHERE day=?', (day,)).fetchone()
            print(json.dumps({'enabled': bool(row[0]), 'time': row[1]} if row else {'enabled': False, 'time': '09:00'}), flush=True)
        elif action == 'set':
            day = datetime.date.fromisoformat(day).isoformat()
            datetime.datetime.strptime(clock, '%H:%M')
            if len(clock) != 5 or clock[2] != ':':
                raise ValueError('Time must be HH:MM')
            con.execute('INSERT INTO reminders(day,enabled,clock,delivered_at) VALUES(?,?,?,NULL) ON CONFLICT(day) DO UPDATE SET enabled=excluded.enabled, clock=excluded.clock, delivered_at=NULL', (day, int(enabled), clock))
            print(json.dumps({'enabled': bool(enabled), 'time': clock}), flush=True)
        elif action == 'check':
            now = datetime.datetime.now().strftime('%Y-%m-%d %H:%M')
            # Mark delivered transactionally before invoking notify-send, preventing duplicate alerts.
            rows = con.execute("SELECT r.day,r.clock,COALESCE(n.body,'') FROM reminders r LEFT JOIN notes n ON n.day=r.day WHERE r.enabled=1 AND r.delivered_at IS NULL AND (r.day || ' ' || r.clock)<=?", (now,)).fetchall()
            for date, when, body in rows:
                updated = con.execute('UPDATE reminders SET delivered_at=? WHERE day=? AND delivered_at IS NULL', (now, date)).rowcount
                if updated:
                    try:
                        subprocess.run(['notify-send', '--app-name=Raniel Island', 'Calendar reminder · ' + date + ' ' + when, (body[:180] if body.strip() else 'Scheduled reminder')], timeout=5, check=False)
                    except (OSError, subprocess.TimeoutExpired) as exc:
                        print('Notification delivery unavailable: ' + str(exc), file=sys.stderr)
    db.chmod(0o600)


def main():
    if len(sys.argv) >= 2 and sys.argv[1] in ('--reminder-get', '--reminder-set', '--reminder-check'):
        action = sys.argv[1].removeprefix('--reminder-')
        if action == 'check' and len(sys.argv) == 2:
            reminder_cli('check'); return
        if action == 'get' and len(sys.argv) == 3:
            reminder_cli('get', sys.argv[2]); return
        if action == 'set' and len(sys.argv) == 5:
            reminder_cli('set', sys.argv[2], sys.argv[3] == '1', sys.argv[4]); return
        raise SystemExit('Invalid reminder arguments')
    if len(sys.argv) >= 3 and sys.argv[1] in ("--load", "--save", "--delete"):
        action = sys.argv[1][2:]
        if len(sys.argv) != (4 if action == "save" else 3):
            raise SystemExit("Invalid calendar note arguments")
        cli(action, sys.argv[2], sys.argv[3] if action == "save" else None)
        return
    if len(sys.argv) == 3 and sys.argv[1] == '--list':
        month = sys.argv[2]
        try:
            year, number = month.split('-')
            if len(year) != 4 or len(number) != 2 or not (1 <= int(number) <= 12):
                raise ValueError('Invalid month')
            datetime.date(int(year), int(number), 1)
        except (ValueError, TypeError):
            raise SystemExit('Usage: calendar-note.py --list YYYY-MM')
        data_dir = pathlib.Path(os.environ.get('XDG_DATA_HOME', pathlib.Path.home() / '.local/share')) / 'raniel-island'
        db = data_dir / 'calendar-notes.sqlite3'
        days = []
        if db.exists():
            with sqlite3.connect(db) as con:
                days = [row[0] for row in con.execute(
                    'SELECT day FROM notes WHERE day LIKE ? AND TRIM(body) != ?',
                    (month + '-%', '')
                )]
        print(json.dumps({'month': month, 'days': days}), flush=True)
        return
    if len(sys.argv) != 2:
        raise SystemExit('Usage: calendar-note.py YYYY-MM-DD')
    day = datetime.date.fromisoformat(sys.argv[1]).isoformat()
    data_dir = pathlib.Path(os.environ.get('XDG_DATA_HOME', pathlib.Path.home() / '.local/share')) / 'raniel-island'
    data_dir.mkdir(parents=True, exist_ok=True, mode=0o700)
    db = data_dir / 'calendar-notes.sqlite3'
    with sqlite3.connect(db) as con:
        con.execute('CREATE TABLE IF NOT EXISTS notes (day TEXT PRIMARY KEY, body TEXT NOT NULL)')
        row = con.execute('SELECT body FROM notes WHERE day=?', (day,)).fetchone()
    if db.exists():
        db.chmod(0o600)
    window = tk.Tk()
    window.title('Raniel Island · Daily Note')
    window.geometry('460x350')
    window.configure(bg='#10131b')
    window.attributes('-topmost', True)
    label = tk.Label(window, text=datetime.date.fromisoformat(day).strftime('%A, %d %B %Y'), bg='#10131b', fg='#f1f5f9', font=('Sans', 16, 'bold'))
    label.pack(anchor='w', padx=22, pady=(20, 12))
    editor = tk.Text(window, bg='#1b2230', fg='#f8fafc', insertbackground='#f8fafc', relief='flat', wrap='word', font=('Sans', 11), padx=12, pady=12)
    editor.pack(fill='both', expand=True, padx=22)
    editor.insert('1.0', row[0] if row else '')
    buttons = tk.Frame(window, bg='#10131b')
    buttons.pack(fill='x', padx=22, pady=18)

    def save():
        body = editor.get('1.0', 'end-1c')
        with sqlite3.connect(db) as con:
            if body.strip():
                con.execute('INSERT INTO notes(day,body) VALUES(?,?) ON CONFLICT(day) DO UPDATE SET body=excluded.body', (day, body))
            else:
                con.execute('DELETE FROM notes WHERE day=?', (day,))
        db.chmod(0o600)
        window.destroy()

    def delete():
        if messagebox.askyesno('Delete note', 'Delete the note for this date?', parent=window):
            editor.delete('1.0', 'end')
            save()

    tk.Button(buttons, text='Delete', command=delete, bg='#342027', fg='#ff9b9b', relief='flat', padx=14, pady=8).pack(side='left')
    tk.Button(buttons, text='Save note', command=save, bg='#2563eb', fg='white', relief='flat', padx=18, pady=8).pack(side='right')
    editor.focus_set()
    window.mainloop()


if __name__ == '__main__':
    main()
