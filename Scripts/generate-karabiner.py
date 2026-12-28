#!/usr/bin/env python3
"""Build Karabiner complex modifications from named semantic action sources."""

from __future__ import annotations

import argparse
import copy
import json
import re
import sys
from collections import defaultdict
from pathlib import Path
from typing import Any


ROOT = Path(__file__).resolve().parents[1]
DEFAULT_ACTIONS = ROOT / "Karabiner" / "actions"
DEFAULT_BINDINGS = ROOT / "Karabiner" / "bindings" / "bindings.json"
DEFAULT_OUTPUT = ROOT / "Karabiner" / "generated" / "agentic-mouse.json"
DEFAULT_RUNTIME_OUTPUT = (
    ROOT / "Karabiner" / "generated" / "agentic-mouse-runtime.json"
)
DEFAULT_CATALOG = ROOT / "Karabiner" / "generated" / "action-catalog.json"

ACTION_ID = re.compile(r"^[a-z][a-z0-9]*(?:-[a-z0-9]+)*$")
VARIABLE_NAME = re.compile(r"^[a-z][a-z0-9_]*$")
MAXIMUM_LEASE_WINDOW_MILLISECONDS = 15_000
MODE_PAGE_UTILITY = 1
MODE_PAGE_KEYS = 2
MODE_PAGE_APP_SELECTOR = 3
MODE_PAGE_APP_SPECIFIC = 4
MODE_PAGE_KEYPAD = 5
MODE_PAGE_EXTRA_UTILITIES = 6
MODE_PAGE_CHROME_WEBSITES = 7
APP_SELECTOR_TARGET_CELLS = set(range(1, 13)) - {10}
APP_SELECTION_AUTOMATIC = 0
APP_SELECTION_CODEX = 1
APP_SELECTION_OTHER = 2
APP_SELECTION_CHROME = 3
APP_SELECTION_VSCODE = 4
CODEX_SELECTOR_PHYSICAL_CELL = 1
CHROME_SELECTOR_PHYSICAL_CELL = 4
VSCODE_SELECTOR_PHYSICAL_CELL = 7


def codex_cell(name: str) -> int:
    """Use CodexMode's literal cell for the native rule or fail generation. — GPT-6.3 Astra"""
    source = ROOT / "Sources/ScimitarKit/App/CodexMode.swift"
    matches = re.findall(
        rf"^[ \t]*public static let {re.escape(name)} = PhysicalCell\(rawValue: ([1-9]|1[0-2])\)!$",
        source.read_text(encoding="utf-8"), re.MULTILINE,
    )
    if len(matches) != 1:
        raise ValueError(f"Expected one physical cell for {name} in {source.name}")
    return int(matches[0])


CODEX_SIDE_CHAT_PHYSICAL_CELL = codex_cell("sideChatCell")
CODEX_CLOSE_TAB_PHYSICAL_CELL = codex_cell("closeTabCell")
CODEX_VOICE_PHYSICAL_CELL = 12
CODEX_BUNDLE_IDENTIFIERS = [r"^com\.openai\.codex$"]
KEYS_MODE_OUTPUT_BY_PHYSICAL_CELL = {
    1: {"key_code": "left_arrow", "repeat": False},
    2: {"key_code": "left_shift", "repeat": True},  # Native key-up follows physical release.
    3: {"key_code": "z", "modifiers": ["left_command"], "repeat": False},
    4: {"key_code": "down_arrow", "repeat": False},
    5: {"key_code": "up_arrow", "repeat": False},
    7: {"key_code": "right_arrow", "repeat": False},
    8: {"key_code": "spacebar", "repeat": False},
    11: {"key_code": "delete_or_backspace", "repeat": False},
    12: {"key_code": "s", "modifiers": ["left_command"], "repeat": False},
}
RAZER_KEYS_MODE_OUTPUT_OVERRIDES = {
    1: {"key_code": "right_arrow", "repeat": False},
    7: {"key_code": "left_arrow", "repeat": False},
}
OUTPUT_FIELDS = {
    "to",
    "to_after_key_up",
    "to_delayed_action",
    "to_if_alone",
    "to_if_held_down",
}
EXTERNAL_OUTPUT_FIELDS = {
    "consumer_key_code",
    "key_code",
    "mouse_key",
    "pointing_button",
    "select_input_source",
    "send_user_command",
    "shell_command",
    "software_function",
    "sticky_modifier",
}
FORBIDDEN_ACTION_FIELDS = {"from", "type", "manipulator", "manipulators"}
BINDING_VARIABLE_PLACEHOLDER = "$binding_variable"
VSCODE_LEGACY_STAGE_FLAG = "agentic_mouse_vscode_legacy_stage_chords_enabled"
VSCODE_EYES_BEGIN_EXPIRY = "agentic_mouse_vscode_eyes_begin_v2_expires_at"
VSCODE_EYES_BEGIN_V1_EXPIRY = "agentic_mouse_vscode_eyes_begin_expires_at"


def vscode_hold_templates(
    binding: dict[str, Any], output_context: list[dict[str, Any]] | None = None
) -> list[dict[str, Any]]:
    """Send owned edges; the existing native classifier owns timing. — GPT-6.1 Sol"""
    source = binding["id"].split("-", 1)[0]
    cell = 8 if "next" in binding["action"] else 5
    pending = f"agentic_mouse_{source}_vscode_hold_{cell}"
    frontmost = {"type": "frontmost_application_if", "bundle_identifiers": [r"^com\.microsoft\.VSCode(?:Insiders)?$"]}
    output_conditions = [frontmost] + (copy.deepcopy(output_context) if output_context is not None else [
        {"type": "expression_unless", "expression": _active_expression(f"agentic_mouse_mode_picker_{source}_expires_at")}
    ])
    # Keep the selected down's terminal edge across page/lease changes. The
    # global secure adapter rechecks the unlocked lease at every output.
    # Found by GPT-6.1 Sol. Fixed by GPT-6.1 Sol.
    release_conditions = [frontmost] + [copy.deepcopy(c) for c in (output_context or []) if c["type"] == "device_if"]
    enabled = [frontmost, {"type": "variable_unless", "name": VSCODE_LEGACY_STAGE_FLAG, "value": 1}]
    scope = "enteredVSCode" if output_context is not None else "defaultLayer"

    def edge(event: str, eyes: bool, conditions: list[dict[str, Any]]) -> dict[str, Any]:
        return {"send_user_command": {"payload": {
            "command": "agentic_mouse_vscode_navigation", "source": source,
            "direction": "next" if cell == 8 else "previous", "event": event,
            "scope": scope, "initialEyes": eyes,
        }}, "repeat": False, "conditions": copy.deepcopy(conditions)}

    if "-while-" in binding["action"]:
        return [{"conditions": enabled + [{"type": "expression_if", "expression": f"{pending} == 1 or {pending} == 3"}],
                 "to": [edge("cancel", False, output_conditions),
                        {"set_variable": {"name": pending, "value": 3}}]}]

    # This bit routes only physical partners/releases. It never represents a
    # readiness deadline. No CLI write can race a release and rearm a new hold.
    # Native immediate Eyes has no timer; legacy tap opts into its existing one.
    # Found by Claude Opus 5.5 + GPT-6.1 Sol. Fixed by GPT-6.1 Sol.
    lifecycle = {"conditions": enabled,
        "to": [{"set_variable": {"name": pending, "value": 1}}, edge("press", False, output_conditions)],
        "to_after_key_up": [edge("release", False, release_conditions),
                            {"set_variable": {"name": pending, "value": 0}}]}
    modern = copy.deepcopy(lifecycle)
    gate = _active_expression(VSCODE_EYES_BEGIN_EXPIRY)
    if source == "corsair":
        gate = f"({gate}) or ({_active_expression(VSCODE_EYES_BEGIN_V1_EXPIRY)})"
    lifecycle["conditions"].append({"type": "expression_unless", "expression": gate})
    modern["conditions"].append({"type": "expression_if", "expression": gate})
    modern["to"][1]["send_user_command"]["payload"]["initialEyes"] = True
    modern["to_after_key_up"][0]["send_user_command"]["payload"]["initialEyes"] = True
    return [lifecycle, modern]


def vscode_preview_partner_template(binding: dict[str, Any]) -> dict[str, Any] | None:
    """An adjacent tap toggles preview mode without replacing the stage wheel."""
    partners = {
        "corsair-side-09-keys-mode": ("corsair", 8, "next"),
        "corsair-side-06-youtube-scrub-wheel": ("corsair", 5, "previous"),
        "razer-side-07-keys-mode": ("razer", 8, "next"),
        "razer-side-04-youtube-scrub-wheel": ("razer", 5, "previous"),
    }
    partner = partners.get(binding["id"])
    if partner is None:
        return None
    source, cell, direction = partner
    pending = f"agentic_mouse_{source}_vscode_hold_{cell}"
    def modifier_command() -> dict[str, Any]:
        return {
            "send_user_command": {"payload": {
                "command": "agentic_mouse_vscode_stage_preview_modifier",
                "source": source,
                "event": "toggle",
            }},
            "repeat": False,
        }
    return {
        "conditions": [
            {"type": "frontmost_application_if", "bundle_identifiers": [r"^com\.microsoft\.VSCode(?:Insiders)?$"]},
            {"type": "variable_unless", "name": VSCODE_LEGACY_STAGE_FLAG, "value": 1},
            {"type": "expression_if", "expression": f"{pending} == 1 or {pending} == 2"},
        ],
        "to": [
            modifier_command(),
            {
                "send_user_command": {"payload": {
                    "command": "agentic_mouse_vscode_stage_preview",
                    "source": source,
                    "direction": direction,
                }},
                "repeat": False,
            },
        ],
    }


