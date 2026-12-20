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
    def test_action_sends_one_command_tab_then_holds_command_until_source_release(self):
        action = load_jsonc(ACTION)
        manipulator = action["manipulator"]

        self.assertEqual(
            manipulator["to"],
            [
                {"set_variable": {"name": "$binding_variable", "value": 1}},
                {
                    "key_code": "tab",
                    "modifiers": ["left_command"],
                    "repeat": False,
                },
                {
                    "key_code": "left_command",
                    "repeat": True,
                },
            ],
        )

        serialized = json.dumps(manipulator)
        self.assertNotIn("sticky_modifier", serialized)
        self.assertNotIn("send_user_command", serialized)
        self.assertNotIn("parameters", manipulator)
        self.assertEqual(manipulator["to_after_key_up"], [
            {"set_variable": {"name": "$binding_variable", "value": 0}},
        ])
        self.assertNotIn("to_delayed_action", manipulator)
        self.assertNotIn("to_if_held_down", manipulator)
        self.assertNotIn("to_if_alone", manipulator)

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
                self.assertEqual(wheel_routes[-1]["to"][0]["consumer_key_code"], "play_or_pause")

    def test_wheel_click_cancels_before_showing_windows_and_keeps_plain_play_pause(self):
        runtime = json.loads((ROOT / "Karabiner/generated/agentic-mouse-runtime.json").read_text())
        for name, other, vendor, product, switch_key in (
            ("corsair", "razer", 6940, 11008, "keypad_hyphen"),
            ("razer", "corsair", 5426, 141, "hyphen"),
        ):
            with self.subTest(source=name):
                rule = next(r for r in runtime["rules"] if r["description"] == f"Agentic Mouse — {name.title()} base layer")
                hold = next(m for m in rule["manipulators"] if m["from"].get("key_code") == switch_key)
                variable = hold["to"][0]["set_variable"]
                flag = f"agentic_mouse_{name}_side_11_switch_app_pending"
                self.assertEqual(variable, {"name": flag, "value": 1})
                self.assertEqual(hold["to_after_key_up"], [
                    {"set_variable": {"name": flag, "value": 0}},
                ])
                wheel_routes = [m for m in rule["manipulators"] if m["from"].get("pointing_button") == "button3"]
                expose = next(m for m in wheel_routes if m["from"]["modifiers"].get("mandatory") == ["left_command"])
                index = wheel_routes.index(expose)
                first_cycle, cycle, suppress = wheel_routes[index+1:index+4]
                play_pause = wheel_routes[-1]
                self.assertLess(wheel_routes.index(suppress), next(i for i,m in enumerate(wheel_routes) if any(e.get("send_user_command", {}).get("payload", {}).get("command") == "agentic_mouse_vscode_stage_preview_play" for e in m.get("to", []))))
                for route in wheel_routes:
                    self.assertIn({
                        "type": "device_if",
                        "identifiers": [{"vendor_id": vendor, "product_id": product, "is_pointing_device": True}],
                    }, route["conditions"])
                self.assertEqual(expose["from"]["modifiers"], {
                    "mandatory": ["left_command"],
                    "optional": ["caps_lock"],
                })
                self.assertIn({"type": "variable_if", "name": variable["name"], "value": 1}, expose["conditions"])
                self.assertTrue(any(other in c.get("expression", "") and c["type"] == "expression_if"
                                    for c in expose["conditions"]))
                self.assertTrue(any(f"mode_picker_{name}_expires_at" in c.get("expression", "")
                                    and c["type"] == "expression_unless" for c in expose["conditions"]))
                outputs = [{k: v for k, v in e.items() if k != "conditions"} for e in expose["to"]]
                self.assertEqual(outputs, [
                    {"key_code": "escape", "modifiers": ["left_command"], "repeat": False},
                    {"key_code": "down_arrow", "modifiers": ["left_control", "fn"], "repeat": False},
                    {"set_variable": {"name": variable["name"], "value": 2}},
                ])
                self.assertTrue(all(e["conditions"] for e in expose["to"][:2]), "native output must stay unlock-gated")
                # After App Exposé, leave the overview once. More wheel clicks
                # must advance one window each, without Escape reaching the app.
                advance = {"key_code": "grave_accent_and_tilde", "modifiers": ["left_command"], "repeat": False}
                for route, state, expected in (
                    (first_cycle, 2, [outputs[0], advance, {"set_variable": {"name": flag, "value": 3}}]),
                    (cycle, 3, [advance]),
                ):
                    self.assertEqual(route["from"], expose["from"])
                    self.assertEqual(route["conditions"], [
                        {**c, "value": state} if c.get("name") == flag else c for c in expose["conditions"]
                    ])
                    self.assertEqual([{k: v for k, v in e.items() if k != "conditions"} for e in route["to"]], expected)
                    for event in route["to"]:
                        if "key_code" in event:
                            self.assertEqual(event["conditions"], expose["to"][0]["conditions"])
                self.assertEqual(suppress["to"], [])
                self.assertIn({"type": "expression_if", "expression": f"{flag} != 0"}, suppress["conditions"])
                self.assertEqual(play_pause["from"]["modifiers"], {"optional": ["any"]})
                self.assertEqual(play_pause["to"][0]["consumer_key_code"], "play_or_pause")


if __name__ == "__main__":
    unittest.main()
