---
name: agentic-mouse-project
description: Mandatory Agentic Mouse project contracts for physical controls, runtime modes, HUDs, app-specific mappings, Magic Wand, tests and related source. Use before Agentic Mouse project work, including single-mouse button requests, handoffs and checking differences between mice (for example Corsair 6 / Razer 4).
---

# Agentic Mouse project contracts

## Continuous improvement

When installed, read and follow Skill Factory’s shared guidance at `~/.codex/skills/skill-factory/references/continuous-improvement.md` before updating this skill. Preserve Ethan's requirements and unrelated edits. Improve these contracts when verified durable project lessons or user-requested changes warrant it; keep conditional details in the relevant reference, avoid duplicate sources and validate the result. Mark agent-initiated changes with a dated Self-improved note and evidence; distinguish Ethan's requested corrections.

## Skill usage announcement

Tell Ethan this skill is in use and briefly why before taking skill-directed action, using the applicable response preferences.

Read [user-preferences.md](user-preferences.md) only when an earlier choice or open question needs private preference evidence.

## Shared mouse-button requests

Before interpreting, implementing, testing or handing off a button request, read and follow the [shared physical-cell rule in AGENTS.md](../../../AGENTS.md). Ethan is naming the mouse he happens to be using. “If I say put it on Corsair 6, it also means put it on Razer 4” without a second request. Resolve either printed number through [PhysicalCell](../../../Sources/ScimitarKit/App/PhysicalCell.swift). Carry the shared position and both printed numbers through any handoff. Choosing an action never adds a device restriction.

“They should be using the same code, it's just maps at the final layer to different buttons.” Define the action once by physical cell. Keep device translation at the input and display edges. Use the same action for dispatch, HUD, setup and simulator. Preserve independent device state and the explicitly requested exceptions in [physical controls](references/physical-controls.md). Existing overrides and tests are no authority to split an action.

For a mapping change or mismatch, check actual dispatch on both mouse paths and run `make test-site`. Run the [all-page comparison](../../../Tests/ShowcaseTests/shared-controls.mjs) on both the export and the installed app with `node Tests/ShowcaseTests/shared-controls.mjs <map>`. Use `.build.noindex/site/simulator-data.json` and `/Applications/AgenticMouse.app/Contents/Resources/SetupMap.json` respectively. When fixing a split, reproduce it with the check first. An instruction edit or a tracked issue alone leaves the runtime defect open. User reaffirmed — 2026-12-02 and 2026-12-27.

## Read the applicable contracts

- For native app source or tests, device mapping, mouse controls, modes, HUDs, runtime behavior, Karabiner, iCUE, or a related showcase, read [physical controls](references/physical-controls.md).
- For an app-specific mapping or mode, read physical controls and [app modes](references/app-modes.md).
- For Magic Wand work, read physical controls and [wand](references/wand.md). The repository AGENTS.md also retains its separate Opus UX and restart requirements.
- For work that does not affect these behaviors, apply the repository AGENTS.md. If unsure what applies, read all three references.

## Done

Preserve applicable contracts and existing work, run the checks appropriate to the actual change, and distinguish verified tests from unverified physical behavior and installation.