def enter_templates(binding: dict[str, Any]) -> list[dict[str, Any]]:
    """Defer plain Enter until release so Command can arrive in either order."""
    source = binding["id"].split("-", 1)[0]
    enter_held = f"agentic_mouse_{binding['id'].replace('-', '_')}_pending"
    command_held = f"agentic_mouse_{source}_default_command_held"
    return [{
        "to": [
            {"set_variable": {"name": enter_held, "value": 1}},
            {"key_code": "return_or_enter", "modifiers": ["left_command"], "repeat": False,
             "conditions": [{"type": "variable_if", "name": command_held, "value": 1}]},
            {"set_variable": {"name": enter_held, "value": 2},
             "conditions": [{"type": "variable_if", "name": command_held, "value": 1}]},
        ],
        "to_after_key_up": [
            {"key_code": "return_or_enter", "repeat": False,
             "conditions": [{"type": "variable_if", "name": enter_held, "value": 1}]},
            {"set_variable": {"name": enter_held, "value": 0}},
        ],
    }]


class GenerationError(ValueError):
    """Raised when a source file cannot safely produce a Karabiner rule."""


def _json_text(value: Any) -> str:
    return json.dumps(value, indent=2, ensure_ascii=False) + "\n"


def _load_json(path: Path) -> Any:
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except FileNotFoundError as error:
        raise GenerationError(f"missing file: {path}") from error
    except json.JSONDecodeError as error:
        raise GenerationError(f"invalid JSON in {path}: {error}") from error


def _load_action(path: Path, actions_root: Path) -> dict[str, Any]:
    text = path.read_text(encoding="utf-8")
    first_content = next((line.strip() for line in text.splitlines() if line.strip()), "")
    if not first_content.startswith("//"):
        raise GenerationError(f"{path}: first content line must be a behavior comment")

    json_lines = [
        line for line in text.splitlines() if not line.lstrip().startswith("//")
    ]
    try:
        action = json.loads("\n".join(json_lines))
    except json.JSONDecodeError as error:
        raise GenerationError(f"invalid JSONC in {path}: {error}") from error

    if not isinstance(action, dict):
        raise GenerationError(f"{path}: action must be an object")
    for field in ("id", "title", "description"):
        if field not in action:
            raise GenerationError(f"{path}: missing {field}")

    action_id = action["id"]
    if not isinstance(action_id, str) or not ACTION_ID.fullmatch(action_id):
        raise GenerationError(f"{path}: invalid action id {action_id!r}")
    if path.stem != action_id:
        raise GenerationError(
            f"{path}: filename must match action id ({action_id}.jsonc)"
        )
    if not isinstance(action["title"], str) or not action["title"].strip():
        raise GenerationError(f"{path}: title must be non-empty")
    if not isinstance(action["description"], str) or not action["description"].strip():
        raise GenerationError(f"{path}: description must be non-empty")

    has_single = "manipulator" in action
    has_multiple = "manipulators" in action
    if has_single == has_multiple:
        raise GenerationError(f"{path}: provide exactly one of manipulator or manipulators")
    templates = [action["manipulator"]] if has_single else action["manipulators"]
    if not isinstance(templates, list) or not templates:
        raise GenerationError(f"{path}: manipulators must be a non-empty array")
    for index, manipulator in enumerate(templates):
        if not isinstance(manipulator, dict):
            raise GenerationError(f"{path}: manipulator {index} must be an object")
        forbidden = FORBIDDEN_ACTION_FIELDS.intersection(manipulator)
        if forbidden:
            raise GenerationError(
                f"{path}: semantic actions cannot contain binding fields {sorted(forbidden)}"
            )
        if not OUTPUT_FIELDS.intersection(manipulator):
            raise GenerationError(f"{path}: manipulator {index} has no output field")
        if "conditions" in manipulator and not isinstance(manipulator["conditions"], list):
            raise GenerationError(f"{path}: manipulator {index} conditions must be an array")
        if "parameters" in manipulator and not isinstance(manipulator["parameters"], dict):
            raise GenerationError(f"{path}: manipulator {index} parameters must be an object")

    action["_manipulator_templates"] = templates

    action["source"] = path.relative_to(actions_root).as_posix()
    return action


def _binding_variable(binding_id: str) -> str:
    return f"agentic_mouse_{binding_id.replace('-', '_')}_pending"


def _expand_binding_placeholders(value: Any, binding_id: str, output_modifiers: list[str] | None = None) -> Any:
    """Give multi-manipulator actions isolated Karabiner state per physical binding."""
    variable = _binding_variable(binding_id)
    if isinstance(value, str):
        if value == "$binding_source":
            # Keep each down/up pair on its own source, including simultaneous
            # Corsair, Razer and Wand presses. Never guess an unknown owner.
            source = binding_id.partition("-")[0]
            if source not in ("corsair", "razer"):
                raise GenerationError(f"binding {binding_id} has no supported mouse source")
            return source
        if value == "$binding_output_modifiers":
            if output_modifiers is None:
                raise GenerationError(f"binding {binding_id} needs outputModifiers")
            return output_modifiers
        return variable if value == BINDING_VARIABLE_PLACEHOLDER else value
    if isinstance(value, list):
        return [_expand_binding_placeholders(item, binding_id, output_modifiers) for item in value]
    if isinstance(value, dict):
        return {
            key: _expand_binding_placeholders(item, binding_id, output_modifiers)
            for key, item in value.items()
        }
    return value


def load_actions(actions_root: Path) -> dict[str, dict[str, Any]]:
    paths = sorted(actions_root.rglob("*.jsonc"))
    if not paths:
        raise GenerationError(f"no action sources found under {actions_root}")

    actions: dict[str, dict[str, Any]] = {}
    for path in paths:
        action = _load_action(path, actions_root)
        action_id = action["id"]
        if action_id in actions:
            raise GenerationError(f"duplicate action id: {action_id}")
        actions[action_id] = action
    return actions


