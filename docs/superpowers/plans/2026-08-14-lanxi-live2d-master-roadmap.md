# Lanxi Live2D Unity Master Roadmap

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this roadmap task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Deliver a quality-first, full-body Live2D Lanxi desktop companion for Windows without modifying or reading ChatGPT/Codex content.

**Architecture:** Unity 6.3 LTS hosts the Cubism model in an isolated transparent Windows overlay. Window habitat, behavior, state bridge, audio analysis, tracking inputs, and model runtime remain separate adapters around a deterministic behavior core.

**Tech Stack:** Unity 6.3 LTS, URP, C#, Live2D Cubism 5 SDK for Unity R5, Cubism MotionSync, Win32 APIs, WASAPI, PowerShell 5.1, Unity Test Framework.

**Current trial override (2026-08-14):** User-approved Gate 1 execution uses installed Unity `6000.5.8f1` provisionally. Unity `6000.3.11f1` remains the official Live2D-tested fallback until the 6.5 URP/Cubism/overlay/build matrix passes.

## Global Constraints

- Project root is exactly `D:\Devs\Live2D`.
- The approved design snapshot is `C:\Users\jimmy\Documents\Codex\2026-08-14\project-delivery-hub-plugin-project-delivery\outputs\2026-08-14-lanxi-live2d-unity-design.md`, SHA-256 `4EB7B83FCED7701AFD68DF4561B36C43A349128B0A5848C267FB347B0AA3F28E`.
- Runtime baseline is Unity 6.3 LTS, URP, and Cubism 5 SDK for Unity R5.
- Preserve the existing native sprite pet; the Unity application is external.
- Do not modify ChatGPT/Codex, inspect chat content, capture its UI, intercept its traffic, or listen beyond loopback.
- Quality is prioritized over 60 FPS; the target machine defaults to quality textures at 30 FPS.
- Camera, microphone, and computer-audio capture are opt-in and local-only.
- Do not activate the one-time Cubism PRO trial before the layered art is approved and formal rigging is ready to start.
- The user must personally accept Unity/Live2D agreements, select license eligibility, sign in, and approve any purchase.
- System-sensitive writes follow preflight, recoverable backup, write, authoritative reread, minimal independent test, and rollback-on-failure.
- Do not create `.bak`, timestamp backups, installer caches, logs, generated Unity folders, or temporary evidence in tracked delivery paths.

---

## Delivery Sequence

| Phase | Independently testable outcome | Detailed plan status |
|---|---|---|
| 1. Toolchain and runtime prototype | Signed toolchain evidence plus a Windows x64 Unity/Cubism sample with transparent overlay, target-window detection, full click-through toggle, placement, and recovery | Ready: `docs/superpowers/plans/2026-08-14-lanxi-phase-1-runtime-prototype.md` |
| 2. Layered Lanxi art | Approved 6000px+ layered master, transparent part exports, importable PSD, lower-body occlusion coverage | Write after Phase 1 acceptance |
| 3. Cubism rig | Exported model, expressions, physics, and motions that pass three-size and extreme-pose visual QA | Write after art approval and PRO eligibility proof |
| 4. Companion runtime | Window habitat, behavior core, loopback bridge, audio modes, simulated tracking, settings, privacy, and recovery | Write after model export contract is frozen |
| 5. Packaging and acceptance | Reproducible Windows x64 package, performance/privacy evidence, long-run test, docs, and uninstall path | Write after Phase 4 integration passes |

## Roadmap Gates

- [ ] **Gate 1:** Phase 1 prototype proves Unity/Cubism/Win32 viability on the GT 740 without activating the Cubism PRO trial.
- [ ] **Gate 2:** Layered art review proves identity, lower-body coverage, and target enlargement quality before rigging.
- [ ] **Gate 3:** Rig review proves model fidelity, motion, physics, and texture strategy before full runtime integration.
- [ ] **Gate 4:** Runtime review proves isolation, privacy, state/audio degradation, and multi-monitor behavior.
- [ ] **Gate 5:** Final evidence binds the exact source revision, build, test results, model assets, and packaging output.

## Current Decision

Execute only Phase 1 next. Do not start formal art production, activate Cubism PRO, or implement camera/microphone/audio analysis until Phase 1 evidence updates `CURRENT-DECISION-STATE.md` and clears Gate 1.
