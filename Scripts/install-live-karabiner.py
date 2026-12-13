#!/usr/bin/env python3
"""Replace only the selected profile's contiguous Agentic Mouse rule block."""

from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import socket
import tempfile
import time


PREFIX = "Agentic Mouse — "
RUNTIME_MODES_DESCRIPTION = "Agentic Mouse — Modes (expiring, exact-device)"
MOUSE_SOURCES = ("corsair", "razer")


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def agentic(rule: object) -> bool:
    return (
        isinstance(rule, dict)
        and isinstance(rule.get("description"), str)
        and rule["description"].startswith(PREFIX)
    )


def selected_rules(document: dict, initialize: bool = False) -> list[dict]:
    profiles = [profile for profile in document.get("profiles", []) if profile.get("selected")]
    if len(profiles) != 1:
        raise ValueError(f"expected one selected profile, found {len(profiles)}")
    profile = profiles[0]
    if initialize:
        profile.setdefault("complex_modifications", {}).setdefault("rules", [])
    rules = profile.get("complex_modifications", {}).get("rules")
    if not isinstance(rules, list):
        raise ValueError("selected profile has no complex-modification rule list")
    return rules


def close_runtime_modes() -> None:
    socket_path = Path(
        f"/Library/Application Support/org.pqrs/tmp/user/{os.geteuid()}/"
        "user_command_receiver.sock"
    )
    if not socket_path.exists():
        raise RuntimeError("Agentic Mouse must own its command socket before a live reload")
    with socket.socket(socket.AF_UNIX, socket.SOCK_DGRAM) as command_socket:
        for source in MOUSE_SOURCES:
            command_socket.sendto(
                json.dumps(
                    {
                        "command": "agentic_mouse_mode_picker",
                        "action": "close",
                        "source": source,
                        "physical_cell": 10,
                        "phase": "press",
                    },
                    separators=(",", ":"),
                ).encode(),
                str(socket_path),
            )
    time.sleep(0.1)  # A Karabiner reload can erase the lease while its HUD is still open, so close both app coordinators even when no lease remains. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)
    print(f"closed Agentic Mouse runtime modes before reload: {', '.join(MOUSE_SOURCES)}")


def resolve_recording_endpoints(rules: list[dict], home: Path) -> None:
    """Karabiner 17 sends to a literal socket path. Expand only our paired commands."""
    for rule in rules:
        for manipulator in rule.get("manipulators", []):
            for edge in ("to", "to_after_key_up"):
                for event in manipulator.get(edge, []):
                    command = event.get("send_user_command", {})
                    if command.get("payload", {}).get("action") != "primaryRecordingMouse":
                        continue
                    path = command.get("endpoint", "")
                    if not path.startswith("~/") or ".." in Path(path).parts:
                        raise ValueError("invalid Agent Flow endpoint")
                    resolved = str(home / path[2:])
                    if len(os.fsencode(resolved)) >= 104:  # Darwin sockaddr_un.sun_path
                        raise ValueError("Agent Flow endpoint exceeds the macOS socket path limit")
                    command["endpoint"] = resolved


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--live", type=Path, required=True)
    parser.add_argument("--generated", type=Path, required=True)
    parser.add_argument("--expected-live-sha256", required=True)
    parser.add_argument("--backup", type=Path, required=True)
    parser.add_argument("--apply", action="store_true")
    parser.add_argument("--initialize", action="store_true", help="Insert the complete runtime block on a profile with no Agentic Mouse rules")
    args = parser.parse_args()

    actual_before = sha256(args.live)
    if actual_before != args.expected_live_sha256:
        raise SystemExit(
            f"live Karabiner changed: expected {args.expected_live_sha256}, got {actual_before}"
        )

    live = json.loads(args.live.read_text())
    generated = json.loads(args.generated.read_text())
    generated_rules = generated.get("rules")
    if not isinstance(generated_rules, list) or not generated_rules:
        raise SystemExit("generated runtime contains no rules")
    if not all(agentic(rule) for rule in generated_rules):
        raise SystemExit("generated runtime contains a non-Agentic rule")
    if sum(rule.get("description") == RUNTIME_MODES_DESCRIPTION for rule in generated_rules) != 1:
        raise SystemExit(
            "generated candidate must contain exactly one runtime Modes rule; "
            "use Karabiner/generated/agentic-mouse-runtime.json"
        )

    resolve_recording_endpoints(generated_rules, Path.home())
    rules = selected_rules(live, initialize=args.initialize)
    indices = [index for index, rule in enumerate(rules) if agentic(rule)]
    if args.initialize and indices:
        raise SystemExit("Agentic Mouse rules already exist; omit --initialize to update them")
    if not indices and not args.initialize:
        raise SystemExit("selected profile contains no existing Agentic Mouse block")
    expected_indices = list(range(indices[0], indices[-1] + 1)) if indices else []
    if indices != expected_indices:
        raise SystemExit("existing Agentic Mouse rules are not one contiguous block")

    non_agentic_before = [rule for rule in rules if not agentic(rule)]
    start = indices[0] if indices else 0
    end = indices[-1] + 1 if indices else 0
    rules[start:end] = generated_rules
    if [rule for rule in rules if not agentic(rule)] != non_agentic_before:
        raise SystemExit("candidate changed a non-Agentic rule")

    print(
        f"candidate replaces {len(indices)} Agentic rules with {len(generated_rules)}; "
        f"preserves {len(non_agentic_before)} non-Agentic rules"
    )
    if not args.apply:
        print("dry run only")
        return 0
    if args.backup.exists():
        raise SystemExit(f"refusing to overwrite backup: {args.backup}")

    if not args.initialize:  # A first installation has no runtime rules or command receiver yet; updates still close both live coordinators before reloading.
        close_runtime_modes()
    args.backup.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(args.live, args.backup)
    mode = args.live.stat().st_mode
    serialized = json.dumps(live, indent=4, ensure_ascii=False) + "\n"
    descriptor, temporary_name = tempfile.mkstemp(
        prefix=".agentic-mouse-karabiner-",
        suffix=".json",
        dir=args.live.parent,
    )
    temporary = Path(temporary_name)
    try:
        with os.fdopen(descriptor, "w", encoding="utf-8") as stream:
            stream.write(serialized)
            stream.flush()
            os.fsync(stream.fileno())
        os.chmod(temporary, mode)
        if sha256(args.live) != args.expected_live_sha256:
            raise SystemExit("live Karabiner changed during candidate construction")
        os.replace(temporary, args.live)
    finally:
        temporary.unlink(missing_ok=True)

    print(f"before={actual_before}")
    print(f"after={sha256(args.live)}")
    print(f"backup={args.backup}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