def load_bindings(
    path: Path,
) -> tuple[
    list[dict[str, Any]],
    dict[str, Any] | None,
    dict[str, Any] | None,
    dict[str, Any] | None,
]:
    document = _load_json(path)
    if not isinstance(document, dict) or document.get("schemaVersion") != 1:
        raise GenerationError(f"{path}: schemaVersion must be 1")
    bindings = document.get("bindings")
    if not isinstance(bindings, list):
        raise GenerationError(f"{path}: bindings must be an array")

    seen: set[str] = set()
    for binding in bindings:
        if not isinstance(binding, dict):
            raise GenerationError(f"{path}: every binding must be an object")
        for field in ("id", "description", "action", "from"):
            if field not in binding:
                raise GenerationError(f"{path}: binding is missing {field}")
        binding_id = binding["id"]
        if not isinstance(binding_id, str) or not ACTION_ID.fullmatch(binding_id):
            raise GenerationError(f"{path}: invalid binding id {binding_id!r}")
        if binding_id in seen:
            raise GenerationError(f"{path}: duplicate binding id {binding_id}")
        seen.add(binding_id)
        if not isinstance(binding["description"], str) or not binding["description"].strip():
            raise GenerationError(f"{path}: {binding_id} needs a description")
        if not isinstance(binding["action"], str):
            raise GenerationError(f"{path}: {binding_id} action must be a string")
        if not isinstance(binding["from"], dict) or not binding["from"]:
            raise GenerationError(f"{path}: {binding_id} from must be a non-empty object")
        if "conditions" in binding and not isinstance(binding["conditions"], list):
            raise GenerationError(f"{path}: {binding_id} conditions must be an array")
        conditions = binding.get("conditions", [])
        device_conditions = [
            condition
            for condition in conditions
            if isinstance(condition, dict) and condition.get("type") == "device_if"
        ]
        if not device_conditions:
            raise GenerationError(
                f"{path}: {binding_id} must include an exact device_if condition"
            )
        for condition in device_conditions:
            identifiers = condition.get("identifiers")
            if not isinstance(identifiers, list) or not identifiers:
                raise GenerationError(
                    f"{path}: {binding_id} device_if needs at least one identifier"
                )
            for identifier in identifiers:
                if not isinstance(identifier, dict):
                    raise GenerationError(
                        f"{path}: {binding_id} device identifier must be an object"
                    )
                if not isinstance(identifier.get("vendor_id"), int) or not isinstance(
                    identifier.get("product_id"), int
                ):
                    raise GenerationError(
                        f"{path}: {binding_id} device identifier needs integer vendor_id and product_id"
                    )
                if "device_address" in identifier:
                    raise GenerationError(
                        f"{path}: {binding_id} must not commit a private device_address"
                    )
        if "parameters" in binding and not isinstance(binding["parameters"], dict):
            raise GenerationError(f"{path}: {binding_id} parameters must be an object")
        if "outputModifiers" in binding:
            modifiers = binding["outputModifiers"]
            if not isinstance(modifiers, list) or not modifiers or any(modifier not in ("left_command", "left_control", "left_option", "left_shift") for modifier in modifiers) or len(set(modifiers)) != len(modifiers):
                raise GenerationError(f"{path}: {binding_id} outputModifiers must be unique explicit modifiers")
        if "rule" in binding and not isinstance(binding["rule"], str):
            raise GenerationError(f"{path}: {binding_id} rule must be a string")
    def validate_mode_metadata(name: str, metadata: Any) -> dict[str, Any] | None:
        if metadata is None:
            return None
        if not isinstance(metadata, dict):
            raise GenerationError(f"{path}: {name} must be an object")
        variables_by_source = metadata.get("leaseVariablesBySource")
        if variables_by_source is None:
            variable = metadata.get("leaseVariable")
            if not isinstance(variable, str) or not VARIABLE_NAME.fullmatch(variable):
                raise GenerationError(f"{path}: {name}.leaseVariable is invalid")
        else:
            if (
                not isinstance(variables_by_source, dict)
                or set(variables_by_source) != {"corsair", "razer"}
                or any(
                    not isinstance(variable, str) or not VARIABLE_NAME.fullmatch(variable)
                    for variable in variables_by_source.values()
                )
                or len(set(variables_by_source.values())) != 2
            ):
                raise GenerationError(
                    f"{path}: {name}.leaseVariablesBySource must contain distinct valid corsair and razer variables"
                )
        bootstrap = metadata.get("bootstrapMilliseconds")
        if not isinstance(bootstrap, int) or not 100 <= bootstrap <= 5_000:
            raise GenerationError(
                f"{path}: {name}.bootstrapMilliseconds must be an integer from 100 to 5000"
            )
        entry_cell = metadata.get("entryPhysicalCell")
        if not isinstance(entry_cell, int) or not 1 <= entry_cell <= 12:
            raise GenerationError(f"{path}: {name}.entryPhysicalCell must be 1...12")
        intercept_cells = metadata.get("interceptPhysicalCells")
        if intercept_cells is not None:
            if (
                not isinstance(intercept_cells, list)
                or not intercept_cells
                or any(not isinstance(cell, int) or not 1 <= cell <= 12 for cell in intercept_cells)
                or len(set(intercept_cells)) != len(intercept_cells)
                or entry_cell not in intercept_cells
            ):
                raise GenerationError(
                    f"{path}: {name}.interceptPhysicalCells must be unique cells 1...12 including the entry cell"
                )
        by_source = metadata.get("bindingsBySource")
        if not isinstance(by_source, dict) or set(by_source) != {"corsair", "razer"}:
            raise GenerationError(
                f"{path}: {name}.bindingsBySource must contain exactly corsair and razer"
            )
        known = {binding["id"]: binding for binding in bindings}
        claimed: set[str] = set()
        for source in ("corsair", "razer"):
            identifiers = by_source[source]
            if not isinstance(identifiers, list) or len(identifiers) != 12:
                raise GenerationError(
                    f"{path}: {name} {source} list must map physical cells 1...12"
                )
            for identifier in identifiers:
                if not isinstance(identifier, str) or identifier not in known:
                    raise GenerationError(
                        f"{path}: {name} references unknown binding {identifier!r}"
                    )
                if not identifier.startswith(f"{source}-side-"):
                    raise GenerationError(
                        f"{path}: {name} {source} references the wrong device binding {identifier}"
                    )
                if identifier in claimed:
                    raise GenerationError(
                        f"{path}: {name} binding {identifier} is mapped more than once"
                    )
                claimed.add(identifier)
        return metadata

    security = document.get("security")
    if security is not None:
        if not isinstance(security, dict):
            raise GenerationError(f"{path}: security must be an object")
        variable = security.get("unlockedLeaseVariable")
        if not isinstance(variable, str) or not VARIABLE_NAME.fullmatch(variable):
            raise GenerationError(f"{path}: security.unlockedLeaseVariable is invalid")
        additional = security.get("additionalLockedSources", [])
        if not isinstance(additional, list):
            raise GenerationError(f"{path}: security.additionalLockedSources must be an array")
        for index, source in enumerate(additional):
            if not isinstance(source, dict) or not isinstance(source.get("from"), dict):
                raise GenerationError(
                    f"{path}: security.additionalLockedSources[{index}] needs from"
                )
            conditions = source.get("conditions")
            if not isinstance(conditions, list) or not any(
                isinstance(condition, dict) and condition.get("type") == "device_if"
                for condition in conditions
            ):
                raise GenerationError(
                    f"{path}: security.additionalLockedSources[{index}] needs exact device_if"
                )

    color_proof = validate_mode_metadata("colorProof", document.get("colorProof"))
    mode_picker = validate_mode_metadata("modePicker", document.get("modePicker"))
    if mode_picker:
        exit_cell = mode_picker.get("exitPhysicalCell")
        if (
            not isinstance(exit_cell, int)
            or not 1 <= exit_cell <= 12
            or exit_cell == mode_picker["entryPhysicalCell"]
            or exit_cell not in mode_picker.get("interceptPhysicalCells", range(1, 13))
        ):
            raise GenerationError(
                f"{path}: modePicker.exitPhysicalCell must be an intercepted cell 1...12 distinct from entryPhysicalCell"
            )
        page_variables = mode_picker.get("pageVariablesBySource")
        if (
            not isinstance(page_variables, dict)
            or set(page_variables) != {"corsair", "razer"}
            or any(
                not isinstance(variable, str) or not VARIABLE_NAME.fullmatch(variable)
                for variable in page_variables.values()
            )
            or len(set(page_variables.values())) != 2
            or set(page_variables.values()) & set(_lease_variables(mode_picker).values())
        ):
            raise GenerationError(
                f"{path}: modePicker.pageVariablesBySource must contain distinct valid corsair and razer variables"
            )
        app_selection_variables = mode_picker.get("appSelectionVariablesBySource")
        if (
            not isinstance(app_selection_variables, dict)
            or set(app_selection_variables) != {"corsair", "razer"}
            or any(
                not isinstance(variable, str) or not VARIABLE_NAME.fullmatch(variable)
                for variable in app_selection_variables.values()
            )
            or len(set(app_selection_variables.values())) != 2
            or set(app_selection_variables.values())
            & (set(_lease_variables(mode_picker).values()) | set(page_variables.values()))
        ):
            raise GenerationError(
                f"{path}: modePicker.appSelectionVariablesBySource must contain distinct valid corsair and razer variables"
            )
    if color_proof and mode_picker:
        color_variables = set(_lease_variables(color_proof).values())
        picker_variables = set(_lease_variables(mode_picker).values())
        if color_variables & picker_variables:
            raise GenerationError(f"{path}: runtime modes need distinct lease variables")
        if color_proof["bindingsBySource"] != mode_picker["bindingsBySource"]:
            raise GenerationError(f"{path}: runtime modes must share one physical crosswalk")

    return bindings, color_proof, mode_picker, security


def _lease_variables(metadata: dict[str, Any]) -> dict[str, str]:
    variables = metadata.get("leaseVariablesBySource")
    if variables is not None:
        return variables
    return {source: metadata["leaseVariable"] for source in ("corsair", "razer")}


def _page_variables(metadata: dict[str, Any]) -> dict[str, str]:
    return metadata["pageVariablesBySource"]


def _app_selection_variables(metadata: dict[str, Any]) -> dict[str, str]:
    return metadata["appSelectionVariablesBySource"]


def _active_expression(variable: str) -> str:
    return (
        f"({variable} > system.now.milliseconds) and "
        f"({variable} <= system.now.milliseconds + {MAXIMUM_LEASE_WINDOW_MILLISECONDS})"
    )


def _guard_external_outputs(value: Any, expression: str) -> None:
    """Re-check the session lease when deferred/release output actually fires."""
    if isinstance(value, list):
        for item in value:
            _guard_external_outputs(item, expression)
        return
    if not isinstance(value, dict):
        return
    if EXTERNAL_OUTPUT_FIELDS.intersection(value):
        condition = {"type": "expression_if", "expression": expression}
        conditions = value.setdefault("conditions", [])
        if condition not in conditions:
            conditions.append(condition)
    for item in value.values():
        _guard_external_outputs(item, expression)


def _secure_rules(rules: list[dict[str, Any]], security: dict[str, Any]) -> None:
    expression = _active_expression(security["unlockedLeaseVariable"])
    condition = {"type": "expression_if", "expression": expression}
    for rule in rules:
        for manipulator in rule["manipulators"]:
            conditions = manipulator.setdefault("conditions", [])
            if condition not in conditions:
                conditions.append(copy.deepcopy(condition))
            for field in OUTPUT_FIELDS:
                if field in manipulator:
                    _guard_external_outputs(manipulator[field], expression)


