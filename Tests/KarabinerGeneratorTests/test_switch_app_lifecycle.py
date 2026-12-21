# Run with make test-karabiner to check the Switch App and wheel-click lifetimes.
import json
import unittest
from collections import Counter
from pathlib import Path
from test_native_mode_routes import admitted, NOW


ROOT = Path(__file__).resolve().parents[2]
EXPORTS = ("agentic-mouse-runtime.json", "agentic-mouse.json")
LEASE = "agentic_mouse_session_unlocked_expires_at"
ORDERS = (("11", "wheel"), ("wheel", "11"))
# Both sides of the hold threshold, the chooser opening and a long hold.
OVERLAPS = (0, 40, 120, 199, 201, 230, 320, 470, 499, 501, 700, 3000)


def load(filename):
    return json.loads((ROOT / "Karabiner/generated" / filename).read_text())


class SwitchAppLifecycleTests(unittest.TestCase):
    def test_a_tap_switches_app_once_as_soon_as_it_is_released(self):
        for mouse in mice():
            for held in (0, 60, 150, 199, 201, 350):
                with self.subTest(source=mouse.source, held=held):
                    before = list(mouse.mac.apps)
                    mouse.down("11")
                    mouse.wait(held)
                    self.assertEqual(mouse.mac.apps, before, "nothing may switch while 11 is still undecided")
                    # No time passes after the release and no other input arrives.
                    mouse.up("11")
                    self.assertEqual(mouse.mac.apps[0], before[1])
                    self.assert_idle(mouse)

    def test_holding_opens_the_app_chooser_until_release(self):
        # Ethan: “now holding it doesn't even open the Switch app thing at all.”
        for mouse in mice():
            for choice in (0, 1, 2):
                with self.subTest(source=mouse.source, choice=choice):
                    before = list(mouse.mac.apps)
                    mouse.down("11")
                    mouse.wait(600)
                    self.assertTrue(mouse.mac.chooser_visible)
                    mouse.wait(5000)
                    self.assertTrue(mouse.mac.chooser_visible, "the chooser must stay open for a long hold")
                    self.assertTrue(mouse.mac.command, "macOS keeps the chooser only while Command is down")
                    mouse.mac.choose(choice)
                    mouse.up("11")
                    self.assertEqual(mouse.mac.apps[0], before[choice])
                    self.assert_idle(mouse)

    def test_the_wheel_moves_one_window_for_any_overlap_and_release_order(self):
        for panel in (0, 150, 290):  # How long this Mac takes to show the chooser.
            for mouse in mice(panel):
                for first, second in ORDERS:
                    for overlap in OVERLAPS:
                        for up, last in ((first, second), (second, first)):
                            with self.subTest(source=mouse.source, panel=panel, first=first,
                                              overlap=overlap, up=up):
                                apps, windows = list(mouse.mac.apps), mouse.mac.windows()
                                mouse.down(first)
                                mouse.wait(overlap)
                                mouse.down(second)
                                mouse.wait(80)
                                self.assertEqual(mouse.mac.windows(), windows[1:] + windows[:1])
                                mouse.up(up)
                                mouse.wait(400)
                                mouse.up(last)
                                self.assertEqual(mouse.mac.apps, apps, "a used 11 must never switch app")
                                self.assertEqual(mouse.mac.windows(), windows[1:] + windows[:1])
                                self.assertEqual(mouse.mac.media, 0)
                                self.assertEqual(mouse.mac.leaked, [], "no shortcut may reach the app")
                                self.assert_idle(mouse)

    def test_more_clicks_keep_cycling_and_either_button_can_stay_down(self):
        for mouse in mice():
            for first, second in ORDERS:
                for overlap in (0, 260, 900):
                    with self.subTest(source=mouse.source, first=first, overlap=overlap):
                        apps, windows = list(mouse.mac.apps), mouse.mac.windows()
                        mouse.down(first)
                        mouse.wait(overlap)
                        for click in range(1, 5):
                            mouse.down(second)
                            mouse.wait(90)
                            turn = click % len(windows)
                            self.assertEqual(mouse.mac.windows(), windows[turn:] + windows[:turn])
                            mouse.up(second)
                            mouse.wait(300)
                        # Swap which one stays down without ever releasing both.
                        mouse.down(second)
                        mouse.wait(90)
                        mouse.up(first)
                        mouse.down(first)
                        mouse.wait(90)
                        self.assertEqual(mouse.mac.windows(), windows)
                        mouse.up(second)
                        mouse.up(first)
                        self.assertEqual((mouse.mac.apps, mouse.mac.media, mouse.mac.leaked), (apps, 0, []))
                        self.assert_idle(mouse)

    def test_the_wheel_cancels_a_selection_already_made_in_the_chooser(self):
        for mouse in mice():
            apps, windows = list(mouse.mac.apps), mouse.mac.windows()
            mouse.down("11")
            mouse.wait(1200)
            mouse.mac.choose(2)
            mouse.down("wheel")
            mouse.wait(80)
            mouse.up("wheel")
            mouse.up("11")
            self.assertEqual(mouse.mac.apps, apps)
            self.assertEqual(mouse.mac.windows(), windows[1:] + windows[:1])

    def test_the_next_press_after_a_used_gesture_is_ordinary(self):
        for mouse in mice():
            for first, second in ORDERS:
                mouse.down(first)
                mouse.down(second)
                mouse.up(first)
                mouse.up(second)
                before = list(mouse.mac.apps)
                mouse.tap("11")
                self.assertEqual(mouse.mac.apps[0], before[1])
                played = mouse.mac.media
                mouse.tap("wheel")
                self.assertEqual(mouse.mac.media, played + 1)

    def test_different_mice_never_pair(self):
        for mouse in mice():
            other = "razer" if mouse.source == "corsair" else "corsair"
            mouse.values[f"agentic_mouse_{other}_wheel_play_pause_pending"] = 1
            before = list(mouse.mac.apps)
            mouse.tap("11")
            self.assertEqual(mouse.mac.apps[0], before[1])
            mouse.tap("wheel")
            self.assertEqual(mouse.mac.media, 1)
            for button in ("11", "wheel"):
                self.assertIsNone(mouse.match(button, {"vendor_id": 1, "product_id": 1}))
            # With 11 held on both mice there is no way to tell whose click it is.
            mouse.values[f"agentic_mouse_{other}_side_11_switch_app_pending"] = 1
            apps, windows = list(mouse.mac.apps), mouse.mac.windows()
            mouse.down("11")
            mouse.tap("wheel")
            mouse.wait(80)
            mouse.up("11")
            self.assertEqual((mouse.mac.apps, mouse.mac.windows(), mouse.mac.media), (apps, windows, 1))

    def test_a_lock_or_session_change_leaves_nothing_to_fire(self):
        for mouse in mice():
            for button in ("11", "wheel"):
                for reset in (False, True):
                    for held in (50, 900):
                        with self.subTest(source=mouse.source, button=button, reset=reset, held=held):
                            before = list(mouse.mac.apps)
                            mouse.down(button)
                            if reset:  # The app clears both halves on every session edge.
                                for name in ("side_11_switch_app", "wheel_play_pause"):
                                    mouse.values[f"agentic_mouse_{mouse.source}_{name}_pending"] = 0
                            else:
                                mouse.unlocked = False
                            mouse.wait(held)
                            mouse.up(button)
                            self.assertEqual((mouse.mac.apps, mouse.mac.media), (before, 0))
                            mouse.unlocked = True
                            mouse.wait(1)
                            self.assert_idle(mouse)

    def test_an_active_mode_keeps_its_own_button_11(self):
        for source in ("corsair", "razer"):
            mouse = Mouse(load(EXPORTS[0]), source)
            windows = mouse.mac.windows()
            mouse.values[f"agentic_mouse_mode_picker_{source}_expires_at"] = NOW + 10_000
            mouse.values[f"agentic_mouse_{source}_wheel_play_pause_pending"] = 1
            self.assertIsNone(mouse.match("11"))
            for state in (1, 2, NOW - 100, NOW + 5000):
                mouse.values[f"agentic_mouse_{source}_side_11_switch_app_pending"] = state
                mouse.tap("wheel")
                mouse.wait(80)
                self.assertEqual((mouse.mac.windows(), mouse.mac.media), (windows, 0))

    def test_the_replay_notices_the_mistakes_in_earlier_builds(self):
        # Earlier suites stayed green while the button was broken. Put each
        # mistake back and check that the outcome really changes.
        def rebuilt(change=None):
            mouse = Mouse(load(EXPORTS[0]), "corsair")
            hold = next(m for m in mouse.rules if m["from"] == mouse.inputs["11"][0] and "to_if_held_down" in m)
            early, late = (next(m for m in mouse.rules if m["to"] and m["to"][0].get("key_code") == key)
                           for key in ("tab", "escape"))
            if change:
                change(hold, early, late)
            return mouse

        def overlap(mouse, milliseconds):
            apps, windows = list(mouse.mac.apps), mouse.mac.windows()
            mouse.down("11")
            mouse.wait(milliseconds)
            mouse.tap("wheel")
            mouse.wait(80)
            mouse.up("11")
            return mouse.mac.apps == apps and mouse.mac.windows() == windows[1:] + windows[:1]

        # 487: a hold did nothing until it was released.
        mouse = rebuilt(lambda hold, early, late: hold.pop("to_if_held_down"))
        mouse.down("11")
        mouse.wait(600)
        self.assertFalse(mouse.mac.chooser_visible)
        # 484: Escape chased a chooser that was not on screen yet.
        mouse = rebuilt(lambda hold, early, late: early.update(to=late["to"]))
        self.assertFalse(overlap(mouse, 230))
        # 477: Command-Tab went out on the press, so a quick overlap met the same problem.
        def eager(hold, early, late):
            hold["parameters"]["basic.to_if_held_down_threshold_milliseconds"] = 0
            early.update(to=late["to"])
        self.assertFalse(overlap(rebuilt(eager), 60))
        # 478 to 487: a tap left Command down until the next key event.
        mouse = rebuilt(lambda hold, early, late: hold["to_after_key_up"].pop(1))
        mouse.tap("11")
        self.assertTrue(mouse.mac.command)

        for milliseconds in (60, 230, 900):
            self.assertTrue(overlap(rebuilt(), milliseconds))

    def test_every_switch_app_output_rechecks_the_session_lease(self):
        for filename in EXPORTS:
            outputs = [e for rule in load(filename)["rules"] for m in rule["manipulators"]
                       if "switch_app_pending" in str(m)
                       for field in ("to", "to_if_held_down", "to_after_key_up")
                       for e in m.get(field, []) if "set_variable" not in e]
            self.assertTrue(outputs)
            for e in outputs:
                self.assertTrue(any(LEASE in c.get("expression", "") for c in e["conditions"]), e)

    def test_release_bound_variables_survive_the_press_in_both_exports(self):
        # Karabiner releases non-final outputs immediately. An inline key_up_value
        # on one of those would clear a hold before the wheel arrives. Found and fixed by GPT-6.3 Astra.
        for filename in EXPORTS:
            for rule in load(filename)["rules"]:
                for binding in rule["manipulators"]:
                    outputs = binding.get("to", [])
                    for index, output in enumerate(outputs):
                        flag = output.get("set_variable", {})
                        if "key_up_value" in flag or "key_up_expression" in flag:
                            with self.subTest(filename=filename, flag=flag["name"]):
                                self.assertEqual(index, len(outputs) - 1)
                                self.assertTrue(output.get("repeat", True))

    def test_youtube_modifier_consumes_middle_click_before_global_media_and_releases_cleanly(self):
        runtime = load(EXPORTS[0])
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

    def assert_idle(self, mouse):
        self.assertFalse(mouse.mac.command, "Command is stuck down")
        self.assertIsNone(mouse.mac.chooser)
        for name in ("side_11_switch_app", "wheel_play_pause"):
            self.assertEqual(mouse.values.get(f"agentic_mouse_{mouse.source}_{name}_pending", 0), 0)


