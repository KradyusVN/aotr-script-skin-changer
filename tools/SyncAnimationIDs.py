#!/usr/bin/env python3
"""Merge a ZeroXVN overnight JSON report into GitHub using authenticated gh CLI.

Usage:
    python SyncAnimationIDs.py "C:\\path\\to\\workspace\\AOTR_Overnight_Animations.json"
    python SyncAnimationIDs.py report.json --once

This publishes only validated cosmetic metadata, not account information.
Authenticate separately with gh auth login. No token is embedded or requested.
"""
import argparse
import base64
import json
import math
import re
import shutil
import subprocess
import time
from pathlib import Path

REPO = "KradyusVN/aotr-script-skin-changer"
BRANCH = "main"
REMOTE = "data/overnight_animation_ids.json"
ENDPOINT = f"repos/{REPO}/contents/{REMOTE}"
MAX_BYTES = 4_000_000
MAX_ROWS = 10_000
PRIORITIES = {"Core", "Idle", "Movement", "Action", "Action2", "Action3", "Action4", "Unknown"}
EVIDENCE = {"previously_observed", "template", "playing_track"}


def number(value, default, low, high):
    if type(value) in (int, float) and low <= value <= high and math.isfinite(value):
        return value
    return default


def normalize(row):
    if not isinstance(row, dict):
        raise ValueError("Record must be an object")
    name, aid = row.get("accessory"), row.get("id")
    if not isinstance(name, str) or not 1 <= len(name.encode("utf-8")) <= 200:
        raise ValueError("Invalid cosmetic name")
    if any(ord(c) < 32 or ord(c) == 127 for c in name) or name.isdigit():
        raise ValueError("Invalid cosmetic name")
    if "preview" in name.lower() or "custom" in name.lower():
        raise ValueError("Noncanonical cosmetic name")
    if not isinstance(aid, str) or not re.fullmatch(r"rbxassetid://[0-9]{1,24}", aid):
        raise ValueError("Invalid animation ID")
    if int(aid.split("//")[1]) == 0:
        raise ValueError("Invalid zero animation ID")
    priority = row.get("priority")
    evidence = row.get("evidence")
    result = {
        "accessory": name,
        "id": aid,
        "speed": number(row.get("speed"), 1, 0, 20),
        "length": number(row.get("length"), 0, 0, 999.999),
        "priority": priority if isinstance(priority, str) and priority in PRIORITIES else "Unknown",
        "evidence": evidence if isinstance(evidence, str) and evidence in EVIDENCE else "previously_observed",
    }
    if type(row.get("looped")) is bool:
        result["looped"] = row["looped"]
    return result


def parse(raw):
    if len(raw) > MAX_BYTES:
        raise ValueError("JSON size limit reached")
    data = json.loads(raw)
    if not isinstance(data, list) or len(data) > MAX_ROWS:
        raise ValueError("Expected a bounded JSON array")
    return [normalize(row) for row in data]


def key(row):
    return (row["accessory"].lower(), row["id"])


def quality(row):
    evidence = {"playing_track": 8, "previously_observed": 4, "template": 0}
    return evidence[row["evidence"]] + 16 * (row["length"] > 0) + 2 * (row["priority"] != "Unknown") + ("looped" in row)


def merge(remote, local):
    index = {}
    for row in remote + local:
        k = key(row)
        if k not in index or quality(row) > quality(index[k]):
            index[k] = row
    if len(index) > MAX_ROWS:
        raise ValueError("Merged database exceeds row limit")
    return [index[k] for k in sorted(index)]


def gh(*args, payload=None):
    run = subprocess.run(
        ["gh", "api", *args],
        input=None if payload is None else json.dumps(payload),
        text=True, encoding="utf-8", capture_output=True, timeout=90,
    )
    if run.returncode:
        # Do not print credentials, local file contents, or request payloads.
        raise RuntimeError("GitHub CLI request failed; check gh auth status and repository write permission")
    return run.stdout


def remote_database():
    info = json.loads(gh("--method", "GET", ENDPOINT, "-f", f"ref={BRANCH}"))
    if info.get("type") != "file" or not info.get("sha"):
        raise ValueError("Remote database missing or not a file; refusing to overwrite")
    if info.get("size", 0) > MAX_BYTES:
        raise ValueError("Remote database exceeds size limit")
    if info.get("encoding") == "base64" and info.get("content"):
        raw = base64.b64decode(info["content"])
    else:
        raw = gh("--method", "GET", "-H", "Accept: application/vnd.github.raw+json", ENDPOINT, "-f", f"ref={BRANCH}").encode("utf-8")
    return info["sha"], parse(raw)


def sync(raw):
    local = parse(raw)
    sha, remote = remote_database()
    result = merge(remote, local)
    if result == sorted(remote, key=key):
        print(f"[SYNC] No changes. {len(remote)} records.", flush=True)
        return
    previous = {key(row): row for row in remote}
    added = sum(key(row) not in previous for row in result)
    improved = sum(key(row) in previous and row != previous[key(row)] for row in result)
    payload = (json.dumps(result, ensure_ascii=False, indent=2, allow_nan=False) + "\n").encode("utf-8")
    if len(payload) > MAX_BYTES:
        raise ValueError("Merged JSON exceeds size limit")
    # SHA prevents clobbering a concurrent writer. Retry on the next interval.
    gh("--method", "PUT", ENDPOINT, "--input", "-", payload={
        "message": f"Animation scanner: {added} new, {improved} improved",
        "content": base64.b64encode(payload).decode("ascii"),
        "sha": sha,
        "branch": BRANCH,
    })
    print(f"[SYNC] Published {added} new / {improved} improved. Total: {len(result)}.", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("file", type=Path, help="AOTR_Overnight_Animations.json in the executor workspace")
    parser.add_argument("--interval", type=int, default=60, help="Seconds between sync attempts (minimum 30)")
    parser.add_argument("--once", action="store_true", help="Sync once and exit")
    args = parser.parse_args()
    if not shutil.which("gh"):
        parser.error("Install GitHub CLI and run gh auth login first")
    if args.file.name != "AOTR_Overnight_Animations.json":
        parser.error("Select the scanner's AOTR_Overnight_Animations.json file")
    print(f"Publishing validated cosmetic metadata to {REPO}/{REMOTE}. Ctrl+C stops.", flush=True)
    last = None
    while True:
        try:
            if args.file.stat().st_size > MAX_BYTES:
                raise ValueError("Local file exceeds size limit")
            raw = args.file.read_bytes()
            if raw != last:
                sync(raw)
                last = raw
        except (OSError, ValueError, RuntimeError, subprocess.SubprocessError) as error:
            print(f"[WAIT] {error}. Existing GitHub data preserved.", flush=True)
            if args.once:
                return 1
        if args.once:
            return 0
        time.sleep(max(30, args.interval))


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except KeyboardInterrupt:
        print("\nSync stopped.")