def _build_locked_transport_sink(
    bindings: list[dict[str, Any]], security: dict[str, Any]
) -> dict[str, Any]:
    expression = _active_expression(security["unlockedLeaseVariable"])
    candidates = [
        {"from": binding["from"], "conditions": binding.get("conditions", [])}
        for binding in bindings
    ] + security.get("additionalLockedSources", [])
    unique: dict[str, dict[str, Any]] = {}
    for candidate in candidates:
        device_conditions = [
            copy.deepcopy(condition)
            for condition in candidate.get("conditions", [])
            if condition.get("type") in {"device_if", "device_unless"}
        ]
        key = json.dumps(
            {"from": candidate["from"], "conditions": device_conditions},
            sort_keys=True,
        )
        unique[key] = {
            "type": "basic",
            "from": copy.deepcopy(candidate["from"]),
            "to": [{"key_code": "vk_none"}],
            "conditions": device_conditions
            + [{"type": "expression_unless", "expression": expression}],
        }
    return {
        "description": "Agentic Mouse — Locked-session transport sink (exact-device)",
        "manipulators": [unique[key] for key in sorted(unique)],
    }


def _any_active_expression(metadata: dict[str, Any]) -> str:
    return " or ".join(
        f"({_active_expression(variable)})"
        for variable in dict.fromkeys(_lease_variables(metadata).values())
    )


def _direct_mode_entry(manipulator: dict[str, Any]) -> tuple[str, str] | None:
    """Return the exact source and page action for a direct mode request."""
    for event in manipulator.get("to", []):
        payload = event.get("send_user_command", {}).get("payload", {})
        if (
            payload.get("command") == "agentic_mouse_mode_picker"
            and payload.get("action") in {"openKeys", "openAppSpecific"}
            and payload.get("source") in {"corsair", "razer"}
        ):
            return payload["source"], payload["action"]
    return None


def binding_templates(
    binding: dict[str, Any], actions: dict[str, dict[str, Any]],
    output_context: list[dict[str, Any]] | None = None,
) -> list[dict[str, Any]]:
    # Moved from build_documents: the top-level actions own the complete
    # click/hold/Undo lifecycle. VS Code mode composes this same source.
    action_id = binding["action"]
    templates = copy.deepcopy(actions[action_id]["_manipulator_templates"])
    if action_id == "press-enter":
        templates = enter_templates(binding)
    preview_partner = vscode_preview_partner_template(binding)
    if preview_partner is not None:
        templates.insert(0, preview_partner)
    if binding["id"].startswith(("corsair-vscode-", "razer-vscode-")):  # Ethan replaced the two-button/late-stage gesture with a hold; retain the exact old path only behind an opt-in flag. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)
        for template in templates:
            template.setdefault("conditions", []).append({"type": "variable_if", "name": VSCODE_LEGACY_STAGE_FLAG, "value": 1})
        templates = vscode_hold_templates(binding, output_context) + templates
    return templates


def switch_window_routes(
    pressed: dict[str, Any], held: dict[str, Any], other_switch_apps: list[dict[str, Any]]
) -> list[dict[str, Any]]:
    """Ethan's “click both at the same time”: the second down wins, in either order.

    Button 11 and the wheel use separate keyboard and pointing interfaces.
    Match each through its own binding. Both suppress their solo actions until
    their respective releases, even if the user swaps which one stays down.
    States are described in hold-open-app-switcher.jsonc. — Claude Opus 5.6
    """
    own = _binding_variable(pressed["id"])
    partner = _binding_variable(held["id"])
    conditions = pressed["conditions"]
    unambiguous = [
        {"type": "expression_if", "expression": f"{_binding_variable(binding['id'])} == 0"}
        for binding in other_switch_apps
    ]
    source = pressed["id"].split("-", 1)[0]

    def next_window(state: dict[str, Any], *close_chooser: dict[str, Any]) -> dict[str, Any]:
        payload = {"command": "agentic_mouse_next_window", "source": source, "physical_cell": 11}
        modifiers: dict[str, Any] = {"optional": ["caps_lock", "left_command"]}
        if close_chooser:
            # The app waits for the chooser to go before it moves to a window.
            payload["closes_chooser"] = True
            # 11 is holding Command. Making it mandatory lifts it for these events.
            modifiers = {"mandatory": ["left_command"], "optional": ["caps_lock"]}
        return {
            "type": "basic",
            "from": {**pressed["from"], "modifiers": modifiers},
            "conditions": conditions + unambiguous + [state],
            "to": [
                *close_chooser,
                {"set_variable": {"name": partner, "value": 2}},
                {"set_variable": {"name": own, "value": 2}},
                {"send_user_command": {"payload": payload}, "repeat": False},
            ],
            "to_after_key_up": [{"set_variable": {"name": own, "value": 0}}],
        }

    routes = [next_window({"type": "variable_if", "name": partner, "value": state}) for state in (1, 2)]
    if pressed["action"] == "play-pause-current-media":
        # 11 has already sent Command-Tab. Escape cancels a chooser that is on
        # screen but appears to miss one that is still opening: Ethan's quick
        # clicks failed where a long hold worked. For the first 300 ms, step the
        # selection back to the current app and let go of Command, which ends it
        # without switching. After that he may have moved the selection, so only
        # Escape is safe.
        now = "system.now.milliseconds"
        routes += [
            next_window(
                {"type": "expression_if", "expression": f"{partner} > {now}"},
                {"key_code": "tab", "modifiers": ["left_command", "left_shift"], "repeat": False},
                {"key_code": "left_command", "repeat": False},
            ),
            next_window(
                {"type": "expression_if", "expression": f"({partner} > 2) and ({partner} <= {now})"},
                {"key_code": "escape", "modifiers": ["left_command"], "repeat": False},
            ),
        ]
    # Never fall through to a solo action for an ambiguous chord.
    routes.append({
        "type": "basic", "from": copy.deepcopy(pressed["from"]),
        "conditions": conditions + [{"type": "expression_if", "expression": f"{partner} != 0"}],
        "to": [{"set_variable": {"name": partner, "value": 0},
                "conditions": [{"type": "variable_if", "name": partner, "value": 1}]}],
    })
    return routes


def youtube_wheel_click_routes(
    wheel: dict[str, Any], scrub: dict[str, Any], switch_apps: list[dict[str, Any]]
) -> list[dict[str, Any]]:
    """Ethan's Corsair6/Razer4 + wheel click targets YouTube instead of global media. — GPT-6.1 Sol"""
    held = _binding_variable(scrub["id"])
    source = scrub["action"].removeprefix("hold-youtube-scrub-wheel-")
    return [
        {
            "type": "basic", "from": copy.deepcopy(wheel["from"]),
            "conditions": copy.deepcopy(wheel["conditions"]) + [
                {"type": "variable_if", "name": held, "value": 1},
                *[{"type": "expression_if", "expression": f"{_binding_variable(b['id'])} == 0"}
                  for b in switch_apps],
            ],
            "to": [{"send_user_command": {"payload": {
                "command": "agentic_mouse_youtube_playback_toggle", "source": source,
                "physical_cell": 6,
            }}, "repeat": False}],
        },
        {
            "type": "basic", "from": copy.deepcopy(wheel["from"]),
            "conditions": copy.deepcopy(wheel["conditions"]) + [
                {"type": "variable_if", "name": held, "value": 1},
            ],
            "to": [],
        },
    ]


def vscode_stage_play_wheel_routes(wheel: dict[str, Any]) -> list[dict[str, Any]]:
    """Route clicks to the native owner; readiness never mirrors through CLI. — GPT-6.1 Sol"""
    source = wheel["id"].split("-", 1)[0]
    if source not in ("corsair", "razer"):
        return []
    held = [f"agentic_mouse_{source}_vscode_hold_{cell}" for cell in (5, 8)]
    other = "razer" if source == "corsair" else "corsair"
    sole_owner = {"type": "expression_unless", "expression":
        f"agentic_mouse_{other}_vscode_hold_5 == 1 or agentic_mouse_{other}_vscode_hold_8 == 1"}
    frontmost = {"type": "frontmost_application_if", "bundle_identifiers": [r"^com\.microsoft\.VSCode$"]}
    result = []
    for index, variable in enumerate(held):
        result.append({
            "type": "basic", "from": copy.deepcopy(wheel["from"]),
            "conditions": copy.deepcopy(wheel["conditions"]) + [frontmost,
                {"type": "variable_if", "name": variable, "value": 1},
                {"type": "variable_if", "name": held[1-index], "value": 0}, sole_owner],
            "to": [{"send_user_command": {"payload": {
                "command": "agentic_mouse_vscode_stage_preview_play", "source": source,
            }}, "repeat": False}],
        })
    # Simultaneous owners are ambiguous. Neither click may reach global media.
    # Native readiness handles the optional legacy pre-ready media click.
    # — GPT-6.1 Sol
    result.append({"type": "basic", "from": copy.deepcopy(wheel["from"]),
                   "conditions": copy.deepcopy(wheel["conditions"]) + [frontmost,
                       {"type": "expression_if", "expression": f"{held[0]} == 1 or {held[1]} == 1"}], "to": []})
    return result