def mice(panel=150):
    for filename in EXPORTS:
        document = load(filename)
        for source in ("corsair", "razer"):
            yield Mouse(document, source, panel)


class Mac:
    """What Ethan sees: the front app, its windows and the app chooser.

    Escape only cancels a chooser that is on screen. That is inferred from his
    report that a quick overlap failed while a long hold worked. Only the live
    checklist can prove how macOS behaves. — Claude Opus 5.6
    """
    def __init__(self, panel):
        self.panel = panel
        self.apps = ["Chrome", "Finder", "Codex", "Notes"]
        self.open_windows = {app: [f"{app} {n}" for n in (1, 2, 3)] for app in self.apps}
        self.command = False
        self.chooser = None
        self.now = NOW
        self.media = 0
        self.leaked = []

    def windows(self):
        return list(self.open_windows[self.apps[0]])

    @property
    def chooser_visible(self):
        return self.chooser is not None and self.now >= self.chooser["opened"] + self.panel

    def choose(self, index):
        self.chooser["selected"] = index

    def set_command(self, down):
        self.command = down
        if not down and self.chooser:
            self.apps.insert(0, self.apps.pop(self.chooser["selected"]))
            self.chooser = None

    def key(self, code, modifiers):
        if code == "play_or_pause":
            self.media += 1
        elif code == "tab" and self.command:
            if self.chooser is None:
                self.chooser = {"opened": self.now, "selected": 0}
            step = -1 if "left_shift" in modifiers else 1
            self.chooser["selected"] = (self.chooser["selected"] + step) % len(self.apps)
        elif code == "escape" and self.chooser_visible:
            self.chooser = None
        else:
            self.leaked.append(code)

    def next_window(self):
        # The app posts a complete Command–grave, ending with Command up.
        if self.chooser:
            self.chooser["selected"] = max(0, self.chooser["selected"] - 1)
            self.set_command(False)
        else:
            windows = self.open_windows[self.apps[0]]
            windows.append(windows.pop(0))


