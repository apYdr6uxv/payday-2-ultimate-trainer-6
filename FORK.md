![AI VIBE CODED tag](vibe-coded-tag.png)
# 🚨🤖 VIBE CODED 🤖🚨

# PAYDAY 2 - Ultimate Trainer 6 Fork 2026-07

> ### ⚠️ Legacy PAYDAY 2 only!
> This trainer works only on the legacy 32-bit branch, with [SuperBLT Legacy Branch (32-bit PAYDAY 2)](https://superblt.znix.xyz/#legacy-branch-32-bit-payday-2).  
>
> To get the legacy game: in Steam, right-click PAYDAY 2 → Properties → Game version & betas → `legacy`.  
> ⚠️ This will replace and redownload the entire game (80+ GB)!

Upstream: `<= 6.3.3` · Fork: `>= 6.3.4` — [CHANGELOG.md](CHANGELOG.md)

## What this fork adds

**Cheats & toggles**
1. **Subdue suite:** make cops and civilians surrender automatically — on alert, on detection, on suspicion, on sight
2. **Kill on sight:** drop verified hostile enemies that can't be subdued
3. **Cameras / truck turrets:** disable independently of Disable AI
4. **Pagers:** answer automatically through the normal flow; combine with Unlimited pagers to never fail
5. **Escort speed:** accelerate escort NPCs 1–4× (Heat Street, Undercover, and other escort heists)
6. **Favourite toggles:** save the Mission toggle selection and reapply it in any heist

**Mission fixes**
1. **Saw guards:** block automated saw placement on mission-critical levels (e.g. `jolly`) so it can't break the finish, with an in-game warning
2. **Unlimited Equipment:** fix Counterfeit printer plates and Brooklyn Bank saw pickup

**Under the hood**
1. **Localhost server:** harden with a per-launch token, origin checks, payload limits, and security tests
   1. No longer able to open the app from a phone or another device on the network — this computer only
2. **Shutdown:** exit cleanly without shell-spawned helpers (avoids Microsoft Defender alerts); auto-stop when the game exits
3. **Web UI:** show the level ID in the navbar and auto-reconnect after a game restart
4. **Install:** run deterministic `npm ci` with updated dependencies

## Installation and usage

1. **Install SuperBLT Legacy Branch (32-bit PAYDAY 2)**
   1. Skip this step if SuperBLT is already installed
   2. Install [Microsoft Visual C++ 2017 Redistributable (x86)](https://aka.ms/vs/15/release/VC_redist.x86.exe)
   3. Download [SuperBLT Legacy Branch (32-bit PAYDAY 2)](https://superblt.znix.xyz/#legacy-branch-32-bit-payday-2)
   4. Extract `WSOCK32.dll` from the archive into your game folder
      1. Usually `C:\Program Files (x86)\Steam\steamapps\common\PAYDAY 2`
   5. Start the game and press *Yes* when prompted to download the basemod
2. **Download this fork**
   1. Remove any previous version of Ultimate Trainer from your `mods` folder
   2. Download the [latest fork ZIP](https://github.com/apYdr6uxv/payday-2-ultimate-trainer-6/archive/refs/heads/main.zip)
   3. Extract the ZIP so its folder sits directly inside your game's `mods` folder
      1. Usually `C:\Program Files (x86)\Steam\steamapps\common\PAYDAY 2\mods`
   4. The extracted folder must directly contain files like `README.md` and `LICENSE`
      1. Not nested inside another folder
3. **Install Node.js 24 LTS**
   1. **Option 1: Local (recommended):** no global Node.js needed
      1. Open a terminal from inside the mod folder (e.g. `mods\payday-2-ultimate-trainer-6-main`)
         1. Shift+right-click inside the folder and choose *Open in Terminal* (Windows 11) or *Open command window here* (Windows 10)
         2. Ensure it is `cmd`, not PowerShell — if PowerShell opened, type `cmd` and press Enter to switch
      2. Run:

         (*ℹ️ `curl` and `tar` ship with Windows 10/11*)

         ```bat
         curl -L -o node.zip https://nodejs.org/dist/v24.18.0/node-v24.18.0-win-x64.zip
         tar -xf node.zip
         mkdir .node-runtime\current
         xcopy /E /I node-v24.18.0-win-x64 .node-runtime\current
         rmdir /S /Q node-v24.18.0-win-x64
         del node.zip
         ```
      3. `node.exe` ends up at `.node-runtime\current\node.exe` — the launcher prefers this local runtime over any global Node.js
   2. **Option 2: Global:**
      1. Download it from [nodejs.org](https://nodejs.org/en/download), or run:
         ```bat
         winget install OpenJS.NodeJS.LTS
         ```
      2. Install leaving all default options
      3. **Restart your computer** so `node` is on your PATH — the launcher then uses this `node`
4. **Set up the trainer**
   1. *ℹ️ This creates your config files (`.env` and `config.lua`), installs dependencies, builds the web app, and marks the mod as installed*
      1. When updating, your existing `.env` and `config.lua` are kept untouched
   2. Open a terminal from inside the mod folder
      1. Reuse the window from step 3 if it is still open
      2. Otherwise, Shift+right-click inside the folder and choose *Open in Terminal* (Windows 11) or *Open command window here* (Windows 10)
   3. Run:
      1. If installed locally:
         ```bat
         .\.node-runtime\current\node.exe index.js install
         ```
      2. If installed globally:
         ```bat
         node index.js install
         ```
5. **Play**
   1. Start the game — a console window opens by itself; that is the trainer server
   2. Open the app, either option:
      1. **Option 1 (in-game):** click *Ultimate Trainer* in the game menu (also in the pause menu) — it opens in the Steam overlay
      2. **Option 2 (browser):** copy the "Application URL" printed in the console and paste it into your browser
         1. *ℹ️ The URL contains a per-launch token — copy it in full; typing the address by hand will not connect*
         2. *ℹ️ The server listens on this computer only (127.0.0.1) — opening the app from a phone or another device on the network does not work, unlike the original README*
   3. See the [original README](README-original.md) for usage details and troubleshooting

## Support

Bug reports and feature requests for this fork go to **this fork's issue tracker only**:

1. [github.com/apYdr6uxv/payday-2-ultimate-trainer-6/issues](https://github.com/apYdr6uxv/payday-2-ultimate-trainer-6/issues)

Please do not report fork bugs on the upstream tracker.

## License

Distributed under the GNU General Public License v3.0, the same license as upstream — see [LICENSE](LICENSE). This fork remains under the same license with source disclosure.

One bundled asset is not covered by this license: `payday-2-ultimate-trainer-6-mod/assets/sounds/rizz.ogg` (the default subdue sound) — origin unknown, all rights remain with the original owner; removed on request.