def build_documents(
    actions: dict[str, dict[str, Any]],
    bindings: list[dict[str, Any]],
    color_proof: dict[str, Any] | None = None,
    mode_picker: dict[str, Any] | None = None,
    security: dict[str, Any] | None = None,
) -> tuple[dict[str, Any], dict[str, Any], dict[str, Any]]:
    grouped: dict[str, list[tuple[str, dict[str, Any]]]] = defaultdict(list)
    proof_grouped: dict[str, list[tuple[str, dict[str, Any]]]] = defaultdict(list)
    lease_exclusions_by_binding: dict[str, list[str]] = defaultdict(list)
    switch_app_by_rule = {
        binding["rule"]: binding
        for binding in bindings
        if binding["action"] == "hold-open-app-switcher" and "rule" in binding
    }
    wheel_by_rule = {
        binding["rule"]: binding for binding in bindings
        if binding["action"] == "play-pause-current-media" and "pointing_button" in binding["from"]
    }
    youtube_scrub_by_rule = {
        binding["rule"]: binding for binding in bindings
        if binding["action"].startswith("hold-youtube-scrub-wheel-") and "rule" in binding
    }
    for metadata in (color_proof, mode_picker):
        if not metadata:
            continue
        intercepted_cells = metadata.get("interceptPhysicalCells", range(1, 13))
        for source, identifiers in metadata["bindingsBySource"].items():
            expression = _active_expression(_lease_variables(metadata)[source])
            for physical_cell in intercepted_cells:
                lease_exclusions_by_binding[identifiers[physical_cell - 1]].append(expression)

    for binding in bindings:
        action_id = binding["action"]
        action = actions.get(action_id)
        if action is None:
            raise GenerationError(
                f"binding {binding['id']} references unknown action {action_id}"
            )

        switch_app = switch_app_by_rule.get(binding.get("rule"))
        scrub = youtube_scrub_by_rule.get(binding.get("rule"))
        if action_id == "play-pause-current-media" and "pointing_button" in binding["from"] and scrub:
            for index, route in enumerate(youtube_wheel_click_routes(binding, scrub, list(switch_app_by_rule.values()))):
                sort_id = f"{binding['id']}:!!{index}"
                grouped[binding["rule"]].append((sort_id, route))
                runtime_route = copy.deepcopy(route)
                if index == 0:
                    for expression in lease_exclusions_by_binding.get(scrub["id"], []):
                        runtime_route["conditions"].append({"type": "expression_unless", "expression": expression})
                proof_grouped[binding["rule"]].append((sort_id, runtime_route))
        wheel = wheel_by_rule.get(binding.get("rule"))
        if switch_app and wheel and (binding is wheel or binding is switch_app):
            other_switch_apps = [other for other in switch_app_by_rule.values() if other != switch_app]
            partner = switch_app if binding is wheel else wheel
            for index, route in enumerate(switch_window_routes(binding, partner, other_switch_apps)):
                # The second press takes priority over either solo action.
                sort_id = f"{binding['id']}:!{index}"
                grouped[binding["rule"]].append((sort_id, route))
                runtime_route = copy.deepcopy(route)
                # During a mode transition consume an outstanding 11's wheel
                # click without playing media. Never take a mode's cell 11.
                if binding is switch_app or any("send_user_command" in e for e in route["to"]):
                    for expression in lease_exclusions_by_binding.get(switch_app["id"], []):
                        runtime_route["conditions"].append({"type": "expression_unless", "expression": expression})
                proof_grouped[binding["rule"]].append((sort_id, runtime_route))

        if action_id == "play-pause-current-media" and "pointing_button" in binding["from"]:
            for index, route in enumerate(vscode_stage_play_wheel_routes(binding)):
                # Keep the existing YouTube and Switch App priorities above review Play. — GPT-6.1 Sol
                sort_id = f"{binding['id']}:!z{index}"
                grouped[binding["rule"]].append((sort_id, route))
                proof_grouped[binding["rule"]].append((sort_id, copy.deepcopy(route)))

        templates = binding_templates(binding, actions)
        for index, source_template in enumerate(templates):
            template = _expand_binding_placeholders(copy.deepcopy(source_template), binding["id"], binding.get("outputModifiers"))
            action_conditions = template.pop("conditions", [])
            action_parameters = template.pop("parameters", {})

            manipulator: dict[str, Any] = {
                "type": "basic",
                "from": copy.deepcopy(binding["from"]),
                **template,
            }
            conditions = action_conditions + copy.deepcopy(binding.get("conditions", []))
            if conditions:
                manipulator["conditions"] = conditions
            parameters = {**action_parameters, **copy.deepcopy(binding.get("parameters", {}))}
            if parameters:
                manipulator["parameters"] = parameters

            rule_name = binding.get("rule", "Base layer")
            sort_id = f"{binding['id']}:{index}"
            grouped[rule_name].append((sort_id, manipulator))
            proof_manipulator = copy.deepcopy(manipulator)
            # Direct top-level entry through physical cells 6 or 2 needs the
            # same fail-closed bootstrap as the cell-12 Utility entry. Without
            # it, a rapid second press can reach the ordinary base before the
            # app receives the command and writes its renewable lease.
            direct_entry = _direct_mode_entry(proof_manipulator)
            if direct_entry is not None and mode_picker is not None:
                direct_source, direct_action = direct_entry
                variable = _lease_variables(mode_picker)[direct_source]
                page_variable = _page_variables(mode_picker)[direct_source]
                app_selection_variable = _app_selection_variables(mode_picker)[direct_source]
                proof_manipulator.setdefault("to", []).insert(
                    0,
                    {
                        "set_variable": {
                            "name": variable,
                            "expression": (
                                "system.now.milliseconds + "
                                f'{mode_picker["bootstrapMilliseconds"]}'
                            ),
                        }
                    },
                )
                proof_manipulator["to"].insert(
                    1,
                    {
                        "set_variable": {
                            "name": page_variable,
                            "value": (
                                MODE_PAGE_KEYS
                                if direct_action == "openKeys"
                                else MODE_PAGE_APP_SPECIFIC
                            ),
                        }
                    },
                )
                if direct_action == "openAppSpecific":
                    proof_manipulator["to"].insert(
                        2,
                        {
                            "set_variable": {
                                "name": app_selection_variable,
                                "value": APP_SELECTION_AUTOMATIC,
                            }
                        },
                    )
            for expression in lease_exclusions_by_binding.get(binding["id"], []):
                proof_manipulator.setdefault("conditions", []).append(
                    {"type": "expression_unless", "expression": expression}
                )
            proof_grouped[rule_name].append((sort_id, proof_manipulator))

    rules = []
    for rule_name in sorted(grouped):
        manipulators = [
            manipulator for _, manipulator in sorted(grouped[rule_name], key=lambda pair: pair[0])
        ]
        rules.append(
            {
                "description": f"Agentic Mouse — {rule_name}",
                "manipulators": manipulators,
            }
        )

    if security:
        _secure_rules(rules, security)
        rules.insert(0, _build_locked_transport_sink(bindings, security))

    karabiner = {
        "title": "Agentic Mouse — generated semantic bindings",
        "rules": rules,
    }
    catalog = {
        "schemaVersion": 1,
        "actions": [
            {
                "id": action["id"],
                "title": action["title"],
                "description": action["description"],
                "source": action["source"],
                **(
                    {"manipulator": action["manipulator"]}
                    if "manipulator" in action
                    else {"manipulators": action["manipulators"]}
                ),
            }
            for action in sorted(actions.values(), key=lambda item: item["id"])
        ],
    }
    runtime_rules = (
        ([build_mode_picker_rule(bindings, mode_picker, color_proof, actions)] if mode_picker else [])
        + ([build_color_proof_rule(bindings, color_proof, mode_picker)] if color_proof else [])
        + [
            {
                "description": f"Agentic Mouse — {rule_name}",
                "manipulators": [
                    manipulator
                    for _, manipulator in sorted(
                        proof_grouped[rule_name], key=lambda pair: pair[0]
                    )
                ],
            }
            for rule_name in sorted(proof_grouped)
        ]
        if color_proof or mode_picker
        else []
    )
    if mode_picker:
        add_floating_mouse_passive_edges(runtime_rules, bindings, mode_picker)
        runtime_rules.insert(0, build_floating_mouse_clutch_rule(bindings, mode_picker))
    if security:
        _secure_rules(runtime_rules, security)
        runtime_rules.insert(0, _build_locked_transport_sink(bindings, security))

    runtime_document = {
        "title": "Agentic Mouse runtime modes — complete exact-device replacement",
        "rules": runtime_rules,
    }
    return karabiner, catalog, runtime_document


def add_floating_mouse_passive_edges(rules, bindings, mode_picker):
    # Observe the same physical edge without changing its normal action. This
    # also records a held button before a detecting lease arrives. Security is
    # applied afterward; the locked sink and armed clutch are not modified.
    binding = next(b for b in bindings if b["id"] == mode_picker["bindingsBySource"]["corsair"][0])
    device_conditions = [c for c in binding.get("conditions", [])
                         if c["type"] in {"device_if", "device_unless"}]
    for rule in rules:
        for item in rule["manipulators"]:
            if item.get("from") != binding["from"]:
                continue
            if not all(c in item.get("conditions", []) for c in device_conditions):
                continue
            for field, phase in [("to", "press"), ("to_after_key_up", "release")]:
                item.setdefault(field, []).append({
                    "send_user_command": {"payload": {
                        "command": "agentic_mouse_floating_clutch",
                        "source": "corsair1", "phase": phase,
                    }},
                    "repeat": False,
                })


