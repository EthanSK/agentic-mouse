# Run with make test-karabiner to check the Switch App and wheel-click lifetimes.
import json
import unittest
from pathlib import Path
from test_native_mode_routes import admitted, NOW


ROOT = Path(__file__).resolve().parents[2]
ACTION = (
    ROOT
    / "Karabiner"
    / "actions"
    / "app-switching"
    / "hold-open-app-switcher.jsonc"
)


def load_jsonc(path: Path) -> dict:
    return json.loads(
        "\n".join(
            line
            for line in path.read_text(encoding="utf-8").splitlines()
            if not line.lstrip().startswith("//")
        )
    )


class SwitchAppLifecycleTests(unittest.TestCase):
    def test_short_tap_does_not_wait_for_a_second_press(self):
        m = load_jsonc(ACTION)["manipulator"]
        self.assertEqual(m["to"], [{"set_variable": {"name": "$binding_variable", "value": 1}}])
        self.assertNotIn("to_delayed_action", m)
        self.assertNotIn("to_if_alone", m)
        self.assertEqual(m["parameters"], {"basic.to_if_held_down_threshold_milliseconds": 160})
        self.assertEqual(m["to_if_held_down"][-1]["key_code"], "left_command")
        self.assertIs(m["to_if_held_down"][-1]["repeat"], True)
        self.assertFalse(m["to_after_key_up"][0]["repeat"])

    def test_release_bound_variables_survive_the_press_in_both_exports(self):
        # Karabiner releases non-final outputs immediately. An inline key_up_value
        # on one of those would clear a hold before the wheel arrives. Found and fixed by GPT-6.3 Astra.
        for filename in ("agentic-mouse.json", "agentic-mouse-runtime.json"):
            document = json.loads((ROOT / "Karabiner/generated" / filename).read_text())
            for rule in document["rules"]:
                for binding in rule["manipulators"]:
                    outputs = binding.get("to", [])
                    for index, output in enumerate(outputs):
                        flag = output.get("set_variable", {})
                        if "key_up_value" in flag or "key_up_expression" in flag:
                            with self.subTest(filename=filename, flag=flag["name"]):
                                self.assertEqual(index, len(outputs) - 1)
                                self.assertTrue(output.get("repeat", True))

    def test_youtube_modifier_consumes_middle_click_before_global_media_and_releases_cleanly(self):
        runtime = json.loads((ROOT / "Karabiner/generated/agentic-mouse-runtime.json").read_text())
        for source, vendor, product in [("corsair", 6940, 11008), ("razer", 5426, 141)]:
            with self.subTest(source=source):
                rule = next(r for r in runtime["rules"] if r["description"] == f"Agentic Mouse — {source.title()} base layer")
                hold = next(m for m in rule["manipulators"] if any(
                    e.get("send_user_command", {}).get("payload", {}).get("control") == "youtubeScrub"
                    for e in m.get("to", [])))
                variable = hold["to"][-1]["set_variable"]
                self.assertEqual((variable["value"], variable["key_up_value"]), (1, 0))
                wheel_routes = [m for m in rule["manipulators"] if m["from"].get("pointing_button") == "button3"]
                toggle, suppress = wheel_routes[:2]
                for route in [toggle, suppress]:
                    self.assertIn({"type": "device_if", "identifiers": [{"vendor_id": vendor, "product_id": product, "is_pointing_device": True}]}, route["conditions"])
                    self.assertIn({"type": "variable_if", "name": variable["name"], "value": 1}, route["conditions"])
                    self.assertTrue(any("session_unlocked" in c.get("expression", "") for c in route["conditions"]))
                self.assertEqual(toggle["to"][0]["send_user_command"]["payload"], {
                    "command": "agentic_mouse_youtube_playback_toggle", "source": source, "physical_cell": 6,
                })
                self.assertFalse(toggle["to"][0]["repeat"])
                self.assertTrue(toggle["to"][0]["conditions"], "command dispatch must recheck session admission")
                self.assertTrue(any(f"mode_picker_{source}_expires_at" in c.get("expression", "") and c["type"] == "expression_unless" for c in toggle["conditions"]))
                self.assertTrue(any("switch_app" in c.get("expression", "") for c in toggle["conditions"]))
                self.assertEqual(suppress["to"], [], "a rejected held chord must never fall through to the macOS media toggle")
                self.assertEqual(wheel_routes[-1]["to_after_key_up"][0]["consumer_key_code"], "play_or_pause")

    def test_both_orders_releases_repeated_clicks_and_next_solo_press(self):
        for replay in self.replays():
            for first, second in (("11", "wheel"), ("wheel", "11")):
                for up, last in ((first, second), (second, first)):
                    with self.subTest(source=replay.source, first=first, up=up):
                        self.assertEqual(replay.down(first), [])
                        self.assertEqual(replay.down(second), [EXPOSE])
                        # Even a queued hold check must not switch after either press order.
                        self.assertEqual(replay.hold(), [])
                        self.assertEqual(replay.up(up), [])
                        self.assertEqual(replay.up(last), [])
                        self.assertEqual(replay.down("11"), [])
                        self.assertEqual(replay.up("11"), [SWITCH])
                        self.assertEqual(replay.down("wheel"), [])
                        self.assertEqual(replay.up("wheel"), [MEDIA])
                replay.down(first)
                for keys in ([EXPOSE], [ESCAPE, NEXT], [NEXT], [NEXT]):
                    self.assertEqual(replay.down(second), keys)
                    self.assertEqual(replay.up(second), [])
                self.assertEqual(replay.up(first), [])

    def test_hold_opens_chooser_once_and_only_cancels_it_when_open(self):
        for replay in self.replays():
            for clicks in range(5):
                self.assertEqual(replay.down("11"), [])
                self.assertEqual(replay.hold(), [SWITCH, COMMAND])
                for step in range(clicks):
                    expected = [[CANCEL, EXPOSE], [ESCAPE, NEXT], [NEXT], [NEXT]][step]
                    self.assertEqual(replay.down("wheel"), expected)
                    self.assertEqual(replay.up("wheel"), [])
                self.assertEqual(replay.up("11"), [])

    def test_chrome_gets_window_shortcuts_after_keyboard_translation(self):
        # The virtual keyboard's FnKeyboardUsageMap translates Fn + Down into
        # Page Down before shortcuts are matched. Found and fixed by GPT-6.3 Astra.
        def translated(key, modifiers):
            if key == "down_arrow" and "fn" in modifiers:
                return "page_down", tuple(m for m in modifiers if m != "fn")
            return key, modifiers

        for first, second, chooser in (("wheel", "11", False), ("11", "wheel", False), ("11", "wheel", True)):
            for replay in self.replays():
                replay.bundle = "com.google.Chrome"
                with self.subTest(source=replay.source, first=first, chooser=chooser):
                    self.assertEqual(replay.down(first), [])
                    if chooser:
                        self.assertEqual(replay.hold(), [SWITCH, COMMAND])
                    for expected in ([CANCEL, EXPOSE] if chooser else [EXPOSE], [ESCAPE, NEXT], [NEXT]):
                        shortcuts = [translated(*event) for event in replay.down(second)]
                        self.assertNotIn(("page_down", ("left_control",)), shortcuts, "Chrome Next Tab")
                        self.assertEqual(shortcuts, expected)
                        self.assertEqual(replay.up(second), [])
                    self.assertEqual(replay.up(first), [])

    def test_no_stale_output_after_session_reset_or_rejected_lease(self):
        for replay in self.replays():
            for button in ("11", "wheel"):
                for reset in (False, True):
                    replay.down(button)
                    if reset:
                        replay.values = {LEASE: NOW + 1000}
                    else:
                        replay.values[LEASE] = 0
                    self.assertEqual(replay.hold(), [])
                    self.assertEqual(replay.up(button), [])
                    replay.values = {LEASE: NOW + 1000}

    def test_different_mice_and_other_devices_do_not_pair(self):
        for replay in self.replays():
            other = "razer" if replay.source == "corsair" else "corsair"
            for button in ("11", "wheel"):
                replay.values[f"agentic_mouse_{other}_wheel_play_pause_pending"] = 1
                self.assertEqual(replay.down(button), [])
                self.assertEqual(replay.up(button), [MEDIA if button == "wheel" else SWITCH])
                self.assertIsNone(replay.match(button, {"vendor_id": 1, "product_id": 1}))
            replay.values[f"agentic_mouse_{other}_side_11_switch_app_pending"] = 1
            replay.down("11")
            self.assertEqual(replay.down("wheel"), [])
            self.assertEqual(replay.up("wheel"), [])
            self.assertEqual(replay.up("11"), [])

    def test_active_mode_never_opens_default_windows(self):
        for replay in self.replays(runtime_only=True):
            replay.values[f"agentic_mouse_mode_picker_{replay.source}_expires_at"] = NOW + 2000
            replay.values[f"agentic_mouse_{replay.source}_wheel_play_pause_pending"] = 1
            self.assertIsNone(replay.match("11"))
            replay.values[f"agentic_mouse_{replay.source}_side_11_switch_app_pending"] = 1
            self.assertEqual(replay.down("wheel"), [])
            self.assertEqual(replay.up("wheel"), [])

    @staticmethod
    def replays(runtime_only=False):
        for filename in ("agentic-mouse-runtime.json", "agentic-mouse.json"):
            doc = json.loads((ROOT / "Karabiner/generated" / filename).read_text())
            for source in ("corsair", "razer"):
                yield SwitchReplay(doc, source)
            if runtime_only:
                break


