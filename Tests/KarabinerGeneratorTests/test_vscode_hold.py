# Verify exact-device edges and gates; compiled Swift tests own native timing. — GPT-6.1 Sol
import importlib.util
import re
import unittest
from pathlib import Path
from test_native_mode_routes import admitted, NOW

ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location("generator", ROOT / "Scripts/generate-karabiner.py")
generator = importlib.util.module_from_spec(spec)
spec.loader.exec_module(generator)


class VSCodeHoldTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.actions = generator.load_actions(generator.DEFAULT_ACTIONS)
        cls.bindings, cls.proof, cls.picker, cls.security = generator.load_bindings(generator.DEFAULT_BINDINGS)
        _, _, cls.runtime = generator.build_documents(cls.actions, cls.bindings, cls.proof, cls.picker, cls.security)
        cls.routes = [m for r in cls.runtime["rules"] for m in r["manipulators"]]

    def select(self, source, cell, *, entered=False, modern=True, extra=None):
        binding_id = self.picker["bindingsBySource"][source][cell - 1]
        binding = next(b for b in self.bindings if b["id"] == binding_id)
        device = next(c["identifiers"][0] for c in binding["conditions"] if c["type"] == "device_if")
        state = {self.security["unlockedLeaseVariable"]: NOW + 3000,
                 generator.VSCODE_EYES_BEGIN_EXPIRY: NOW + 3000 if modern else 0}
        if entered:
            state.update({self.picker["leaseVariablesBySource"][source]: NOW + 3000,
                          self.picker["pageVariablesBySource"][source]: generator.MODE_PAGE_APP_SPECIFIC,
                          self.picker["appSelectionVariablesBySource"][source]: generator.APP_SELECTION_VSCODE})
        state.update(extra or {})
        selected = next(m for m in self.routes if m["from"] == binding["from"]
                        and admitted(m.get("conditions", []), state, device, "com.microsoft.VSCode"))
        return selected, state, device

    @staticmethod
    def payloads(events):
        return [e["send_user_command"]["payload"] for e in events if "send_user_command" in e
                and e["send_user_command"]["payload"].get("command") != "agentic_mouse_mode_picker"]

    def test_one_native_lifecycle_covers_both_sources_directions_pages_and_begin_variants(self):
        for source in ("corsair", "razer"):
            for cell in (5, 8):
                for entered in (False, True):
                    for modern in (False, True):
                        with self.subTest(source=source, cell=cell, entered=entered, modern=modern):
                            selected, state, device = self.select(source, cell, entered=entered, modern=modern)
                            self.assertNotIn("to_if_held_down", selected)
                            self.assertNotIn("to_if_alone", selected)
                            self.assertNotIn("to_delayed_action", selected)
                            down, = self.payloads(selected["to"])
                            up, = self.payloads(selected["to_after_key_up"])
                            expected = {"command": "agentic_mouse_vscode_navigation", "source": source,
                                        "direction": "next" if cell == 8 else "previous",
                                        "scope": "enteredVSCode" if entered else "defaultLayer",
                                        "initialEyes": modern}
                            self.assertEqual(down, {**expected, "event": "press"})
                            self.assertEqual(up, {**expected, "event": "release"})
                            for phase in ("to", "to_after_key_up"):
                                self.assertFalse(any("key_code" in e for e in selected[phase]))
                            self.assertFalse(admitted(selected["conditions"], {**state, self.security["unlockedLeaseVariable"]: 0}, device, "com.microsoft.VSCode"))
                            self.assertFalse(admitted(selected["conditions"], state, {**device, "product_id": -1}, "com.microsoft.VSCode"))

    def test_owned_release_preserves_selected_begin_through_page_lease_or_capability_expiry(self):
        for source in ("corsair", "razer"):
            for cell in (5, 8):
                for entered in (False, True):
                    for modern in (False, True):
                        selected, state, device = self.select(source, cell, entered=entered, modern=modern)
                        release = next(e for e in selected["to_after_key_up"] if "send_user_command" in e
                                       and e["send_user_command"]["payload"]["command"] == "agentic_mouse_vscode_navigation")
                        changed = {**state, self.picker["leaseVariablesBySource"][source]: 0 if entered else NOW + 3000,
                                   self.picker["pageVariablesBySource"][source]: generator.MODE_PAGE_UTILITY,
                                   generator.VSCODE_EYES_BEGIN_EXPIRY: 0}
                        self.assertTrue(admitted(release["conditions"], changed, device, "com.microsoft.VSCode"))
                        self.assertEqual(release["send_user_command"]["payload"]["initialEyes"], modern)
                        self.assertFalse(admitted(release["conditions"], {**changed, self.security["unlockedLeaseVariable"]: 0}, device, "com.microsoft.VSCode"))
                        self.assertFalse(admitted(release["conditions"], changed, device, "com.apple.TextEdit"))
                        if entered:
                            self.assertFalse(admitted(release["conditions"], changed, {}, "com.microsoft.VSCode"))
                        self.assertEqual(next(e["set_variable"] for e in selected["to_after_key_up"] if "set_variable" in e),
                                         {"name": f"agentic_mouse_{source}_vscode_hold_{cell}", "value": 0})

    def test_cancel_is_an_exact_source_native_edge_and_stays_consumed_until_owner_up(self):
        for source in ("corsair", "razer"):
            for owner, partner in [(8, 7), (5, 4)]:
                for entered in (False, True):
                    pending = f"agentic_mouse_{source}_vscode_hold_{owner}"
                    selected, state, device = self.select(source, partner, entered=entered, extra={pending: 1})
                    cancel, = self.payloads(selected["to"])
                    self.assertEqual(cancel["event"], "cancel")
                    self.assertEqual(cancel["source"], source)
                    self.assertEqual(cancel["direction"], "next" if owner == 8 else "previous")
                    self.assertEqual(selected["to"][-1]["set_variable"], {"name": pending, "value": 3})
                    self.assertFalse(any("key_code" in e for e in selected["to"]))
                    other = "razer" if source == "corsair" else "corsair"
                    only_other = {**state, pending: 0, f"agentic_mouse_{other}_vscode_hold_{owner}": 1}
                    self.assertFalse(admitted(selected["conditions"], only_other, device, "com.microsoft.VSCode"))

    def test_early_partner_has_no_timer_or_release_and_keeps_its_toggle_contract(self):
        for source in ("corsair", "razer"):
            for owner, partner in [(8, 9), (5, 6)]:
                for entered in (False, True):
                    pending = f"agentic_mouse_{source}_vscode_hold_{owner}"
                    selected, state, device = self.select(source, partner, entered=entered, extra={pending: 1})
                    modifier, preview = self.payloads(selected["to"])
                    self.assertEqual(modifier, {"command": "agentic_mouse_vscode_stage_preview_modifier", "source": source, "event": "toggle"})
                    self.assertEqual(preview["direction"], "next" if owner == 8 else "previous")
                    self.assertEqual(preview["source"], source)
                    self.assertEqual(self.payloads(selected.get("to_after_key_up", [])), [])
                    self.assertNotIn("to_if_held_down", selected)
                    self.assertFalse(any(e.get("set_variable", {}).get("name") == pending for e in selected["to"]))

    def test_wheel_click_borrows_physical_hold_without_a_second_readiness_variable(self):
        for source in ("corsair", "razer"):
            rule = next(r for r in self.runtime["rules"] if r["description"] == f"Agentic Mouse — {source.title()} base layer")
            routes = [m for m in rule["manipulators"] if m["from"].get("pointing_button") == "button3"]
            device = next(c["identifiers"][0] for c in routes[-1]["conditions"] if c["type"] == "device_if")
            unlocked = {self.security["unlockedLeaseVariable"]: NOW + 3000}
            def route(state):
                return next(m for m in routes if admitted(m["conditions"], state, device, "com.microsoft.VSCode"))
            self.assertEqual(route(unlocked)["to_after_key_up"][0]["consumer_key_code"], "play_or_pause")
            for cell in (5, 8):
                state = {**unlocked, f"agentic_mouse_{source}_vscode_hold_{cell}": 1}
                selected = route(state)
                self.assertEqual(self.payloads(selected["to"]), [{"command": "agentic_mouse_vscode_stage_preview_play", "source": source}])
                self.assertNotIn("wheel_armed", str(selected))
                self.assertFalse(admitted(selected["conditions"], {**state, self.security["unlockedLeaseVariable"]: 0}, device, "com.microsoft.VSCode"))
                both = {**state, f"agentic_mouse_{source}_vscode_hold_{13-cell}": 1}
                self.assertEqual(route(both)["to"], [])
                other = "razer" if source == "corsair" else "corsair"
                for other_cell in (5, 8):
                    ambiguous = {**state, f"agentic_mouse_{other}_vscode_hold_{other_cell}": 1}
                    self.assertEqual(route(ambiguous)["to"], [], "Another mouse's review hold cannot leak global Play/Pause")

    def setUp(self):
        self.variables = {}
        self.now = 10000
        self.keys = []
        self.feedback = []
        self.user_commands = []
        self.outputs = []
        self.frontmost = True


    def expression(self, value):
        value = value.replace("system.now.milliseconds", str(self.now))
        value = re.sub(r"agentic_mouse_\w+", lambda m: str(self.variables.get(m[0], 0)), value)
        return eval(value, {"__builtins__": {}}, {})


    def matches(self, conditions):
        for condition in conditions:
            kind = condition["type"]
            if kind.startswith("variable_"):
                matches = self.variables.get(condition["name"], 0) == condition["value"]
            elif kind.startswith("expression_"):
                matches = bool(self.expression(condition["expression"]))
            elif kind == "frontmost_application_if":
                matches = self.frontmost
            else:
                self.fail(f"Unsupported condition: {kind}")
            if kind.endswith("unless"):
                matches = not matches
            if not matches:
                return False
        return True


    def events(self, events):
        for event in events:
            if not self.matches(event.get("conditions", [])):
                continue
            if "set_variable" in event:
                variable = event["set_variable"]
                self.variables[variable["name"]] = variable.get("value") if "value" in variable else self.expression(variable["expression"])
            if "key_code" in event:
                self.assertIs(event["repeat"], False)
                self.outputs.append((
                    "key",
                    event["key_code"],
                    tuple(event.get("modifiers", [])),
                ))
                if event["key_code"] in ("f14", "f15", "f20"):
                    self.feedback.append((event["key_code"], event["modifiers"]))
                else:
                    self.keys.append(event["key_code"])
            if "send_user_command" in event:
                payload = event["send_user_command"]["payload"]
                self.user_commands.append(payload)
                if {"control", "phase", "source"}.issubset(payload):
                    self.outputs.append((
                        "command",
                        payload["control"],
                        payload["phase"],
                        payload["source"],
                    ))
                else:
                    self.outputs.append(("user_command", payload))


    def test_enter_then_command_and_command_then_enter_emit_one_chord(self):
        for source, enter_id in (("corsair", "corsair-side-07-enter"),
                                 ("razer", "razer-side-09-enter")):
            enter = generator.enter_templates({"id": enter_id})[0]
            command_held = f"agentic_mouse_{source}_default_command_held"
            enter_held = f"agentic_mouse_{enter_id.replace('-', '_')}_pending"
            self.setUp()
            self.events(enter["to"])
            self.assertEqual(self.keys, [])
            self.events(enter["to_after_key_up"])
            self.assertEqual(self.keys, ["return_or_enter"])
            self.assertEqual(self.variables[enter_held], 0)

            self.setUp()
            self.variables[command_held] = 1
            self.events(enter["to"])
            self.events(enter["to_after_key_up"])
            self.assertEqual(self.keys, ["return_or_enter"])
            self.assertEqual(self.outputs[0], ("key", "return_or_enter", ("left_command",)))

            self.setUp()
            self.events(enter["to"])
            self.events([
                {"set_variable": {"name": enter_held, "value": 2}},
                {"key_code": "return_or_enter", "modifiers": ["left_command"], "repeat": False},
            ])
            self.events(enter["to_after_key_up"])
            self.assertEqual(self.keys, ["return_or_enter"])
            self.assertEqual(self.outputs[0], ("key", "return_or_enter", ("left_command",)))