def build_floating_mouse_clutch_rule(bindings, mode_picker):
    # Corsair printed 1 is the explicitly requested camera clutch. Its normal
    # binding and all other modes remain the fallback when the lease expires.
    binding = next(b for b in bindings if b["id"] == mode_picker["bindingsBySource"]["corsair"][0])
    conditions = [copy.deepcopy(c) for c in binding.get("conditions", [])
                  if c["type"] in {"device_if", "device_unless"}]
    conditions.append({"type": "expression_if", "expression": _active_expression("agentic_mouse_floating_corsair1_expires_at")})
    def event(phase):
        return {"send_user_command": {"payload": {"command": "agentic_mouse_floating_clutch", "source": "corsair1", "phase": phase}}, "repeat": False}
    return {"description": "Agentic Mouse — Floating Mouse clutch", "manipulators": [{
        "type": "basic", "from": copy.deepcopy(binding["from"]),
        "conditions": conditions, "to": [event("press")],
        "to_after_key_up": [event("release")],
    }]}


def build_color_proof_rule(
    bindings: list[dict[str, Any]],
    color_proof: dict[str, Any],
    mode_picker: dict[str, Any] | None = None,
) -> dict[str, Any]:
    by_id = {binding["id"]: binding for binding in bindings}
    variable = _lease_variables(color_proof)["corsair"]
    active_expression = _active_expression(variable)
    entry_index = color_proof["entryPhysicalCell"] - 1
    picker_expression = None
    if mode_picker:
        picker_expression = _any_active_expression(mode_picker)

    def device_conditions(binding: dict[str, Any], *, active: bool) -> list[dict[str, Any]]:
        # A runtime mode owns physical cells independently of the ordinary
        # app-specific semantic layer. Preserve only hardware attribution;
        # carrying a VS Code if/unless condition here would make the same
        # physical cell disappear inside a mode when the frontmost app changes.
        conditions = [
            copy.deepcopy(condition)
            for condition in binding.get("conditions", [])
            if condition.get("type") in {"device_if", "device_unless"}
        ]
        conditions.append(
            {
                "type": "expression_if" if active else "expression_unless",
                "expression": active_expression,
            }
        )
        if picker_expression:
            conditions.append(
                {"type": "expression_unless", "expression": picker_expression}
            )
        return conditions

    def command_event(action: str, source: str, physical_cell: int) -> dict[str, Any]:
        return {
            "send_user_command": {
                "payload": {
                    "command": "agentic_mouse_color_proof",
                    "action": action,
                    "source": source,
                    "physical_cell": physical_cell,
                }
            },
            "repeat": False,
        }

    manipulators: list[dict[str, Any]] = []

    # Active entry cells exit before the general active-cell selectors.
    for source in ("corsair", "razer"):
        binding = by_id[color_proof["bindingsBySource"][source][entry_index]]
        manipulators.append(
            {
                "type": "basic",
                "from": copy.deepcopy(binding["from"]),
                "to": [
                    {"set_variable": {"name": variable, "value": 0}},
                    command_event("exit", source, entry_index + 1),
                ],
                "conditions": device_conditions(binding, active=True),
            }
        )

    for source in ("corsair", "razer"):
        for index, binding_id in enumerate(color_proof["bindingsBySource"][source]):
            binding = by_id[binding_id]
            manipulators.append(
                {
                    "type": "basic",
                    "from": copy.deepcopy(binding["from"]),
                    "to": [command_event("select", source, index + 1)],
                    "conditions": device_conditions(binding, active=True),
                }
            )

    # An inactive entry gets a short bootstrap lease. The app must acknowledge
    # and renew it; otherwise ordinary mappings recover automatically.
    for source in ("corsair", "razer"):
        binding = by_id[color_proof["bindingsBySource"][source][entry_index]]
        manipulators.append(
            {
                "type": "basic",
                "from": copy.deepcopy(binding["from"]),
                "to": [
                    {
                        "set_variable": {
                            "name": variable,
                            "expression": (
                                "system.now.milliseconds + "
                                f'{color_proof["bootstrapMilliseconds"]}'
                            ),
                        }
                    },
                    command_event("enter", source, entry_index + 1),
                ],
                "conditions": device_conditions(binding, active=False),
            }
        )

    return {
        "description": "Agentic Mouse — Colour proof mode (expiring, exact-device)",
        "manipulators": manipulators,
    }