LEASE = "agentic_mouse_session_unlocked_expires_at"
COMMAND = ("left_command", ())
SWITCH = ("tab", ("left_command",))
MEDIA = ("play_or_pause", ())
EXPOSE = ("down_arrow", ("left_control",))
ESCAPE = ("escape", ())
CANCEL = ("escape", ("left_command",))
NEXT = ("grave_accent_and_tilde", ("left_command",))


class SwitchReplay:
    """Replay actual ordered rules, retaining each button's own release handler."""
    def __init__(self, doc, source):
        self.source = source
        self.bundle = "com.apple.finder"
        self.rules = next(r for r in doc["rules"]
                          if r["description"] == f"Agentic Mouse — {source.title()} base layer")["manipulators"]
        bindings = json.loads((ROOT / "Karabiner/bindings/bindings.json").read_text())["bindings"]
        self.inputs = {}
        for button, suffix in (("11", "side-11-switch-app"), ("wheel", "wheel-play-pause")):
            b = next(b for b in bindings if b["id"] == f"{source}-{suffix}")
            self.inputs[button] = (b["from"], b["conditions"][0]["identifiers"][0])
        self.values = {LEASE: NOW + 1000}
        self.downs = {}
        self.modifiers = set()

    def match(self, button, device=None):
        event, actual = self.inputs[button]
        for m in self.rules:
            if any(m["from"].get(k) != v for k, v in event.items() if k != "modifiers"):
                continue
            mods = m["from"].get("modifiers", {})
            required, optional = set(mods.get("mandatory", [])), set(mods.get("optional", []))
            if not required <= self.modifiers or ("any" not in optional and self.modifiers - required - optional):
                continue
            if admitted(m["conditions"], self.values, device or actual, self.bundle):
                return m

    def emit(self, outputs):
        # Karabiner filters the complete output list before applying any writes.
        batch = [e for e in outputs if admitted(e.get("conditions", []), self.values, {}, self.bundle)]
        result = []
        for e in batch:
            if "set_variable" in e:
                variable = e["set_variable"]
                self.values[variable["name"]] = variable["value"]
            else:
                result.append((e.get("key_code", e.get("consumer_key_code")), tuple(e.get("modifiers", []))))
        return result

    def down(self, button):
        route = self.match(button)
        assert route is not None
        self.downs[button] = route
        return self.emit(route["to"])

    def hold(self):
        result = self.emit(self.downs.get("11", {}).get("to_if_held_down", []))
        if COMMAND in result:
            self.modifiers.add("left_command")
        return result

    def up(self, button):
        if button == "11":
            self.modifiers.clear()
        return self.emit(self.downs.pop(button).get("to_after_key_up", []))


if __name__ == "__main__":
    unittest.main()