class Mouse:
    """Replay the ordered rules with the timing Karabiner gives them.

    Karabiner lifts a shortcut's own modifiers lazily, so macOS only hears about
    it at the next real key event. A repeating final event stays down until its
    button is released. A mandatory modifier is lifted while its route runs.
    """
    SETTLE = 60  # NextWindowCommand.settle

    def __init__(self, document, source, panel=150):
        self.source = source
        self.mac = Mac(panel)
        self.rules = next(r for r in document["rules"]
                          if r["description"] == f"Agentic Mouse — {source.title()} base layer")["manipulators"]
        bindings = json.loads((ROOT / "Karabiner/bindings/bindings.json").read_text())["bindings"]
        self.inputs = {}
        for button, suffix in (("11", "side-11-switch-app"), ("wheel", "wheel-play-pause")):
            b = next(b for b in bindings if b["id"] == f"{source}-{suffix}")
            self.inputs[button] = (b["from"], b["conditions"][0]["identifiers"][0])
        # Keep only these two inputs. The replay asks for a match thousands of times.
        self.rules = [m for m in self.rules if any(self.uses(m, event) for event, _ in self.inputs.values())]
        self.now = NOW
        self.unlocked = True
        self.values = {LEASE: NOW + 3000}
        self.modifiers = Counter()
        self.downs = {}
        self.queue = []

    @staticmethod
    def uses(route, event):
        return all(route["from"].get(k) == v for k, v in event.items() if k != "modifiers")

    def admits(self, conditions, device=None):
        conditions = [{**c, "expression": c["expression"].replace("system.now.milliseconds", str(self.now))}
                      if "expression" in c else c for c in conditions]
        return admitted(conditions, self.values, device or {}, "com.google.Chrome")

    def match(self, button, device=None):
        event, actual = self.inputs[button]
        pressed = set(+self.modifiers)
        for m in self.rules:
            if not self.uses(m, event):
                continue
            wanted = m["from"].get("modifiers", {})
            required, optional = set(wanted.get("mandatory", [])), set(wanted.get("optional", []))
            if not required <= pressed or ("any" not in optional and pressed - required - optional):
                continue
            if self.admits(m["conditions"], device or actual):
                return m
        return None

    def wait(self, milliseconds):
        end = self.now + milliseconds
        while True:
            due = min((item for item in self.queue if item[0] <= end), key=lambda item: item[0], default=None)
            self.now = self.mac.now = due[0] if due else end
            self.values[LEASE] = self.now + 3000 if self.unlocked else 0
            if due is None:
                return
            self.queue.remove(due)
            due[1]()

    def down(self, button):
        route = self.match(button)
        assert route is not None
        press = {"route": route, "held": []}
        self.downs[button] = press
        lifted = route["from"].get("modifiers", {}).get("mandatory", [])
        self.modifiers.subtract(lifted)
        self.emit(route["to"], press)
        self.modifiers.update(lifted)
        if "to_if_held_down" in route:
            def hold():
                if self.downs.get(button) is press:
                    self.emit(route["to_if_held_down"], press)
            threshold = route["parameters"]["basic.to_if_held_down_threshold_milliseconds"]
            self.queue.append((self.now + threshold, hold))

    def up(self, button):
        press = self.downs.pop(button)
        for modifier in press["held"]:
            self.modifiers[modifier] -= 1
            self.report_modifiers()
        self.emit(press["route"].get("to_after_key_up", []))

    def tap(self, button):
        self.down(button)
        self.wait(50)
        self.up(button)

    def report_modifiers(self):
        if (self.modifiers["left_command"] > 0) != self.mac.command:
            self.mac.set_command(self.modifiers["left_command"] > 0)

    def emit(self, outputs, press=None):
        # Karabiner filters the complete output list before applying any writes.
        batch = [e for e in outputs if self.admits(e.get("conditions", []))]
        for index, e in enumerate(batch):
            if "set_variable" in e:
                v = e["set_variable"]
                self.values[v["name"]] = v["value"] if "value" in v else self.later(v["expression"])
            elif "send_user_command" in e:
                payload = dict(e["send_user_command"]["payload"])
                delay = self.SETTLE if payload.pop("closes_chooser", False) else 0
                assert payload == {"command": "agentic_mouse_next_window", "source": self.source, "physical_cell": 11}
                assert e["repeat"] is False
                if delay:
                    self.queue.append((self.now + delay, self.mac.next_window))
                else:
                    self.mac.next_window()
            elif e.get("key_code") == "left_command":
                self.modifiers["left_command"] += 1
                self.report_modifiers()
                if press is not None and index == len(batch) - 1 and e.get("repeat", True):
                    press["held"].append("left_command")
                else:
                    self.modifiers["left_command"] -= 1
                    self.report_modifiers()
            else:
                modifiers = e.get("modifiers", [])
                self.modifiers.update(modifiers)
                self.report_modifiers()
                self.mac.key(e.get("key_code", e.get("consumer_key_code")), modifiers)
                self.modifiers.subtract(modifiers)

    def later(self, value):
        base, offset = value.split(" + ")
        assert base == "system.now.milliseconds"
        return self.now + int(offset)


if __name__ == "__main__":
    unittest.main()