def build_mode_picker_rule(
    bindings: list[dict[str, Any]],
    mode_picker: dict[str, Any],
    color_proof: dict[str, Any] | None,
    actions: dict[str, dict[str, Any]],
) -> dict[str, Any]:
    by_id = {binding["id"]: binding for binding in bindings}
    variables_by_source = _lease_variables(mode_picker)
    page_variables_by_source = _page_variables(mode_picker)
    app_selection_variables_by_source = _app_selection_variables(mode_picker)
    proof_expression = None
    if color_proof:
        proof_expression = _any_active_expression(color_proof)
    entry_index = mode_picker["entryPhysicalCell"] - 1
    exit_index = mode_picker["exitPhysicalCell"] - 1
    intercepted_cells = mode_picker.get("interceptPhysicalCells", list(range(1, 13)))

    def device_conditions(
        binding: dict[str, Any], *, source: str, active: bool
    ) -> list[dict[str, Any]]:
        # Runtime input is source-scoped, not application-scoped. Only exact
        # device attribution crosses this boundary; ordinary VS Code/base
        # conditions remain on the gated semantic rules below.
        conditions = [
            copy.deepcopy(condition)
            for condition in binding.get("conditions", [])
            if condition.get("type") in {"device_if", "device_unless"}
        ]
        conditions.append(
            {
                "type": "expression_if" if active else "expression_unless",
                "expression": _active_expression(variables_by_source[source]),
            }
        )
        if proof_expression:
            conditions.append(
                {"type": "expression_unless", "expression": proof_expression}
            )
        return conditions

    def command_event(
        action: str,
        source: str,
        physical_cell: int,
        phase: str = "press",
    ) -> dict[str, Any]:
        return {
            "send_user_command": {
                "payload": {
                    "command": "agentic_mouse_mode_picker",
                    "action": action,
                    "source": source,
                    "physical_cell": physical_cell,
                    "phase": phase,
                }
            },
            "repeat": False,
        }

    def append_app_specific_input(
        *,
        binding: dict[str, Any],
        source: str,
        physical_cell: int,
        selection_expression: str,
        frontmost_condition: dict[str, Any] | None = None,
        native_key: dict[str, Any] | None = None,
    ) -> None:
        conditions = device_conditions(binding, source=source, active=True)
        conditions.extend(
            [
                {
                    "type": "expression_if",
                    "expression": (
                        f"{page_variables_by_source[source]} == {MODE_PAGE_APP_SPECIFIC}"
                    ),
                },
                {"type": "expression_if", "expression": selection_expression},
            ]
        )
        if frontmost_condition is not None:
            conditions.append(frontmost_condition)
        # Ethan's "HeyChat" Voice route: the app sends Toggle voice chat
        # privately to Codex. A global Hyper-F17 cycle can trigger Agent Flow
        # while Karabiner presses its modifiers, before F17 reaches Codex.
        action = "selectNative" if native_key else "select"
        to = [command_event(action, source, physical_cell, "press")]
        if native_key:
            to.append({**native_key, "repeat": False, "conditions": copy.deepcopy(conditions)})
        manipulator: dict[str, Any] = {
            "type": "basic",
            "from": copy.deepcopy(binding["from"]),
            "to": to,
            "conditions": conditions,
        }
        manipulator["to_after_key_up"] = [
            command_event(action, source, physical_cell, "release")
        ]
        manipulators.append(manipulator)

    def append_codex_close_tab(binding: dict[str, Any], source: str, cell: int) -> None:
        # Ethan's “Close tab + wheel button” spans a keyboard and a pointing
        # interface. Claim the click here, before the base Play/Pause rule.
        wheel = next(b for b in bindings if b.get("rule") == binding["rule"]
                     and b["action"] == "play-pause-current-media"
                     and b["from"].get("pointing_button") == "button3")
        pending = f"agentic_mouse_{source}_codex_close_tab_pending"
        selected = app_selection_variables_by_source[source]
        context = [
            {"type": "expression_if", "expression": f"{page_variables_by_source[source]} == {MODE_PAGE_APP_SPECIFIC}"},
            {"type": "expression_if", "expression": f"{selected} == {APP_SELECTION_AUTOMATIC} or {selected} == {APP_SELECTION_CODEX}"},
            {"type": "frontmost_application_if", "bundle_identifiers": CODEX_BUNDLE_IDENTIFIERS},
        ]
        armed = {"type": "variable_if", "name": pending, "value": 1}
        # Even if the app misses the click packet, a consumed press cannot
        # close a tab on release. A key-up always retires the physical hold.
        manipulators.append({
            "type": "basic", "from": copy.deepcopy(binding["from"]),
            "conditions": device_conditions(binding, source=source, active=True) + context,
            "to": [{"set_variable": {"name": pending, "value": 1}},
                   command_event("select", source, cell)],
            "to_after_key_up": [
                {**command_event("select", source, cell, "release"),
                 "conditions": [armed, *context, {"type": "expression_if", "expression": _active_expression(variables_by_source[source])}]},
                {"set_variable": {"name": pending, "value": 0}},
            ],
        })
        manipulators.append({
            "type": "basic", "from": copy.deepcopy(wheel["from"]),
            "conditions": device_conditions(wheel, source=source, active=True) + context + [
                {"type": "expression_if", "expression": f"{pending} != 0"},
            ],
            "to": [
                {**command_event("codexTabWheelClick", source, cell), "conditions": [armed]},
                {"set_variable": {"name": pending, "value": 2}},
            ],
        })

    manipulators: list[dict[str, Any]] = []
    for source in ("corsair", "razer"):
        variable = variables_by_source[source]
        page_variable = page_variables_by_source[source]
        app_selection_variable = app_selection_variables_by_source[source]
        exit_binding = by_id[mode_picker["bindingsBySource"][source][exit_index]]
        close_conditions = device_conditions(exit_binding, source=source, active=True)
        manipulators.append(
            {
                "type": "basic",
                "from": copy.deepcopy(exit_binding["from"]),
                "to": [
                    {"set_variable": {"name": variable, "value": 0}},
                    {"set_variable": {"name": page_variable, "value": 0}},
                    {"set_variable": {"name": app_selection_variable, "value": 0}},
                    command_event("close", source, exit_index + 1),
                ],
                "conditions": close_conditions,
            }
        )
    for source in ("corsair", "razer"):
        page_variable = page_variables_by_source[source]
        app_selection_variable = app_selection_variables_by_source[source]
        for physical_cell in intercepted_cells:
            if physical_cell == exit_index + 1:
                continue
            index = physical_cell - 1
            binding_id = mode_picker["bindingsBySource"][source][index]
            binding = by_id[binding_id]
            ordinary_conditions = device_conditions(binding, source=source, active=True)
            keys_native_output = (
                RAZER_KEYS_MODE_OUTPUT_OVERRIDES.get(physical_cell)
                if source == "razer"
                else None
            ) or KEYS_MODE_OUTPUT_BY_PHYSICAL_CELL.get(physical_cell)
            if keys_native_output is not None:
                ordinary_conditions.append(
                    {
                        "type": "expression_unless",
                        "expression": f"{page_variable} == {MODE_PAGE_KEYS}",
                    }
                )
            if physical_cell == 6:
                ordinary_conditions.append(
                    {
                        "type": "expression_unless",
                        "expression": f"{page_variable} == {MODE_PAGE_KEYS}",
                    }
                )
            if physical_cell == 9:
                ordinary_conditions.append(
                    {
                        "type": "expression_unless",
                        "expression": f"{page_variable} == {MODE_PAGE_UTILITY}",
                    }
                )
            if physical_cell in APP_SELECTOR_TARGET_CELLS:
                ordinary_conditions.append(
                    {
                        "type": "expression_unless",
                        "expression": f"{page_variable} == {MODE_PAGE_APP_SELECTOR}",
                    }
                )
            if physical_cell == CODEX_VOICE_PHYSICAL_CELL:
                ordinary_conditions.append(
                    {
                        "type": "expression_unless",
                        "expression": f"{page_variable} == {MODE_PAGE_APP_SPECIFIC}",
                    }
                )

            def append_navigation(from_page, to_page, extra_conditions=()):
                # Page changes happen in the admitted transport, before a
                # rapid following press can match the page just left behind.
                conditions = device_conditions(binding, source=source, active=True)
                conditions.append({"type": "expression_if", "expression": f"{page_variable} == {from_page}"})
                conditions.extend(copy.deepcopy(extra_conditions))
                manipulators.append({
                    "type": "basic", "from": copy.deepcopy(binding["from"]),
                    "to": [
                        {"set_variable": {"name": page_variable, "value": to_page}},
                        command_event("select", source, physical_cell, "press"),
                    ],
                    "to_after_key_up": [command_event("select", source, physical_cell, "release")],
                    "conditions": conditions,
                })

            if physical_cell == CODEX_SIDE_CHAT_PHYSICAL_CELL:
                # Open side chat is Codex's Option-Command-S. On Ethan's
                # Dvorak - QWERTY Cmd layout this chord uses the semicolon position.
                append_app_specific_input(
                    binding=binding, source=source, physical_cell=physical_cell,
                    selection_expression=(
                        f"{app_selection_variable} == {APP_SELECTION_AUTOMATIC} or "
                        f"{app_selection_variable} == {APP_SELECTION_CODEX}"
                    ),
                    frontmost_condition={
                        "type": "frontmost_application_if",
                        "bundle_identifiers": CODEX_BUNDLE_IDENTIFIERS,
                    },
                    native_key={"key_code": "semicolon", "modifiers": ["left_command", "left_option"]},
                )

            # Ethan's mode Next/Previous must be the exact top-level VS Code
            # actions, including Eyes, release timing and adjacent cancel.
            # Only the admitted page context and HUD feedback differ.
            vscode_binding = next((candidate for candidate in bindings
                if candidate["id"].startswith(f"{source}-vscode-")
                and candidate["from"] == binding["from"]), None)
            preview_template = vscode_preview_partner_template(binding)
            if vscode_binding is not None or preview_template is not None:
                context = device_conditions(binding, source=source, active=True) + [
                    {"type": "expression_if", "expression": f"{page_variable} == {MODE_PAGE_APP_SPECIFIC}"},
                    {"type": "expression_if", "expression": f"{app_selection_variable} == {APP_SELECTION_AUTOMATIC} or {app_selection_variable} == {APP_SELECTION_VSCODE}"},
                ]
                templates = binding_templates(vscode_binding, actions, context) if vscode_binding else [preview_template]
                for template in templates:
                    native = _expand_binding_placeholders(copy.deepcopy(template),
                        (vscode_binding or binding)["id"], (vscode_binding or binding).get("outputModifiers"))
                    conditions = native.pop("conditions", []) + copy.deepcopy(context)
                    parameters = native.pop("parameters", None)
                    native.setdefault("to", []).insert(0, command_event("selectNative", source, physical_cell, "press"))
                    native.setdefault("to_after_key_up", []).append(command_event("selectNative", source, physical_cell, "release"))
                    manipulators.append({"type": "basic", "from": copy.deepcopy(binding["from"]),
                        **native, "conditions": conditions, **({"parameters": parameters} if parameters else {})})

            if physical_cell == 12:
                append_navigation(MODE_PAGE_UTILITY, MODE_PAGE_EXTRA_UTILITIES)
            if physical_cell == CODEX_CLOSE_TAB_PHYSICAL_CELL:
                append_codex_close_tab(binding, source, physical_cell)
            if physical_cell == 8:
                append_navigation(MODE_PAGE_CHROME_WEBSITES, MODE_PAGE_APP_SPECIFIC)
                append_navigation(MODE_PAGE_APP_SPECIFIC, MODE_PAGE_CHROME_WEBSITES, [
                    {"type": "expression_if", "expression": f"{app_selection_variable} == {APP_SELECTION_CHROME}"},
                ])
                append_navigation(MODE_PAGE_APP_SPECIFIC, MODE_PAGE_CHROME_WEBSITES, [
                    {"type": "expression_if", "expression": f"{app_selection_variable} == {APP_SELECTION_AUTOMATIC}"},
                    {"type": "frontmost_application_if", "bundle_identifiers": [r"^com\.google\.Chrome$"]},
                ])
            manipulators.append(
                {
                    "type": "basic",
                    "from": copy.deepcopy(binding["from"]),
                    "to": [command_event("select", source, index + 1, "press")],
                    "to_after_key_up": [
                        command_event("select", source, index + 1, "release")
                    ],
                    "conditions": ordinary_conditions,
                }
            )

            if physical_cell == CODEX_VOICE_PHYSICAL_CELL:
                append_app_specific_input(
                    binding=binding,
                    source=source,
                    physical_cell=physical_cell,
                    selection_expression=(
                        f"{app_selection_variable} == {APP_SELECTION_CODEX}"
                    ),
                )
                automatic_expression = (
                    f"{app_selection_variable} == {APP_SELECTION_AUTOMATIC}"
                )
                append_app_specific_input(
                    binding=binding,
                    source=source,
                    physical_cell=physical_cell,
                    selection_expression=automatic_expression,
                    frontmost_condition={
                        "type": "frontmost_application_if",
                        "bundle_identifiers": CODEX_BUNDLE_IDENTIFIERS,
                    },
                )
                append_app_specific_input(
                    binding=binding,
                    source=source,
                    physical_cell=physical_cell,
                    selection_expression=(
                        f"{app_selection_variable} == {APP_SELECTION_OTHER} or "
                        f"{app_selection_variable} == {APP_SELECTION_CHROME} or "
                        f"{app_selection_variable} == {APP_SELECTION_VSCODE}"
                    ),
                )
                append_app_specific_input(
                    binding=binding,
                    source=source,
                    physical_cell=physical_cell,
                    selection_expression=automatic_expression,
                    frontmost_condition={
                        "type": "frontmost_application_unless",
                        "bundle_identifiers": CODEX_BUNDLE_IDENTIFIERS,
                    },
                )
            if keys_native_output is not None:
                native_conditions = device_conditions(binding, source=source, active=True)
                native_conditions.append(
                    {
                        "type": "expression_if",
                        "expression": f"{page_variable} == {MODE_PAGE_KEYS}",
                    }
                )
                manipulators.append(
                    {
                        "type": "basic",
                        "from": copy.deepcopy(binding["from"]),
                        "to": [
                            command_event("selectNative", source, index + 1, "press"),
                            copy.deepcopy(keys_native_output),
                        ],
                        "conditions": native_conditions,
                    }
                )

            if physical_cell == 9:
                keys_navigation_conditions = device_conditions(
                    binding,
                    source=source,
                    active=True,
                )
                keys_navigation_conditions.append(
                    {
                        "type": "expression_if",
                        "expression": f"{page_variable} == {MODE_PAGE_UTILITY}",
                    }
                )
                manipulators.append(
                    {
                        "type": "basic",
                        "from": copy.deepcopy(binding["from"]),
                        "to": [
                            {
                                "set_variable": {
                                    "name": page_variable,
                                    "value": MODE_PAGE_KEYS,
                                }
                            },
                            command_event("select", source, physical_cell, "press"),
                        ],
                        "conditions": keys_navigation_conditions,
                    }
                )

            if physical_cell == 6:
                keypad_conditions = device_conditions(binding, source=source, active=True)
                keypad_conditions.append(
                    {
                        "type": "expression_if",
                        "expression": f"{page_variable} == {MODE_PAGE_KEYS}",
                    }
                )
                manipulators.append(
                    {
                        "type": "basic",
                        "from": copy.deepcopy(binding["from"]),
                        "to": [
                            {
                                "set_variable": {
                                    "name": page_variable,
                                    "value": MODE_PAGE_KEYPAD,
                                }
                            },
                            command_event("select", source, index + 1, "press"),
                        ],
                        "conditions": keypad_conditions,
                    }
                )

            if physical_cell in APP_SELECTOR_TARGET_CELLS:
                target_conditions = device_conditions(binding, source=source, active=True)
                target_conditions.append(
                    {
                        "type": "expression_if",
                        "expression": f"{page_variable} == {MODE_PAGE_APP_SELECTOR}",
                    }
                )
                manipulators.append(
                    {
                        "type": "basic",
                        "from": copy.deepcopy(binding["from"]),
                        "to": [
                            {
                                "set_variable": {
                                    "name": page_variable,
                                    "value": MODE_PAGE_APP_SPECIFIC,
                                }
                            },
                            {
                                "set_variable": {
                                    "name": app_selection_variable,
                                    "value": (
                                        APP_SELECTION_CODEX
                                        if physical_cell == CODEX_SELECTOR_PHYSICAL_CELL
                                        else APP_SELECTION_CHROME
                                        if physical_cell == CHROME_SELECTOR_PHYSICAL_CELL
                                        else APP_SELECTION_VSCODE
                                        if physical_cell == VSCODE_SELECTOR_PHYSICAL_CELL
                                        else APP_SELECTION_OTHER
                                    ),
                                }
                            },
                            command_event("select", source, index + 1, "press"),
                        ],
                        "conditions": target_conditions,
                    }
                )

    legend_index = mode_picker["exitPhysicalCell"] - 1

    def default_legend_event(source: str) -> dict[str, Any]:
        return {
            "send_user_command": {
                "payload": {
                    "command": "agentic_mouse_default_map_toggle",
                    "source": source,
                    "physical_cell": legend_index + 1,
                }
            },
            "repeat": False,
        }

    for source in ("corsair", "razer"):
        variable = variables_by_source[source]
        page_variable = page_variables_by_source[source]
        app_selection_variable = app_selection_variables_by_source[source]
        legend_binding = by_id[mode_picker["bindingsBySource"][source][legend_index]]
        entry_binding = by_id[mode_picker["bindingsBySource"][source][entry_index]]

        enter_binding_id = "corsair-side-07-enter" if source == "corsair" else "razer-side-09-enter"
        enter_held = f"agentic_mouse_{enter_binding_id.replace('-', '_')}_pending"
        command_held = f"agentic_mouse_{source}_default_command_held"
        # Enter may already be down when Command arrives. Consume that held
        # Enter and send one Command-Enter before the legend can toggle.
        manipulators.append({
            "type": "basic",
            "from": copy.deepcopy(legend_binding["from"]),
            "to": [
                {"set_variable": {"name": enter_held, "value": 2}},
                {"key_code": "return_or_enter", "modifiers": ["left_command"], "repeat": False},
            ],
            "conditions": device_conditions(legend_binding, source=source, active=False)
                + [{"type": "variable_if", "name": enter_held, "value": 1}],
        })

        # Outside a runtime mode, the universal cell-10 control is a lazy
        # Command modifier while held and toggles this mouse's persistent
        # Default legend only on a short press released alone. Holding beyond
        # the tap window suppresses the legend even when no chord follows.
        # Inside a mode, the higher active manipulator above uses the same
        # physical cell as universal Exit.
        manipulators.append(
            {
                "type": "basic",
                "from": copy.deepcopy(legend_binding["from"]),
                "to": [
                    {"set_variable": {"name": command_held, "value": 1}},
                    {
                        "key_code": "left_command",
                        "lazy": True,
                    }
                ],
                "to_if_alone": [default_legend_event(source)],
                "to_after_key_up": [{"set_variable": {"name": command_held, "value": 0}}],
                "parameters": {
                    "basic.to_if_alone_timeout_milliseconds": 300,
                },
                "conditions": device_conditions(
                    legend_binding,
                    source=source,
                    active=False,
                ),
            }
        )

        # Utility no longer waits for a possible second click because the
        # legend has its own dedicated top-level control.
        manipulators.append(
            {
                "type": "basic",
                "from": copy.deepcopy(entry_binding["from"]),
                "to": [
                    {
                        "set_variable": {
                            "name": variable,
                            "expression": (
                                "system.now.milliseconds + "
                                f'{mode_picker["bootstrapMilliseconds"]}'
                            ),
                        }
                    },
                    {
                        "set_variable": {
                            "name": page_variable,
                            "value": MODE_PAGE_UTILITY,
                        }
                    },
                    {
                        "set_variable": {
                            "name": app_selection_variable,
                            "value": APP_SELECTION_AUTOMATIC,
                        }
                    },
                    command_event("open", source, entry_index + 1),
                ],
                "conditions": device_conditions(
                    entry_binding,
                    source=source,
                    active=False,
                ),
            }
        )

    return {
        "description": "Agentic Mouse — Modes (expiring, exact-device)",
        "manipulators": manipulators,
    }


