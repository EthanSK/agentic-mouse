# Run with make test-karabiner to check the Switch App and wheel-click lifetimes.
import json
import unittest
from pathlib import Path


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
    def test_button_11_never_opens_the_app_chooser_before_the_wheel_can_win(self):
        action = load_jsonc(ACTION)["manipulator"]
        flag = "$binding_variable"
        self.assertEqual(action, {
            "to": [{"set_variable": {"name": flag, "value": 1}}],
            "to_after_key_up": [
                {"key_code": "tab", "modifiers": ["left_command"], "repeat": False,
                 "conditions": [{"type": "variable_if", "name": flag, "value": 1}]},
                {"set_variable": {"name": flag, "value": 0}},
            ],
        })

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
                pending = f"agentic_mouse_{source}_side_11_switch_app_pending"
                self.assertEqual(suppress["to"], [{
                    "set_variable": {"name": pending, "value": 4},
                    "conditions": [{"type": "expression_if", "expression": f"{pending} != 0"}],
                }])
                self.assertEqual(wheel_routes[-1]["to"][0]["consumer_key_code"], "play_or_pause")

    def test_only_an_unused_release_switches_apps_on_both_mice(self):
        for filename in ("agentic-mouse.json", "agentic-mouse-runtime.json"):
            document = json.loads((ROOT / "Karabiner/generated" / filename).read_text())
            for source, other, vendor, product, key in (
                ("corsair", "razer", 6940, 11008, "keypad_hyphen"),
                ("razer", "corsair", 5426, 141, "hyphen"),
            ):
                with self.subTest(filename=filename, source=source):
                    rule = next(r for r in document["rules"] if r["description"] == f"Agentic Mouse — {source.title()} base layer")
                    routes = rule["manipulators"]
                    flag = f"agentic_mouse_{source}_side_11_switch_app_pending"
                    hold = next(m for m in routes if m["from"].get("key_code") == key)
                    self.assertEqual(hold["to"], [{"set_variable": {"name": flag, "value": 1}}])
                    release, clear = hold["to_after_key_up"]
                    self.assertEqual(clear, {"set_variable": {"name": flag, "value": 0}})
                    self.assertEqual(release["key_code"], "tab")
                    self.assertEqual(release["modifiers"], ["left_command"])
                    self.assertFalse(release["repeat"])
                    guards = [c for c in hold["conditions"] if c["type"].startswith("expression_")]
                    self.assertTrue(any("session_unlocked" in c["expression"] for c in guards))
                    if "runtime" in filename:
                        self.assertTrue(any(f"mode_picker_{source}_expires_at" in c["expression"] for c in guards))
                    self.assertCountEqual(release["conditions"], [
                        {"type": "variable_if", "name": flag, "value": 1}, *guards,
                    ])
                    wheel = [m for m in routes if m["from"].get("pointing_button") == "button3"]
                    first = next(i for i, m in enumerate(wheel) if any(c.get("name") == flag for c in m["conditions"]))
                    overview, leave, cycle, suppress = wheel[first:first+4]
                    self.assertEqual(wheel[-1]["to"][0]["consumer_key_code"], "play_or_pause")
                    if "runtime" in filename:
                        self.assertLess(first + 3, next(i for i,m in enumerate(wheel) if any(
                            e.get("send_user_command", {}).get("payload", {}).get("command") ==
                            "agentic_mouse_vscode_stage_preview_play" for e in m.get("to", []))))
                    device = {"type": "device_if", "identifiers": [
                        {"vendor_id": vendor, "product_id": product, "is_pointing_device": True}]}
                    for m in wheel:
                        self.assertIn(device, m["conditions"])
                    advance = {"key_code": "grave_accent_and_tilde", "modifiers": ["left_command"], "repeat": False}
                    for state, route, keys, after in [
                        (1, overview, [{"key_code": "down_arrow", "modifiers": ["left_control", "fn"], "repeat": False}], 2),
                        (2, leave, [{"key_code": "escape", "repeat": False}, advance], 3),
                        (3, cycle, [advance], 3),
                    ]:
                        self.assertEqual(route["from"]["modifiers"], {"optional": ["caps_lock"]})
                        self.assertCountEqual(route["conditions"], [device, *guards,
                            {"type": "expression_if", "expression": f"agentic_mouse_{other}_side_11_switch_app_pending == 0"},
                            {"type": "variable_if", "name": flag, "value": state}])
                        events = route["to"]
                        for event in events:
                            if "key_code" in event:
                                self.assertTrue(any("session_unlocked" in c["expression"] for c in event["conditions"]))
                        expected = keys + ([{"set_variable": {"name": flag, "value": after}}] if state != after else [])
                        self.assertEqual([{k: v for k, v in e.items() if k != "conditions"} for e in events], expected)
                        self.assertNotEqual(after, release["conditions"][0]["value"])
                    self.assertEqual(suppress["from"]["modifiers"], {"optional": ["any"]})
                    self.assertIn({"type": "expression_if", "expression": f"{flag} != 0"}, suppress["conditions"])
                    self.assertEqual(suppress["to"][0], {"set_variable": {"name": flag, "value": 4}})
                    second = f"agentic_mouse_{other}_side_11_switch_app_pending"
                    self.assertEqual(suppress["to"][1:], [{
                        "set_variable": {"name": second, "value": 4},
                        "conditions": [{"type": "expression_if", "expression": f"{second} != 0"}],
                    }])


if __name__ == "__main__":
    unittest.main()
