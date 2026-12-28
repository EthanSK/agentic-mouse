"""Run the actual ordered Corsair 9 / Razer 7 and middle-click routes, without input."""
import json
import unittest
from pathlib import Path

from test_native_mode_routes import admitted, NOW

ROOT = Path(__file__).resolve().parents[2]
CODEX = "com.openai.codex"
SESSION = "agentic_mouse_session_unlocked_expires_at"


class CodexTabChordTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rules = json.loads((ROOT / "Karabiner/generated/agentic-mouse-runtime.json").read_text())["rules"]
        cls.bindings = json.loads((ROOT / "Karabiner/bindings/bindings.json").read_text())

    def start(self, source, manual):
        picker = self.bindings["modePicker"]
        self.source = source
        self.app = CODEX
        self.page = picker["pageVariablesBySource"][source]
        self.lease = picker["leaseVariablesBySource"][source]
        self.selection = picker["appSelectionVariablesBySource"][source]
        self.pending = f"agentic_mouse_{source}_codex_close_tab_pending"
        self.values = {SESSION: NOW + 3000, self.lease: NOW + 3000,
                       self.page: 4, self.selection: int(manual)}
        by_id = {b["id"]: b for b in self.bindings["bindings"]}
        self.close = by_id[picker["bindingsBySource"][source][8]]
        self.wheel = by_id[f"{source}-wheel-play-pause"]
        other = "razer" if source == "corsair" else "corsair"
        self.foreign = by_id[f"{other}-wheel-play-pause"]

    def route(self, control):
        device = next(c["identifiers"][0] for c in control["conditions"] if c["type"] == "device_if")
        # No modifiers held. Match the actual physical input, not a rule's name.
        route = next(m for rule in self.rules for m in rule["manipulators"]
                     if not m["from"].get("modifiers", {}).get("mandatory")
                     and all(m["from"].get(k) == v for k, v in control["from"].items() if k != "modifiers")
                     and admitted(m["conditions"], self.values, device, self.app))

        def emit(field):
            effects = []
            for e in route.get(field, []):
                if not admitted(e.get("conditions", []), self.values, device, self.app):
                    continue
                if "set_variable" in e:
                    v = e["set_variable"]
                    self.values[v["name"]] = v["value"]
                elif "send_user_command" in e:
                    payload = e["send_user_command"]["payload"]
                    self.assertFalse(e["repeat"])
                    self.assertEqual(payload["source"], self.source)
                    self.assertEqual(payload["command"], "agentic_mouse_mode_picker")
                    self.assertEqual(payload["physical_cell"], 9)
                    effects.append((payload["action"], payload["phase"]))
                else:
                    effects.append(e.get("consumer_key_code", e.get("key_code", "unexpected")))
            return effects
        return emit

    def press(self):
        button = self.route(self.close)
        self.assertEqual(button("to"), [("select", "press")])
        self.assertEqual(self.values.get(self.pending), 1)
        return button

    def click(self, control):
        emit = self.route(control)
        return emit("to") + emit("to_after_key_up")

    def test_each_release_closes_and_same_mouse_click_consumes_the_hold(self):
        for source in ("corsair", "razer"):
            for manual in (True, False):
                with self.subTest(source=source, manual=manual):
                    self.start(source, manual)
                    for _ in range(3):
                        self.assertEqual(self.press()("to_after_key_up"), [("select", "release")])
                    button = self.press()
                    self.assertEqual(self.click(self.foreign), ["play_or_pause"])
                    self.assertEqual(self.click(self.wheel), [("codexTabWheelClick", "press")])
                    self.assertEqual(self.click(self.wheel), [])
                    # Lost/failed reopen can never issue a delayed close.
                    self.assertEqual(button("to_after_key_up"), [])
                    self.assertEqual(self.values[self.pending], 0)
                    self.assertEqual(self.click(self.wheel), ["play_or_pause"])
                    self.assertEqual(self.press()("to_after_key_up"), [("select", "release")])

    def test_release_rechecks_every_scope_and_always_clears_physical_state(self):
        for source in ("corsair", "razer"):
            for manual in (True, False):
                for cause in ("page", "target", "focus", "lease", "session"):
                    with self.subTest(source=source, manual=manual, cause=cause):
                        self.start(source, manual)
                        button = self.press()
                        if cause == "focus":
                            self.app = "com.google.Chrome"
                        else:
                            key, value = {"target": (self.selection, 3), "page": (self.page, 1),
                                          "lease": (self.lease, NOW), "session": (SESSION, NOW)}[cause]
                            self.values[key] = value
                        self.assertNotIn(("codexTabWheelClick", "press"), self.click(self.wheel))
                        self.assertEqual(button("to_after_key_up"), [])
                        self.assertEqual(self.values[self.pending], 0)