def _write_or_check(path: Path, content: str, check: bool) -> None:
    if check:
        if not path.exists() or path.read_text(encoding="utf-8") != content:
            raise GenerationError(
                f"generated artifact is stale: {path}; run Scripts/generate-karabiner.py"
            )
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8")


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--actions-dir", type=Path, default=DEFAULT_ACTIONS)
    parser.add_argument("--bindings", type=Path, default=DEFAULT_BINDINGS)
    parser.add_argument("--output", type=Path, default=DEFAULT_OUTPUT)
    parser.add_argument("--runtime-output", type=Path)
    parser.add_argument("--color-proof-output", type=Path, help=argparse.SUPPRESS)
    parser.add_argument("--catalog-output", type=Path, default=DEFAULT_CATALOG)
    parser.add_argument(
        "--check",
        action="store_true",
        help="fail if committed generated artifacts differ from their sources",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv or sys.argv[1:])
    try:
        actions = load_actions(args.actions_dir)
        bindings, color_proof, mode_picker, security = load_bindings(args.bindings)
        karabiner, catalog, runtime_document = build_documents(
            actions, bindings, color_proof, mode_picker, security
        )
        if args.runtime_output is not None and args.color_proof_output is not None:
            raise GenerationError("provide only one of --runtime-output or --color-proof-output")
        runtime_output = args.runtime_output or args.color_proof_output
        if runtime_output is None:
            runtime_output = (
                DEFAULT_RUNTIME_OUTPUT
                if args.output == DEFAULT_OUTPUT
                else args.output.with_name(
                    f"{args.output.stem}-runtime{args.output.suffix}"
                )
            )
        _write_or_check(args.output, _json_text(karabiner), args.check)
        _write_or_check(
            runtime_output, _json_text(runtime_document), args.check
        )
        _write_or_check(args.catalog_output, _json_text(catalog), args.check)
    except (GenerationError, OSError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 1

    verb = "checked" if args.check else "generated"
    print(
        f"{verb} {len(actions)} semantic actions and {len(bindings)} physical bindings"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
