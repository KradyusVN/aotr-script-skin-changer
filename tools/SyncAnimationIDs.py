#!/usr/bin/env python3
"""Merge ZeroXVN overnight animation and mount reports using authenticated gh CLI.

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
REPORTS = {
    "AOTR_Overnight_Animations.json": "data/overnight_animation_ids.json",
    "AOTR_Overnight_Anchors.json": "data/overnight_anchors.json",
}
BODY = {"Head", "Torso", "UpperTorso", "LowerTorso", "HumanoidRootPart", "LeftHand", "RightHand",
        "LeftFoot", "RightFoot", "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm",
        "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "Left Arm", "Right Arm", "Left Leg", "Right Leg"}
CATEGORIES = {"Blades", "Accessories", "Cloaks", "Outfits", "Shirts", "Pants", "Ambiguous"}
JOINTS = {"Template", "Weld", "Motor6D", "ManualWeld", "WeldConstraint", "RigidConstraint", "Motor"}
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


def safe_path(value, maximum=1024):
    if not isinstance(value, str) or not 1 <= len(value.encode("utf-8")) <= maximum:
        raise ValueError("Invalid cosmetic path")
    if any(ord(c) < 32 or ord(c) == 127 for c in value):
        raise ValueError("Invalid cosmetic path")
    return value


def vector(value, length, positive=False):
    if not isinstance(value, list) or len(value) != length:
        raise ValueError("Invalid mount vector")
    if any(type(x) not in (float, int) or not -100 <= x <= 100 or not math.isfinite(x)
           or (positive and x <= 0) for x in value):
        raise ValueError("Invalid mount vector values")
    return value


def normalize_mount(row):
    if not isinstance(row, dict):
        raise ValueError("Mount must be an object")
    name = safe_path(row.get("accessory"), 200)
    if name.isdigit() or "preview" in name.lower() or "custom" in name.lower():
        raise ValueError("Noncanonical cosmetic name")
    for field, valid in (("category", CATEGORIES), ("body", BODY), ("rig", {"R6", "R15"}), ("jointClass", JOINTS)):
        if not isinstance(row.get(field), str) or row[field] not in valid:
            raise ValueError(f"Invalid mount {field}")
    result = {
        "accessory": name,
        "category": row["category"], "rig": row["rig"], "body": row["body"],
        "root": safe_path(row.get("root")), "attachedPart": safe_path(row.get("attachedPart")),
        "cf": vector(row.get("cf"), 12), "size": vector(row.get("size"), 3, True),
        "rootSize": vector(row.get("rootSize"), 3, True),
        "jointClass": row["jointClass"], "jointName": row["jointClass"],
        "bodyIsPart0": row.get("bodyIsPart0") is True,
        "evidence": "Observed joint rest transform" if row.get("evidence") == "Observed joint rest transform"
                    else ("Template hand-relative transform" if row["category"] == "Blades" and row.get("evidence") == "Template hand-relative transform" else "Active joint; stable body-relative transform"),
    }
    for field in ("c0", "c1", "bindCF", "modelRootCF"):
        if field in row:
            result[field] = vector(row[field], 12)
    if "modelRoot" in row:
        result["modelRoot"] = safe_path(row["modelRoot"])
        result["modelRootSize"] = vector(row.get("modelRootSize"), 3, True)
    return result


def mount_key(row):
    return tuple(row[k].lower() if k == "accessory" else row[k]
                 for k in ("category", "accessory", "rig", "body", "root", "jointClass"))


def close(a, b, tolerance):
    return len(a) == len(b) and all(abs(x-y) <= tolerance for x, y in zip(a, b))


def mount_equal(a, b):
    return (mount_key(a) == mount_key(b) and close(a["cf"], b["cf"], .06)
            and close(a["size"], b["size"], .04) and close(a["rootSize"], b["rootSize"], .04))


def mount_quality(row):
    return 4 * ("modelRootCF" in row) + 2 * ("bindCF" in row) + ("modelRoot" in row)


def merge_mounts(remote, local):
    groups = {}
    for row in remote + local:
        bucket = groups.setdefault(mount_key(row), [])
        for i, old in enumerate(bucket):
            if mount_equal(old, row):
                if mount_quality(row) > mount_quality(old):
                    bucket[i] = row
                break
        else:
            bucket.append(row)
    result = [row for key in sorted(groups) for row in groups[key]]
    if len(result) > MAX_ROWS:
        raise ValueError("Merged mount database exceeds row limit")
    return result


def parse(raw, mounts=False):
    if len(raw) > MAX_BYTES:
        raise ValueError("JSON size limit reached")
    data = json.loads(raw)
    if not isinstance(data, list) or len(data) > MAX_ROWS:
        raise ValueError("Expected a bounded JSON array")
    return [(normalize_mount if mounts else normalize)(row) for row in data]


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


def remote_database(endpoint, mounts):
    info = json.loads(gh("--method", "GET", endpoint, "-f", f"ref={BRANCH}"))
    if info.get("type") != "file" or not info.get("sha"):
        raise ValueError("Remote database missing or not a file; refusing to overwrite")
    if info.get("size", 0) > MAX_BYTES:
        raise ValueError("Remote database exceeds size limit")
    if info.get("encoding") == "base64" and info.get("content"):
        raw = base64.b64decode(info["content"])
    else:
        raw = gh("--method", "GET", "-H", "Accept: application/vnd.github.raw+json", endpoint, "-f", f"ref={BRANCH}").encode("utf-8")
    return info["sha"], parse(raw, mounts)


def sync(raw, filename):
    mounts = filename == "AOTR_Overnight_Anchors.json"
    endpoint = f"repos/{REPO}/contents/{REPORTS[filename]}"
    local = parse(raw, mounts)
    sha, remote = remote_database(endpoint, mounts)
    result = merge_mounts(remote, local) if mounts else merge(remote, local)
    old = merge_mounts([], remote) if mounts else sorted(remote, key=key)
    if result == old:
        print(f"[SYNC] {filename}: no changes. {len(remote)} records.", flush=True)
        return
    if mounts:
        added = len(result) - len(old)
        improved = sum(row not in old for row in result) - added
    else:
        previous = {key(row): row for row in remote}
        added = sum(key(row) not in previous for row in result)
        improved = sum(key(row) in previous and row != previous[key(row)] for row in result)
    payload = (json.dumps(result, ensure_ascii=False, indent=2, allow_nan=False) + "\n").encode("utf-8")
    if len(payload) > MAX_BYTES:
        raise ValueError("Merged JSON exceeds size limit")
    # SHA prevents clobbering a concurrent writer. Retry on the next interval.
    gh("--method", "PUT", endpoint, "--input", "-", payload={
        "message": f"Cosmetic {filename}: {added} new, {improved} improved",
        "content": base64.b64encode(payload).decode("ascii"),
        "sha": sha,
        "branch": BRANCH,
    })
    print(f"[SYNC] {filename}: published {added} new / {improved} improved. Total: {len(result)}.", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("file", type=Path, help="Executor workspace folder or path to AOTR_Overnight_Animations.json")
    parser.add_argument("--interval", type=int, default=60, help="Seconds between sync attempts (minimum 30)")
    parser.add_argument("--once", action="store_true", help="Sync once and exit")
    args = parser.parse_args()
    if not shutil.which("gh"):
        parser.error("Install GitHub CLI and run gh auth login first")
    if args.file.name in REPORTS:
        workspace = args.file.parent
    elif args.file.is_dir():
        workspace = args.file
    else:
        parser.error("Select the existing executor workspace folder or either scanner JSON path")
    print(f"Publishing validated animation IDs and mounts to {REPO}/data. Ctrl+C stops.", flush=True)
    last = {}
    while True:
        failed = False
        found = False
        for filename in REPORTS:
            source = workspace / filename
            if not source.is_file():
                continue
            found = True
            try:
                if source.stat().st_size > MAX_BYTES:
                    raise ValueError("Local file exceeds size limit")
                raw = source.read_bytes()
                if raw != last.get(filename):
                    sync(raw, filename)
                    last[filename] = raw
            except (OSError, ValueError, RuntimeError, subprocess.SubprocessError) as error:
                print(f"[WAIT] {filename}: {error}. Existing GitHub data preserved.", flush=True)
                failed = True
        if args.once:
            return int(failed or not found)
        time.sleep(max(30, args.interval))


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except KeyboardInterrupt:
        print("\nSync stopped.")
