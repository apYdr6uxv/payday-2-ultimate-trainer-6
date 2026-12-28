# Change Log

## [Unreleased]

### Changed

- **Fork documentation restructured** — new `README.md` landing page carrying the fork notice and links to both readmes; new `FORK.md` with the fork's own documentation and install instructions (Node.js 24 LTS installed by the user from the official source); upstream docs renamed to `README-original.md` / `README-original.zh.md`
- **Repository links repointed to the fork** — app update checker, GitHub star and bug-report links, and `package.json` repository/bugs/homepage fields now point at `apYdr6uxv/payday-2-ultimate-trainer-6`; the update checker queries the fork's tags, so no update notification appears until a tag newer than `6.16.11` exists there
- **Fork boundary marked in this changelog** — ⚠️ FORK NOTICE inside the `6.3.4` entry: entries above it are this fork's work, entries below are inherited unchanged from upstream

### Fixed

- **In-game launch no longer hardcodes the bundled Node.js runtime** — `runServer`/`runTest` fall back to the system `node` on PATH when `.node-runtime\current\node.exe` is absent (new `UT:getNodeCommand()`, matching the launcher's existing fallback), so a user-installed Node.js works without manual runtime placement
- **`/.node-runtime/` added to `.gitignore`** — a manually placed runtime is no longer picked up as untracked files

## [6.16.11] - 2026-12-28

### Changed

- Continued hardening automatic police-surrender completion while preserving its hands-up, hands-back, and tied-hostage progression
  - Prevents repeat surrender objectives for NPCs already in an intimidated/hostage state
  - Excludes special, boss, escort, scripted, converted, and documented unsafe targets from the forced-surrender path
  - Adds targeted completion diagnostics pending final in-game validation
- Contained mission-actor failures during the final forced-tie step
  - A failed internal intimidation advance now logs the unit identity and live state, then stops only that unit's completion queue instead of crashing the heist
- Excluded Locke from *Beneath the Mountain* (`old_hoxton_mission`) from automatic subdue and kill-on-sight handling
- Added stage-zero and result diagnostics for automatic civilian ties, including the reason when a tie cannot be applied
- Prevented forced police ties from being cancelled and restarted when the target is outside a player's view
- Added focused civilian alarm-action diagnostics for scripted button, lever, and call actions that bypass normal AI alert paths
- Subdue on Alert now interrupts BPH's scripted `cmf_so_press_alarm_wall` civilian action before the wall alarm can be pressed
- Fixed a stale civilian idle-detection task that could crash after automatic subdue switched the civilian into surrender logic
- Extended direct-sight subdue coverage to `CopLogicSniper`
  - Ordinary enemies using sniper logic can now be subdued by the detection and aggressive-sight toggles
  - Actual sniper specials remain available to the separate kill-unsubduable fallback

## [6.16.10] - 2026-07-18

### Added

- Added a host-only **Disable police truck turrets** Mission toggle and keybind
  - Disables only newly activated SWAT-van turret modules; it is independent of **Disable AI**

## [6.16.9] - 2026-07-18

### Fixed

- Prevented the mission-end crash caused by an intimidated hostage retaining a rescuer whose objective has already been cleared

## [6.16.8] - 2026-07-18

### Fixed

- Applied **Kill Unsubduable Aggressive Enemies on Sight** inside `CopLogicSniper`, so ordinary snipers use the same verified-sight check as other enemy detection states

## [6.16.7] - 2026-07-18

### Changed

- **Kill Unsubduable Aggressive Enemies on Sight** now targets verified, already-hostile standard specials, including shields
  - Boss-specials, Phalanx units, escorts, scripted exclusions, civilians, converted enemies, and surrender-stage units remain protected

## [6.16.6] - 2026-07-18

### Fixed

- Excluded escort NPCs from Subdue on Detection so their direct sighting response keeps its normal mission behaviour

## [6.16.5] - 2026-07-18

### Added

- Added a persisted **Favourite mission toggles** preset
  - Save the current Mission toggle selection, then reapply it in any hosted heist
  - Saves and applies only toggles that are on, leaving all other Mission toggles unchanged
  - Shows the toggles saved in the preset
  - Lets you remove individual saved-on toggles directly from the preset

## [6.16.4] - 2026-07-18

### Fixed

- Reset all Subdue-related Mission toggles when restarting a heist

## [6.16.3] - 2026-07-18

### Fixed

- Reconnect an already-open trainer tab after a PAYDAY restart by loading the current launch's frontend and control token before connecting

## [6.16.2] - 2026-07-18

### Added

- Added a host-only **Disable cameras** Mission toggle and keybind
  - Disables camera detection independently of **Disable AI**
  - Restores each camera's prior detection interval when disabled

## [6.16.1] - 2026-07-18

### Added

- Added a host-only **Auto-answer pagers** toggle and keybind
  - Completes each pager through the normal host-authoritative pager flow
  - Retains the normal pager-answer limit and failure chance; combine it with **Unlimited pagers** to answer every pager successfully

## [6.16.0] - 2026-07-18

### Added

- Added a host-only **Subdue on Suspicion** toggle and keybind
  - Subdues character observers that reach confirmed suspicion or begin calling the police because of an environmental change
  - Ignores fractional suspicion updates and non-character observers such as cameras

## [6.15.8] - 2026-07-18

### Added

- Added a configurable replacement for the local suspicion meter's fully-detected stinger, using the configured subdue sound while preserving the meter's visuals and other audio

## [6.15.7] - 2026-07-18

### Added

- Added the host-only **Kill Unsubduable Aggressive Enemies on Sight** toggle and keybind
  - Kills only verified, already-hostile ordinary enemy types whose character tweak explicitly lacks a vanilla surrender preset
  - Uses the synchronized vanilla simple-damage death path, retaining ordinary bodies and drops while not awarding a player kill statistic
  - Excludes civilians, specials, bosses, escorts, converted enemies, all surrender stages, and non-whitelisted scripted character types

## [6.15.6] - 2026-07-18

### Fixed

- Started SuperBLT XAudio during trainer initialization, before an NPC can trigger the configured subdue sound

## [6.15.5] - 2026-07-18

### Fixed

- Initialized SuperBLT XAudio before loading the configured subdue sound, preventing its native OpenAL buffer crash

## [6.15.4] - 2026-07-18

### Fixed

- Deferred loading the subdue sound until SuperBLT's XAudio context is ready, preventing an early-heist XAudio crash

## [6.15.3] - 2026-07-18

### Fixed

- Hardened deferred Travel police surrender against AI logic handoffs
  - Subdue on Detection and Subdue Aggressive Enemies on Sight now retry only a transient logic transition, then safely abandon unsupported or unstable units instead of forcing an invalid objective transition
  - Deferred callback state is cleared on completion, skip, feature disable, unit loss, and heist exit

## [6.15.2] - 2026-07-18

### Added

- Successful subdue effects now play a configurable bundled sound effect, with a brief cooldown to avoid stacking during large spawn waves

## [6.15.1] - 2026-07-18

### Fixed

- Subdue options now complete the vanilla loud police-surrender sequence, advancing eligible enemies from hands up through hands behind their back to the fully tied hostage state

## [6.15.0] - 2026-07-18

### Added

- Added a host-only Subdue Aggressive Enemies on Sight toggle and keybind
  - Already-hostile ordinary enemies surrender when they directly verify a player, before continuing their detection response
  - Quiet enemies, specials, escorts, bosses, converted enemies, and documented exclusions remain untouched

## [6.14.1] - 2026-07-18

### Fixed

- Deferred Subdue on Detection police surrender from `CopLogicTravel` until its queued detection update finishes, preventing an invalid re-entrant AI logic transition

## [6.14.0] - 2026-07-18

### Added

- Added a host-only Subdue on Detection toggle and keybind
  - Directly spotted police surrender and directly spotted civilians are automatically tied before their detection response can attack, flee, or call the police
  - It is independent from Subdue on Alert and Prevent Alarm Triggering
  - Logs toggle changes and each unit successfully subdued through direct detection

## [6.13.0] - 2026-07-18

### Added

- Added a host-only Subdue on Alert toggle and keybind
  - Alerted police surrender and alerted civilians are automatically tied without the normal police-hostage limit
  - It is independent from Prevent Alarm Triggering; alerts continue to propagate to other listeners

## [6.12.0] - 2026-07-18

### Added

- Added a host-only toggle and adjustable 1×–4× multiplier for mission escort NPCs, including Heat Street and Undercover
  - It accelerates walking while preserving scripted waiting and fear behaviour

## [6.11.1] - 2026-07-17

### Fixed

- Counterfeit mission: Unable to take the money printer plates out of the machine, if Unlimited Equipment is enabled
- Brooklyn Bank mission: Unable to pick saw after cutting, if Unlimited Equipment is enabled

## [6.11.0] - 2026-07-13

### Added

- Added a Place Saw Device button beside Place Drills in the Web UI interaction controls
- Exposed the Lua saw-device denylist state to the Web UI, which disables the button and displays a mission-safety warning on blocked levels such as `jolly`

## [6.10.0] - 2026-07-13

### Added

- Added an in-game warning after level `jolly` loads explaining that automated saw-device placement is disabled to protect mission progression
- The warning appears once per heist load, after the player becomes active

## [6.9.1] - 2026-07-13

### Fixed

- Blocked the separate saw-device placement helper on level `jolly`
- Added an extensible level-ID denylist for mission-specific saw safety guards

## [6.9.0] - 2026-07-13

### Added

- Exposed the current internal PAYDAY level ID through the Lua game context, Node state, and Web UI navbar
- The displayed level ID can be used to configure mission-specific interaction guards

## [6.8.9] - 2026-07-13

### Fixed

- Split bulk drill placement from saw mission devices so saws are handled by their own helper instead of being treated like ordinary drill targets
- Exposed the saw-device helper in the application keybind list with English fallback localization
- Limited the saw helper to one target per invocation to prevent the same bulk-placement failure through the separate action
- Synchronized root, mod, server, application, lockfile, and update-checker version metadata

## [6.8.8] - 2026-07-13

### Fixed

- Prevented the bulk drill placement helper from targeting saw mission devices, which could place the same saw on multiple cars and break the normal finish interaction flow

## [6.8.7] - 2026-07-13

### Security

- Removed the `cmd.exe /c start /MIN ... node.exe` shutdown pattern that triggered Microsoft Defender behavior monitoring

### Changed

- Normal Lua shutdown now sends an authenticated localhost HTTP request directly, without spawning a shell or Node helper
- The launcher checks for PAYDAY process exit every 10 seconds to cover loading-screen exits, crashes, and forced termination without game-tick hooks

## [6.8.6] - 2026-07-13

### Fixed

- Detached the normal main-menu stop helper from PAYDAY's Lua main thread to avoid a visible game freeze during Exit/Alt+F4
- The stop helper now runs in an independent minimized process that survives the game closing

## [6.8.5] - 2026-07-13

### Fixed

- Made normal main-menu shutdown synchronous so Alt+F4 cannot terminate the stop helper before it contacts the launcher
- Detached the longer loading-screen exit watcher so its guarded checks do not block PAYDAY shutdown
- Fixed a control-connection deadlock that could leave the synchronous stop helper and launcher processes waiting after all ports had closed

## [6.8.2] - 2026-07-13

### Fixed

- Added guarded `GameSetup:quit` handling for Alt+F4 during loading/game setup
- Shutdown waits until the PAYDAY process actually exits, preventing ordinary level/menu transitions from stopping the trainer server

## [6.8.1] - 2026-07-13

### Changed

- The server console now explains that it closes automatically with PAYDAY and can still be closed manually

### Fixed

- Added console-close/process-exit cleanup and child watchdogs so manually closing the launcher continues to stop its child servers
- Normal authenticated shutdown removes ephemeral credentials; credentials left by an abrupt Windows termination are unusable and overwritten on the next launch

## [6.8.0] - 2026-07-13

### Added

- Added a SuperBLT `SetupOnQuit` hook that requests authenticated trainer shutdown when PAYDAY exits normally
- Added a launcher-owned localhost control endpoint on port 1141

### Changed

- The launcher now tracks the WebSocket/API and static-server child processes and shuts both down together
- Ephemeral `.app-url` and `.auth-token` files are removed during graceful shutdown

## [6.7.5] - 2026-07-13

### Fixed

- Disabled browser caching for the locally served frontend so Steam Overlay does not keep running stale version/update-check code after an upgrade

## [6.7.4] - 2026-07-13

### Fixed

- Made WebSocket authentication survive Steam overlay caching, reloads, and plain application URLs
- The local application can now recover its per-launch token from a same-origin, non-cached runtime file

## [6.7.3] - 2026-07-13

### Fixed

- Changed the update checker from string inequality to semantic-version ordering
- Older upstream 6.x tags can no longer be incorrectly presented as updates to Product 7

## [6.7.1] - 2026-07-13

### Fixed

- Updated the PAYDAY mod's Lua run/test launch paths from the removed Node.js 18 runtime to bundled Node.js 24.18.0
- Passed the per-launch authenticated application URL from the Node launcher to the Steam overlay
- Updated the installer shortcut and documentation to use the bundled Node.js 24 runtime

## [6.7.0] - 2026-07-13

### Changed

- Upgraded every remaining direct Node dependency to its current release
- Upgraded Font Awesome from 6.4.0 to 7.3.0
- Upgraded Bootstrap and Bootswatch from 5.3.0 to 5.3.8
- Upgraded Vue Font Awesome, Simple Code Editor, and Vue GitHub Button to their current releases
- Verified the dependency tree, frontend lint/build, WebSocket security tests, and all npm audits

## [6.6.0] - 2026-07-13

### Changed

- Replaced all installer `npm install` operations with deterministic `npm ci` installs
- Verified clean lockfile-only installation for all three npm projects

## [6.5.0] - 2026-07-13

### Security

- Hardened the localhost WebSocket interface with a random per-launch token, strict application-origin validation, a 64 KiB payload limit, message-schema checks, and safe malformed-input handling
- Added WebSocket security regression tests

## [6.4.2] - 2026-07-13

### Fixed

- Reapply saved cheat settings after respawning, restarting, or entering another heist

## [6.4.1] - 2026-07-13

### Fixed

- Reapply the "Can run with any bag" setting after a level loads
  - Checked the remaining level-load setting-to-setter mappings for similar copy/paste errors; no others were found

## [6.4.0] - 2026-07-13

### Changed

- Upgraded the bundled runtime from Node.js 18.17.0 to checksum-verified Node.js 24.18.0 LTS
- Upgraded security-relevant Node dependencies and regenerated their lockfiles
- Migrated the frontend build and lint tooling to current major releases

## [6.3.5] - 2026-07-13

### Changed

- set blt_version.

## [6.3.4] - 2026-07-13

---

> ⚠️ **FORK NOTICE:**  
> ⬆️ Fork's releases from this point.

---

### Changed

- more elegant way to remove trailing slash.


## [6.3.3] - 2023-09-28

### Added

- Discord button

## [6.3.2] - 2023-09-18

### Added

- Turkish locale

## [6.3.1] - 2023-09-17

### Fixed

- Potential bug due to the code editor

## [6.3.0] - 2023-09-13

### Added

- Addons
- Mouse buttons support (keybinds)
- Custom keys support (keybinds)
- Polish locale

### Fixed

- Issues with http-server
- Bug with spawn tab after heist restart or leave
- Crash when spawning a unit after the original has disappeared (build)

## [6.2.0] - 2023-08-12

### Added

- Custom keybinds
- Sync between app instances
- Japanese locale
- Test script

## [6.1.0] - 2023-07-29

### Added

- Hide mod list
- Hide Ultimate Trainer from menu
- Carry multiple bags
- Suspend point of no return timer
- No civilian kill penalty
- Remove team AI
- Spawn explosions
- Teleport to players
- Korean locale
- Portuguese (Brasil) locale

### Fixed

- Search fields don't work/crash the app
- Vapor theme background bugged

## [6.0.0-beta] - 2023-07-23

Initial release
