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

## Phase 1: the giant toilet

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
- When the last stage is drained, it stays drained (see "The Bottom" below).

## Stages 4-6: the deep levels

- **Underground Caverns:** a huge cave with crystals, glowing mushrooms,
  glow-worms and a waterfall that hides a secret grotto.
- **Deep Drainage:** a giant industrial chamber with a catwalk, crossing
  pipes and steam vents that launch you into the air. One pipe is a secret.
- **The Bottom:** an ancient marble hall. The **Great Clog** shrinks as you
  drain it; when the toilet is fully drained the **Throne Vault** opens and
  the first player to touch the **Royal Plunger** on the throne keeps it.
- 15 lost treasures in total, some hidden.

## Lobbies (Phase 3)

- Every player has **their own toilet** on a private server, for 1-4
  players, with its own saved progress (stage, water, round).
- Public servers are a short stop: after a few seconds you're sent to your
  own toilet, or to a friend's if you came from their invite or followed
  them.
- The **LOBBY** menu shows who's here and how much they've drained, has an
  **Invite friends** button, **Join** buttons for friends who are playing,
  and lets the owner send someone home.
- Your coins, plungers, upgrades and purchases follow you to every lobby.
- In Studio there are no teleports: you play a solo lobby.

## Upgrades, quests and rewards (Phase 4)

- **UPGRADES** menu: 6 plungers to buy with coins (plus 2 special ones you
  earn), 5 upgrades (Power, Speed, Coins, Luck, Bag) and 5 pieces of gear.
- **Finds:** plunging sometimes dredges up junk and treasures (15 kinds,
  5 rarities). They go in your bag; sell them at a **Scrap Bin** (one in
  every area, press E).
- **QUESTS** menu: 3 quests at a time, a 7-day daily reward streak,
  20 achievements, and titles you can show over your head.
- Deeper stages pay more coins, and draining the toilet again (a new round)
  pays 25% more each time.
- How it adds up to 7-10 hours solo: [docs/pacing.md](docs/pacing.md).

## Robux shop (Phase 5)

- **SHOP** menu with 7 tabs: Featured, Passes, Boosts, Coins, Plungers (skins),
  Cosmetics and Lobby. Everything is listed in `src/shared/Shop.luau`.
- Bottom right: **Dive** (jump straight to the water), **Auto Plunge**,
  **Super Plunge** and **Emergency Drain**, with boost timers above.
- VIPs get a lounge on top of the tank (gold pad on the seat).
- Purchases are only granted by Roblox's receipt (`ShopService.luau`), each
  receipt once, and saved straight away.

### Putting the shop on sale

Until you do this, items show their price but buying says "Coming soon".
In Studio every item can be bought for free so you can test it.

1. Publish the game, then open it on the
   [Creator Dashboard](https://create.roblox.com/dashboard/creations).
2. **Monetization > Passes:** create one pass per `Kind = "Pass"` item in
   `Shop.luau` (VIP, 2x Power, ...). **Monetization > Developer Products:**
   create one product for every other item.
3. Paste each one's ID into its `Id = 0` in `Shop.luau`, commit and publish.
4. For lobby music, paste audio IDs into `Shop.Music`.

### Before publishing (one-time settings)

- **Game Settings > Security:** turn on *Enable Studio Access to API
  Services* so saving works while testing in Studio.
- **Game Settings > Places > Max Players: 4.**
- **Workspace > FallenPartsDestroyHeight: -1500** (already saved in the
  place; the Output warns if it changes back).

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
| Menus (shop, upgrades, quests, lobby) | `src/client/UI/Menus.luau` |
| Upgrades, gear, finds, quests, achievements, daily rewards | `src/shared/Economy.luau` |
| Robux items, prices, IDs, skins | `src/shared/Shop.luau` |
| Plungers and stage lengths | `src/shared/Config.luau` (`Config.Plungers`, `Config.Stages`) |
| The deep levels (4-6) | `src/server/World/DeepBuilder.luau` |
| Scrap Bins and the VIP lounge | `src/server/World/ExtrasBuilder.luau` |

## Game feel, shop and art pass (the "100x cooler" update)

Built with the LihFolk vault's guidance ("Game Feel and Juice", "Pricing and
Store Design", "Robux Price Points and Offer Design", "Comfort Toggles",
"MaterialService and Custom Materials").

- **Combo meter:** keep plunging and a combo counter appears under the drain
  bar. It heats up from white to gold to pink, the plunge sound climbs in
  pitch, and 10 / 25 / 50 / 100 / 200 hits get a cheer.
- **Every plunge pops:** a white ring bursts where you click, and the coins
  you earn fly from the splash into your coin counter (merged so holding the
  button never spams). The counter counts up with commas.
- **Big moments build up:** before a drain bursts, the screen edges close in
  and the rumble grows, then it lets go with a flash and confetti. Treasures,
  the full drain and claiming the Throne get flashes and confetti too.
- **Bouncy menus:** every button grows a little when you hover, squashes when
  pressed and springs back. Windows pop open.
- **Comfort settings:** the gear button above the menu buttons turns screen
  shake, flashes and reduced motion on or off. Saved with your profile.
  Flashes are never more than 3 a second.
- **Shop:**
  - A new **Featured** tab opens first: a big VIP banner, the Starter Pack,
    the best-value coin pack and a boost, plus the fair-play promise.
  - **Starter Pack** (49 Robux, once per player): coins, 15 min of 2x Coins,
    a Super Plunge and the Sparkle Trail. After you clear a stage it may pop
    up once (at most once per server, 3 times ever, 20 hours apart, always
    with "Maybe later"). A red "!" on the SHOP button while it's waiting.
  - A 4th coin pack, **Huge Coin Vault** (999 Robux). "+X% BONUS" and
    "BEST VALUE" labels are worked out from the real prices, and the server
    warns in the Output if a bigger pack is ever worse value.
  - Items not on sale yet say **COMING SOON** in the live game (in Studio
    they're still free to test).
- **Level art from the asset pack:** the Caverns' rock is carved slate and
  its ruins mossy cobblestone, Deep Drainage's catwalks are riveted iron
  plates, and The Bottom is dressed sandstone with hammered gold. The
  textures were uploaded to Roblox as private images; their ids are in
  `Style.PackVariants` (`src/shared/Style.luau`). The texture files
  themselves are not in this repo (the pack's licence doesn't allow sharing
  them). Each part's colour tints its texture, so the levels keep their
  colours. To turn one off, delete its line in `Style.AreaVariants`.

Before putting the Starter Pack and Huge Coin Vault on sale, create them as
**Developer Products** (StarterPack: 49, CoinsHuge: 999) and paste their ids
into `Shop.luau`, like the other items.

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
