# Drain the Toilet

An original Roblox game. The game's scripts live in this repository as normal
files, and [Rojo](https://rojo.space) syncs them into Roblox Studio while you work.

## How the folders map into Roblox

| Folder in this repo | Where it shows up in Studio | What goes there |
| --- | --- | --- |
| `src/server` | ServerScriptService > Server | Code that runs on the server |
| `src/client` | StarterPlayer > StarterPlayerScripts > Client | Code that runs on each player's computer |
| `src/shared` | ReplicatedStorage > Shared | ModuleScripts both sides can `require` |

File names decide the script type:

- `Something.server.luau` becomes a **Script** (server)
- `Something.client.luau` becomes a **LocalScript** (client)
- `Something.luau` becomes a **ModuleScript**

The mapping itself is in `default.project.json`. Only the folders listed there
are synced. Things you build by hand in Studio (parts, maps, UI) stay in your
place file, which is saved in Studio as usual and not kept in this repo.

## One-time setup on your computer

You need to do this once per computer.

1. **Install Git.** Download it from <https://git-scm.com/downloads> and keep
   the default options. (GitHub Desktop also works if you prefer buttons.)
2. **Install Rokit**, the tool that installs Rojo for you.
   - **Windows:** open PowerShell and run
     ```powershell
     Invoke-RestMethod https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.ps1 | Invoke-Expression
     ```
   - **macOS or Linux:** open Terminal and run
     ```bash
     curl -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh | bash
     ```
   Close and reopen your terminal afterwards so it finds the new command.
3. **Download this repo** (this is called "cloning"). In your terminal, go to
   the folder where you keep projects and run
   ```bash
   git clone https://github.com/bulcsuilles-sys/drain-the-toilet.git
   cd drain-the-toilet
   ```
4. **Install Rojo** at the exact version this project uses (listed in `rokit.toml`):
   ```bash
   rokit install
   ```
   If it asks whether to trust `rojo-rbx/rojo`, answer yes.
5. **Install the Rojo plugin in Studio.** In Roblox Studio, open the Creator
   Store (Toolbox > Plugins), search for **Rojo**, and install the one made by
   Rojo / `rojo-rbx`. Or run `rojo plugin install` in the terminal, which
   installs the plugin that matches your Rojo version.
6. *(Optional)* **Install VS Code** from <https://code.visualstudio.com>. When you
   open this folder, it will suggest the Luau and Rojo extensions. Say yes.

## Every time you work on the game

1. Open a terminal in the `drain-the-toilet` folder and get the latest changes:
   ```bash
   git pull
   ```
2. Start Rojo and leave this terminal open:
   ```bash
   rojo serve
   ```
3. In Roblox Studio, open your place, open the **Rojo** panel (Plugins tab)
   and click **Connect**.
4. Press **Play**. The Output window should show
   `[Drain the Toilet] Server started. Toilet built, plunging is live!`

The toilet, bathroom, water and UI are all built by code when the game
starts, so in Edit mode your place looks empty. Press Play to see them.

While Rojo is connected, saving a file in `src/` updates Studio right away.
Edit scripts in the files, not in Studio, because Rojo overwrites synced
scripts with the file contents.

## What's in the game so far (Phase 1)

- One giant toilet in a giant bathroom, with warm sunny lighting.
- Every player gets a plunger. Jump off the seat into the water and click
  (or tap) to plunge. Hold the button to keep plunging.
- The whole server shares one water level. It drops as everyone plunges and
  the water swirls faster with each plunge. A rubber duck rides the current.
- Every 10% a clog chunk breaks loose: banner, rumble, big swirl, bonus coins.
- Coins and plunge counts show on the left and in the player list.

## Phase 2: under the toilet

- The water drains through **3 stages**, one after another: **The Bowl**,
  the **Pipe Junction** and **The Sewer**. The bar at the top shows the
  current stage.
- When a stage is drained, the grate at its bottom bursts open and the water
  rushes down. Jump down the hole after it. Everything is one connected
  place, with no teleports.
- **Pipe Junction:** a round tiled chamber with candy-coloured pipes, a
  catwalk with a ladder, a valve wheel and a waterfall pipe.
- **The Sewer:** a long brick tunnel with walkways, ladders, lamps, and a
  sealed vault door to the deeper sewers (a later phase).
- **7 lost treasures** show up as the water drops. 2 of them are hidden.
  Touch one to keep it (+coins). The count is on the left.
- When the last stage is drained, everything floods again after 45 seconds
  and everyone is flushed back up to the seat. (In Phase 3 progress is saved
  instead.)

### Testing shortcuts (Studio only)

- **Jump to any stage:** while playing, select `ReplicatedStorage > LobbyState`
  and add a **string** attribute `DevJump` with the value `stage,progress`,
  for example `2,0.5` (halfway through the Pipe Junction). `1,1` clears
  stage 1 at once, with the grate burst and everything.
- **Plunge faster:** set `StudioPowerMultiplier` in `Config.luau` to `10`.

### Where to change things

| I want to change... | Edit this file |
| --- | --- |
| Sizes, speeds, rewards, sounds | `src/shared/Config.luau` |
| Colours and fonts | `src/shared/Style.luau` |
| Lighting, sky, haze, bloom | `src/server/World/LightingSetup.luau` |
| The toilet's shape | `src/server/World/ToiletBuilder.luau` |
| The bathroom around it | `src/server/World/BathroomBuilder.luau` |
| Stages, their water levels, treasures | `src/shared/Config.luau` (`Config.Stages`, `Config.Treasures`) |
| The pipes, Junction and Sewer | `src/server/World/UndergroundBuilder.luau` |
| What the treasures look like | `src/server/World/TreasureBuilder.luau` |
| Water, swirl, sewer flow and the duck | `src/client/Controllers/WaterController.luau` |
| Plunging feel and animation | `src/client/Controllers/PlungerController.luau` |
| Splashes, sounds, coin pop-ups | `src/client/Controllers/EffectsController.luau` |
| The on-screen UI | `src/client/UI/HUD.luau` |

## How changes get in

Every change arrives as a pull request (PR) on GitHub. You read it, and when
you're happy, click **Merge**. Then run `git pull` on your computer and Rojo
pushes the new code into Studio.

If you edit files yourself and want to save them to GitHub:

```bash
git add .
git commit -m "Describe what you changed"
git push
```

## Troubleshooting

- **`rojo` or `rokit` is "not recognized" / "command not found":** close and
  reopen the terminal. If it still fails, run the Rokit install step again.
- **The Rojo plugin says the version doesn't match:** run `rojo plugin install`
  and restart Studio.
- **Connect does nothing:** make sure `rojo serve` is still running in your
  terminal and shows `localhost:34872`.
