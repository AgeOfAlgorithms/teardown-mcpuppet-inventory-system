# Making items for the McPuppet Inventory System

This guide is for modders who want their own mod's things to show up in the inventory: weapons and tools,
consumables, loot, clothing and armour. You do not edit the Inventory mod. Your mod stays its own mod and tells the
inventory about its items.

**Join the [Discord server](https://discord.gg/gNpRewdkxf)** if you make a mod for the inventory: it is in alpha, the API may still change, and API changes are announced there first.

**The fastest start:** copy the folder `example pack` (next to this file) into `Documents/Teardown/mods`, enable it
together with the Inventory mod, and look at what it does. It adds a bandage, a gold bar, a crowbar, a T-shirt, a
cap and a frying pan, one short file per kind of thing. Then keep the files you need, rename things and replace
its models and pictures with yours.

## Which section do I need?

| I want to add... | Read | You also need |
|---|---|---|
| a weapon or tool (a gun, a gadget, anything held in the hands) | [A tool](#a-tool-or-weapon) | nothing else |
| something you carry and use up (food, a medkit) | [A consumable](#a-consumable) | nothing else |
| loot, keys, quest items, money bags | [A plain item](#a-plain-item) | nothing else |
| clothing or armour you can SEE on the character | [Clothing](#clothing-and-armour) | one file to copy |
| a melee weapon with a swing (sword, axe) | [Melee weapons](#melee-weapons) | one file to copy |
| a game mode where some players have no inventory, or tools of its own | [Game modes](#game-modes-players-without-an-inventory-and-tools-of-your-own) | nothing else |
| NPCs of your own (spawned game characters) that wear clothing items | [Dressing your own NPCs](#dressing-your-own-npcs) | nothing else |
| what any item is made of (crafting, metal detectors, weight) | [What items are made of](#what-items-are-made-of) | nothing else |
| boxes, furniture or anything else that holds items | [Containers](#containers-boxes-and-furniture-that-hold-items) | nothing else (map makers: the Storage mod's tags are simpler) |
| fingerprints: a kit that shows who touched an item, bleach, gloves | [Fingerprints](#fingerprints-who-touched-an-item) | nothing else |

Everything here needs only the Inventory mod. No other mod has to be installed.

## How it works (two rules)

1. **You talk to the inventory through the registry.** Teardown mods cannot call each other's functions, so
   everything is a line like `SetString("inventory.items.myitem.name", "My Item")`. Nothing to include, nothing to
   copy.
2. **Say it on every machine.** In multiplayer the host and every player keep their own registry. Put your lines in
   one function and call it from both `server.init()` and `client.init()`:

```lua
#version 2

function MyItems()
    SetString("inventory.items.mymod_apple.name", "Apple")
    -- ... more lines
end

function server.init() MyItems() end
function client.init() MyItems() end
```

Your mod needs `version = 2` in its `info.txt` and `#version 2` as the first line of every script, or the game
switches it off in multiplayer. The order in which mods load does not matter: the inventory looks for new items
every two seconds.

**Choosing ids.** An id is a short name without spaces or dots. Start it with your mod's name
(`mymod_apple`, not `apple`) so that two mods never use the same one.

## A tool or weapon

The Inventory is empty by itself: a tool is an inventory item only when a mod **declares** it, and every tool that
is not declared is taken from the players (also the game's own: the McPuppet Basic Tools and Guns Packs declare
those). Declare yours on every machine with `inventory.tools.<your tool id>` (or any key under it); then it can be
picked up, dropped, put on a hotkey and sold in the store.

```lua
function server.init()
    RegisterTool("mymod_crowbar", "Crowbar", "MOD/vox/crowbar.vox", 1)
    SetBool("inventory.tools.mymod_crowbar", true)      -- an inventory item
end
function client.init()
    SetBool("inventory.tools.mymod_crowbar", true)      -- (every machine: names and icons)
end
```

What the tool does when the player uses it is your own script, as for any Teardown tool.

Optional extras, set on every machine (`inventory.tools.<your tool id>.<key>`):

| Key | Type | Meaning |
|---|---|---|
| `.icon` | string | Picture in the inventory: a PNG in your mod's folder, e.g. `"icons/crowbar.png"`. Without it the item shows its name as text. |
| `.price` | int | What the store asks. `-1` = not sold. Without it: 1000. |
| `.ammo` | int | The tool uses ammo: one item is a pack of this many. The count is shown on the item and goes down as it is used. Without it the tool needs no ammo. |
| `.spent` | bool | `true` = the item disappears when its last one is used (a grenade). `false` = it stays, empty (a gun). |
| `.takes` | string | A gun: the ammo items it is loaded with, `"mymod_ammo_a mymod_ammo_b"` (below). |
| `.tip` | string | Extra tooltip lines, `"line one|line two"` (e.g. a magazine size). |
| `.dropscale` | float | Its size lying in the world, as a share of its size in the hands (default 1; the game's pistol 0.5, shotgun / rifle / rocket launcher 0.75, about real size). |
| `.materials` | string | What one item is made of, in grams: `"steel:820 plastic:180"`. See [What items are made of](#what-items-are-made-of). Works the same under `inventory.items`, `inventory.clothing` and `inventory.weapons`. |
| `.metal` | bool | Overrides whether it counts as metal for metal detectors. Rarely needed: by default an item is metal when its materials contain a metal. |

```lua
SetString("inventory.tools.mymod_crowbar.icon", "icons/crowbar.png")
SetInt("inventory.tools.mymod_crowbar.price", 300)
```

Ammo is counted with the game's own tool ammo (`SetToolAmmo` / `GetToolAmmo`): use one unit of it per shot in your
tool's script and the inventory follows.

## A consumable

Something that stacks and is used up. The player puts it on a hotkey (drag, or right-click) and presses that
number to use one. Keys under `inventory.items.<id>`:

```lua
SetString("inventory.items.mymod_bandage.name", "Bandage")
SetString("inventory.items.mymod_bandage.kind", "consumable")
SetInt("inventory.items.mymod_bandage.stack", 5)                      -- how many fit in one cell
SetFloat("inventory.items.mymod_bandage.heal", 0.25)                  -- health given when used (1 = full health)
SetInt("inventory.items.mymod_bandage.price", 40)                     -- leave out: not sold in the store
SetString("inventory.items.mymod_bandage.icon", "icons/bandage.png")
SetString("inventory.items.mymod_bandage.drop", "vox/bandage.vox")
```

A speed boost needs no script: `.boost` = the share added to walking speed and jump (0.15 = 15 % faster) for
`.boostTime` seconds; more of it adds time (at most 2 minutes). `.model` = a game tool whose model it lies in the world
as (e.g. `"steroid"`, the game's bottle), instead of `.drop`.

**Doing your own thing when it is used** (a speed boost, a spawn, a sound). Leave `.heal` out and watch the "used"
list on the host. Each use adds one entry and raises the counter `inventory.used.last`:

```lua
local seen = 0
function server.tick(dt)
    local last = GetInt("inventory.used.last")
    while seen < last do
        seen = seen + 1
        local k = "inventory.used." .. (seen % 16)
        if GetString(k .. ".id") == "mymod_coffee" then
            local player = GetInt(k .. ".player")
            -- your effect on that player here
        end
    end
end
```

## A plain item

Loot, keys, anything that is only carried. The same keys with `kind` = `"misc"`:

```lua
SetString("inventory.items.mymod_goldbar.name", "Gold Bar")
SetString("inventory.items.mymod_goldbar.kind", "misc")
SetInt("inventory.items.mymod_goldbar.stack", 10)
SetString("inventory.items.mymod_goldbar.icon", "icons/goldbar.png")
SetString("inventory.items.mymod_goldbar.drop", "vox/goldbar.vox")
```

To ask how many a player carries (on the host): `GetInt("inventory.count." .. player .. ".mymod_goldbar")`.

### All keys of `inventory.items.<id>`

| Key | Type | Meaning |
|---|---|---|
| `.name` | string | The name players see. |
| `.kind` | string | `"consumable"` or `"misc"`. |
| `.stack` | int | How many fit in one cell (1 if left out). |
| `.icon` | string | A PNG in your mod's folder. |
| `.drop` | string | A `.vox` in your mod's folder: the item lying in the world. Without it a small brown box. |
| `.price` | int | The store's price. Left out or `-1`: not sold. |
| `.heal` | float | Consumables: health given when used, 0 to 1. |
| `.color` | string | Optional: the item's colours, as words (`"red"`, `"red and black"`) or `"r g b"` (0 to 1, or 0 to 255). Left out, the inventory reads them off the `.drop` model. See [Item colours](#item-colours). Tools and clothing take the same key: `inventory.tools.<id>.color`, `inventory.clothing.<id>.color`. |
| `.materials` | string | What one item is made of, in grams: `"plastic:250 cloth:120"`. See [What items are made of](#what-items-are-made-of). |
| `.metal` | bool | Optional override for metal detectors (normally it follows the materials). |
| `.mod` | string | Only if two enabled mods have a file with the same path: the id of the mod that owns `.icon` and `.drop`. Normally leave it out; the file is found by itself. |

## The files

**Icon.** A PNG, 128 x 128 pixels, transparent background, the item filling most of the picture. Give the path
inside your mod's folder, without `MOD/`: `"icons/bandage.png"`.

**Drop model.** A small `.vox` (MagicaVoxel) of the item lying on the floor, one object, at the normal voxel size
(1 voxel = 10 cm). A bandage is about 3 x 3 x 2 voxels. Two things to know:

- Teardown decides what a voxel is made of by its palette index, not its colour. Paint in the plastic row (palette
  slots 153-168) for light things and the metal rows (121-152) for heavy ones. Stay away from slots 1-8: those are
  glass.
- Do not shrink the model with a scale. A scaled-down model stays frozen in the air instead of falling.

Tools need no drop model: the inventory uses the tool's own model.

## Giving items to players

On the host, add to the string `inventory.give.<player>`. Each entry is `id`, `id:count`, or for a tool with ammo
`id:1:ammo`. Entries are separated by spaces. What does not fit in the inventory lands at the player's feet. An id
the inventory doesn't know yet (your mod defines it in the same moment) is held for up to 10 seconds and given as
soon as the definition is read; after that it is dropped.

**Default items** (one of your items everyone starts with): wait until `inventory.ready.<player>` is true (host). From
then on that player's kept inventory is back and `inventory.count.<player>.<id>` is written, so give only when the count
is 0. A player holds at most one of each tool: a tool they already have is not added again (only its ammo, if the
entry has some, goes onto the one they carry), and a picked-up copy of it is used up the same way.

```lua
function server.tick(dt)
    -- (once per player, when you decide to)
    local key = "inventory.give." .. player
    SetString(key, GetString(key) .. " mymod_bandage:2 mymod_crowbar")
end
```

Always append to what is already there, as above: another mod may have written to it in the same frame.

Tools go into the inventory and onto the first free hotkeys, in the order given (a full hotbar: the grid only).
A gun of a gun mod (`.takes`) given as `gun:1:12` has 12 rounds loaded; any other tool given with a count gets that
many uses, without one it gets one pack (`inventory.tools.<id>.ammo`), or needs none.

## Taking items back

A game mode that hands out items for a round can take them back: on the host, add to `inventory.take.<player>`,
entries `id` (all of them) or `id:count`, separated by spaces. They go from the grid, the hotkeys and what is worn;
nothing is dropped, and items the player doesn't have are ignored. It works while the player is blocked
(`inventory.block`), and waits until a player's kept inventory came back after joining.

```lua
local key = "inventory.take." .. player
SetString(key, GetString(key) .. " mymod_grenade mymod_flag")
```

## Items in a map or a spawn

Any body with the tag `invitem=<id>` is an item lying in the world that players can pick up. In a map's XML:

```xml
<body tags="invitem=mymod_goldbar n=3" dynamic="true">
    <vox file="MOD/vox/goldbar.vox"/>
</body>
```

`n=3` is a stack of three. For a tool with ammo add `ammo=6`. For a tool, the body is replaced by the tool's own
model, loose (it falls). Add the tag `fixed` to keep it where you put it, static, until someone picks it up (a gun
rack; dropped again it is loose). The body's rotation is kept. The tool's model lies along its local z, pointing to
-z, with the body's origin at its rear end: the pistol is 0.22 m long, the shotgun, rifle and rocket launcher about
0.85 m (measured in game).

## The store and gold coins

Players buy from the store column in the inventory screen, with gold coins.

- **Your price** is `.price` on your tool or item (above).
- **A mod can override** any price: `SetInt("inventory.price.<id>", 250)`, or `-1` to take an item off sale.
- **The host's shop settings** (in game: the store tab's SETTINGS button, host only): for every item the store sells,
  from any pack, the host sets its price, whether it is sold, and a stock per map (sold at most n times on this map,
  by everyone together, then "SOLD OUT"; full again on the next map). Saved on the host's PC
  (`savegame.mod.shop.<id>.price / .off / .stock` of the Inventory) and kept across maps and sessions; they win
  over your `.price` and over `inventory.price.<id>`. Nothing to do in your pack: your price is the starting point,
  and an item the host takes off sale is still bought back.
- **Selling.** Whatever the store sells, it buys back for 60 % of its price: the player drags the item onto the
  store. A stack is sold whole. A tool with ammo sells for the share of its pack that is left (half the ammo, half
  the money). An item without a price cannot be sold. The host can change the share:
  `SetFloat("inventory.sell", 0.5)`, or `0` for no selling.
- **Money is gold coins**, the inventory's own: one number per player on the host, `inventory.gold.<player>`,
  shown in the bottom right corner of the screen and in the inventory. Every player starts with 500. The store
  takes the price from it and pays sales into it. Read it, but don't write it yourself: a player who never used the
  store has no wallet key yet, and two scripts writing it in one tick race each other.
- **Paying or taking gold:** append changes to `inventory.goldadd.<player>` on the host, `"n[:reason] ..."` with a
  signed whole number. The inventory reads and clears it every tick, makes the wallet first if it is missing, never
  goes below 0, saves it with the player's inventory, and shows a note ("+150 gold: Round won"; write the reason
  with `_` for spaces). It works while the player is blocked too (no note then).

  ```lua
  local k = "inventory.goldadd." .. player
  local s = GetString(k)
  SetString(k, s == "" and "150:Round_won" or s .. " 150:Round_won")   -- 150 gold coins for the player
  ```
- **Selling things of your own for gold** (a shop your mod draws): append `"token:n[:reason]"` to
  `inventory.spend.<player>` on the host. Each entry is all or nothing: paid when the player has at least `n`, else
  nothing; the answer is `inventory.spent.<token>` = `"ok"` or `"no"` (clear it after reading). Entries are taken in
  order, so of two that don't both fit only the first is paid. Works while the player is blocked.
- **Every player has a wallet** (`inventory.gold.<player>`) as soon as the inventory sees them (not with
  `inventory.free`), so you can show the balance before their first purchase.
- **Gold in the world**: gold can lie on the ground (a coin, coins, a pouch or pouches, by amount) and players pick
  it up with E into their wallet. Players drop it from the inventory (drag the gold out of the window), a share falls
  where a player dies (the mod's option, 20 % by default; a game mode can set `inventory.deathloss` = 0..1 on the
  host), and **your mod can drop some**, e.g. when a monster is killed: append `"x,y,z,amount"` to
  `inventory.dropgold` on the host (several separated by spaces); the inventory spawns it there and clears the key.

  ```lua
  -- my monster died at pos: it drops 75 gold (only when the Inventory runs)
  if GetBool("inventory.present") then
      local s = GetString("inventory.dropgold")
      SetString("inventory.dropgold", (s == "" and "" or s .. " ") .. string.format("%.2f,%.2f,%.2f,%d", pos[1], pos[2], pos[3], 75))
  end
  ```
- **Is the inventory there?** `GetBool("inventory.present")` is true while it runs (set again every second).
- **The key that opens the inventory**: `inventory.key.open` (on every machine), e.g. to open your own screen on it.
- **Is the inventory screen open?** `GetBool("inventory.screenopen")` on that player's own machine (local, not
  synced): skip your name tags, speech bubbles and other world labels while it is true, so they don't draw over it.
- **Where is the hotbar?** `GetInt("inventory.hotbar.top")` on the player's own machine (local): its top edge in UI pixels over the bottom of the screen (the 1920 x 1080 UI), 0 while it is not drawn (screen open, dead, blocked). Draw your own hints above it.
- **How long kept inventories last**: `inventory.keep` (synced) is the host's option, `"session"` (kept through map
  and mode changes until the host's NEW SESSION) or `"map"` (every map or mode change starts everyone empty).
  `inventory.session` (synced) changes whenever they start over (NEW SESSION; with `"map"`, every map). Keep your own
  per-player things with it and drop them when it changes.
- A map or game mode can switch the store off (`SetInt("inventory.store", 0)`) or make everything free
  (`SetBool("inventory.free", true)`), both on the host.

## Clothing and armour

The Inventory mod puts clothing on the player's character, fits it to each of the game's characters, and gives it
a slot, an icon, a price and its stats. Your pack brings the garment.

You paint ONE garment, on a template body, in MagicaVoxel. The mod reshapes it to fat, thin, tall and short
characters by itself; you do not make one model per character.

**The step-by-step guide for making a garment is `MODDING_CLOTHING.md`, next to this file. The `example pack`
folder has the template body and a finished T-shirt and cap.** In short, your clothing pack:

1. copies one file from the Inventory mod's folder (`inventory_api.lua`) into its own folder,
2. brings one `.vox` per garment, painted over the template body,
3. registers it with one call:

```lua
#version 2
#include "inventory_api.lua"

InventoryClothing({id = "mymod_tshirt", name = "Red T-Shirt", slot = "top", layer = 1,
                   vox = "MOD/vox/tshirt.vox",
                   parts = "chest stomach shoulder_l shoulder_r arm_upper_l arm_upper_r",
                   covers = "chest stomach shoulder_l shoulder_r arm_upper_l arm_upper_r",
                   tint = true, armor = 0, mobility = 0, noise = 0, price = 60,
                   icon = "icons/tshirt.png", drop = "vox/drop_tshirt.vox"})

function client.tick(dt) InventoryClientTick() end
```

What the fields mean to the player:

| Field | Meaning |
|---|---|
| `slot` | Where it is worn: `"head"`, `"top"` (upper body), `"back"` (backpacks and other gear carried on the back), `"legs"` (lower body), `"feet"`. One item per slot. |
| `armor` | Defence, 0 to 1: the share of a hit it blocks. Pieces multiply: two pieces of 0.5 block 0.75. With the immunity (total defence / 5), see [How armour works](#how-armour-works). |
| `mobility` | Added to the wearer's walking speed and jump on land: `-0.10` = 10 % slower. It doesn't count in water. |
| `swim` | Added to the wearer's swimming speed: `0.5` = 50 % faster in water (flippers). Optional, 0 by default. Since `mobility` counts only on land, give heavy armour a negative `swim` too, or it swims as fast as nothing worn (a guide per piece: plate -0.3 to -0.4, mail -0.2, leather -0.05 to -0.1). |
| `noise` | Added to how loud the wearer moves: `0.35` = 35 % louder, `-0.25` = quieter. |
| `price` | The store's price. `-1` = not sold. Left out: 150, plus 50 for every 5 % of armour. |
| `icon`, `drop` | As in [The files](#the-files). |

The other fields (`layer`, `vox`, `parts`, `covers`, `tint`) describe the model and are explained in the clothing
guide.

## Melee weapons

A weapon that is an ordinary tool (your own script does the hitting) already works: see
[A tool](#a-tool-or-weapon).

For a sword, an axe, a frying pan, the Inventory mod has a ready-made melee system: wind-up, swing, a hit box that
follows the weapon, damage, knockback, armour. Your pack brings the model and one call:

```lua
#version 2
#include "inventory_api.lua"

InventoryWeapon({id = "mymod_pan", name = "Frying Pan", prefab = "MOD/prefab/pan.xml", hands = 1,
                 style = "chop", length = 0.55, power = 0.22, delay = 0.30, cooldown = 0.40, knockback = 6,
                 price = 120, icon = "icons/pan.png"})

function server.init() InventoryServerInit() end
function client.tick(dt) InventoryClientTick() end
```

| Field | Meaning |
|---|---|
| `hands` | 1 or 2. |
| `style` | The swing. One hand: `slash`, `stab`, `chop`. Two hands: `smash`, `sweep`, `thrust`. |
| `length` | Metres from the grip to the tip. |
| `power` | The share of full health a hit takes, 0 to 1. |
| `delay` | Seconds from the click to the blow. |
| `cooldown` | Seconds after the blow before the next swing. |
| `knockback` | How hard the victim is pushed, in m/s. |

**Do I have to animate it?** No. Pick a `style` and the swing is done for you. If none of the six fits, you can
give your own swing as three poses of the weapon (end of the wind-up, the blow, the follow-through); the hit box
follows whatever you give. Teardown has no way to load a hand-animated clip for a held tool, so three poses are
the limit.

The prefab, the model, the optional fields and the custom swing are in `MODDING_WEAPONS.md`, next to this file,
with a working frying pan in the `example pack` folder.

## Game modes: players without an inventory, and tools of your own

Two host keys, for game modes (both read every tick, so set or clear them whenever roles change):

| Key | What it does |
|---|---|
| `inventory.block.<player>` (bool, synced) | The inventory is **off** for that player: no inventory screen, hotbar or gold on their screen, no picking up, no punch, no store, no consumables, and worn clothing has no effect (no armour, mobility or noise; the character shows its own look). The inventory leaves their tool wheel alone. Everything they carry, wear and own in gold is **kept** (not dropped, not even at death) and comes back when the key is false or cleared. A missing key means not blocked. |
| `inventory.keepondeath` (bool) | Nobody loses anything at death: items, worn clothing and gold all stay with the player (no drop, no gold share). Missing: the usual death drop. |
| `inventory.consumables` = false | No consumables: using one shows "Not in this game mode" and keeps the item; running speed boosts end. Missing or true: allowed. |
| `inventory.healing` = false | No healing: a consumable that heals shows "No healing in this game mode" and is kept; other consumables (speed boosts) work. Missing or true: allowed. |
| `inventory.scatter` = false | No gold lying around the map (the mod's option "Gold lying around the map", on by default: piles of 1-20 up to 300 in all, back 60 s after they are taken). The piles out are removed. Missing or true: the host's option decides. |
| `inventory.nopunch.<player>` = true | That player can't punch with bare hands (a punch already winding up lands nowhere); armour, the HUD, items and gold stay as they are. Read every tick: set it while the player is down, clear it after. Missing or false: they punch. |
| `inventory.stow.<player>` = "id id ..." | Those tools are put away and can't be used while the list names them (out of the wheel; a hotkey for one does nothing). The items stay where they are, hotkeys and loaded ammo included, and come back when the list no longer names them. Set and clear it on change, not every tick (Underwater Exploration: guns while the head is under water). |
| `inventory.armored.<player>` = true | Set it in the tick your mode changes that player's health (`SetPlayerHealth`) by an amount you already took the armour off (`inventory.stat.<player>.defense`): the armour gives nothing back for that change. Cleared by the inventory. Without it, a health loss gets the armour's share back. |
| `inventory.keeptools = "id id ..."` | Tool ids the inventory **never touches**: they are not items, and it never enables, disables or puts them away. Your mode hands them out (`SetToolEnabled`, `SetToolAmmo`) and takes them back itself, for everyone. |

```lua
-- a monster this round: no inventory; a human next round: theirs back
SetBool("inventory.block." .. p, true, true)
ClearKey("inventory.block." .. p)
-- the mode's own tools, managed by the mode
SetString("inventory.keeptools", "mymode_goo mymode_noisemaker", true)
```

**Warning: tools in `inventory.keeptools` stay on the game's own tool bar.** The inventory takes over the game's bar
and number keys for every other tool, but it leaves kept tools alone, so they keep their game groups. The game's bar
then shows them, and its number keys 1-6 pick them while the inventory's hotkeys 1-9 pick other items with the same
keys. Players get two tool bars that fight over the number keys.

**The fix: make your tools inventory items instead of keeping them.**

1. Declare each tool on every machine (in both `server.init` and `client.init`): `inventory.tools.<id>` = true, with
   `.price` = -1 (not sold), `.icon` (a picture in your mod), and for tools that get used up `.ammo` (uses per item)
   and `.spent` = true (the item goes when the last use is gone).
2. Hand them out with `inventory.give.<player>` (for example `"mymode_goo:1:2"` for 2 uses); they land on the
   player's hotkeys.
3. Count uses with `inventory.use.<player>.<id>` instead of `SetToolAmmo`, and don't call `SetToolEnabled` on them.
4. Take them back when the round ends with `inventory.take.<player>` (see "Taking items back"); kept inventories
   last across maps, so leftovers would otherwise carry over.

Keep `inventory.keeptools` only for tools players must never see on the inventory's hotbar, and only for players
whose inventory is blocked.

## Guns, ammo and reloading

A gun can hold rounds of separate **ammo items**: give the gun `inventory.tools.<gun>.takes = "<ammo id> ..."` and
define the ammo as an item of kind `"ammo"` (`inventory.items.<id>.kind = "ammo"`, with `.box` = how many one
purchase gives and `.price` for that box). A player drags an ammo stack onto the gun to load it and double-clicks the
gun to unload it; the gun stays when empty and is sold empty. The game's ammo count follows the rounds.

**Magazines and reloading belong to the gun's mod** (the McPuppet Basic Guns Pack has the game's guns'). The
inventory gives you, on the host:

| Key | |
|---|---|
| `inventory.ammo.<player>.<gun>` | the rounds loaded in that player's gun (while it is on a hotkey) |
| `inventory.shots.<player>.<gun>` | rounds used from it so far (a counter: compare with the last value you saw) |
| `inventory.cap.<player>.<gun>` = n | **you write it**: at most n rounds can be fired now (your magazine); 0 while you reload. The game's count becomes that (less the shots since you last changed it). Without it the game's count is all the rounds. |

A magazine is then: count the shots off it, write it as the cap, and when it is empty (or on your reload key) write
0 for the reload's time, then refill it from the rounds.

**A tool of your own that burns ammo or fuel by itself** (not by the game's shots, e.g. a scripted torch): add what
it used to `inventory.use.<player>.<tool>` (a float, on the host). The inventory takes that off the tool's loaded
ammo and clears the key every tick; read `inventory.ammo.<player>.<tool>` to know when it is empty. The McPuppet
Basic Tools Pack's blowtorch does this with its fuel.

**Refilling a tool** (a rack or station that tops up rounds or fuel, e.g. a spear rack for a harpoon): add the
rounds to `inventory.load.<player>.<tool>` (on the host). The inventory adds them to the tool that player carries, up
to one item's own `inventory.tools.<tool>.ammo`, sets the game's count to match, and clears the key every tick. A
player who doesn't carry the tool gets nothing. For tools without `.takes` (guns load ammo items instead). Never
raise the count with `SetToolAmmo`: the inventory writes its own count back.

## How armour works

A hit of `damage` (share of full health) takes `max(0, min(damage - immunity, damage * (1 - defense)))`: the
stronger of two protections. The **immunity** is the defence / 5; it wins up to hits of 0.2 (20 % of health), so
small hits on heavy armour do little or nothing. Above that the defence's share wins.

- The immunity is a budget per burst of damage, not per tick: what it absorbs is used up, and it fills again after
  0.4 s without a loss (a hit the share protected leaves it whole). So damage over time gets through.
- Bare-hand punches: no immunity, only the defence's share.
- **Fire and other elemental damage: no armour at all.** A player standing in fire, and blows dealt with the causes
  `fire`, `acid`, `poison`, `electric` or `elemental`, take the full damage.
- A mode that changes health itself works the damage out with the formula above from the published `.defense` and
  `.immunity` (the full damage for elemental attacks) and sets `inventory.armored.<player>` in the same tick.

## What items are made of

Every item has a list of what it is made of, with the grams of each material, for crafting, salvage, metal
detectors, weight or fire. **Describe your items** with `.materials` on the definition, on every machine (the
same key under `inventory.items`, `inventory.tools`, `inventory.clothing` or `inventory.weapons`):

```lua
SetString("inventory.tools.mymod_crowbar.materials", "steel:1800 rubber:120")
SetString("inventory.items.mymod_medkit.materials", "plastic:250 cloth:120 paper:20")
SetString("inventory.clothing.mymod_vest.materials", "cloth:900 ceramic:2400")   -- a vest with ceramic plates
```

Amounts are **grams in ONE item** (one of a stack: one round, one bandage). A tool with uses (planks, bombs) is
described as bought, with all of them. A gun's loaded rounds are not included. Whole grams; under 1 g, write 1.

**The materials.** Use only these words (the list is small on purpose):

| Group | Words |
|---|---|
| Metals | `steel` `aluminium` `copper` `zinc` `tin` `lead` `gold` `silver` |
| Other | `wood` `paper` `cloth` `wool` `leather` `rubber` `plastic` `glass` `ceramic` `stone` `explosive` `fuel` `water` `food` |

- **Alloys are their metals**, mixed: brass is copper and zinc, bronze copper and tin, solder tin and lead. The
  one exception is `steel`, which stands for any iron or steel.
- **Composite things are their parts:** electronics are copper, plastic and glass; Kevlar is cloth; a ceramic
  armour plate is ceramic.
- `cloth` is any woven fabric (cotton, linen, nylon, canvas); `wool` and felt are `wool`. `paper` includes
  cardboard. `stone` includes concrete and rock. `explosive` includes gunpowder and propellant. `fuel` is any
  burnable liquid or gas. `food` is anything eaten (sugar, meat, bread); a drink is mostly `water`.
- A few other common words are understood and changed into these: `iron` -> steel, `aluminum` -> aluminium,
  `brass` -> copper 65 % + zinc 35 %, `bronze` -> copper 88 % + tin 12 %, `solder` -> tin 60 % + lead 40 %,
  `cotton` / `nylon` / `kevlar` / `canvas` -> cloth, `cardboard` -> paper, `concrete` -> stone, `porcelain` /
  `clay` / `brick` -> ceramic, `gunpowder` -> explosive, `petrol` / `oil` -> fuel. Any other word is left out.

**Reading it.** On the host the Inventory publishes, for every item it knows (synced to every machine):

| Key | Meaning |
|---|---|
| `inventory.materials.<id>` | `"steel:2700 wood:800 glass:60"`: the words above, most grams first. |
| `inventory.materials.<id>.grams` | The total, in grams (one item). |
| `inventory.materials.<id>.source` | Written last. `mod`: its mod described it. `model`: nobody did, so it was read off the item's model; the game only knows metal (-> steel), wood, plastic, glass and stone there, and the grams are a guess by kind (a tool 1.5 kg, clothing 800 g). `none`: nothing known. |
| `inventory.materialwords` | The list of words, space-separated. |

```lua
-- a crafting mod: how much steel is in the player's rifle?
for word, grams in string.gmatch(GetString("inventory.materials.rifle"), "(%a+):(%d+)") do
    if word == "steel" then DebugPrint("steel: " .. grams .. " g") end
end
```

Examples from the McPuppet packs: pistol `steel:850 plastic:150`, rifle `steel:2700 wood:800 glass:60`, a pistol
round `lead:7 copper:4 zinc:1 explosive:1` (written as `lead:7 brass:4 copper:1 explosive:1`), BlueTide
`water:300 food:40 aluminium:15`.

## Containers: boxes and furniture that hold items

The Inventory keeps a container's contents and draws it: the player's screen opens with the container's cells on the
left (where the equipment is), their own grid on the right and the hotkeys along the bottom. Moving items between the
two is one step on the host, so nothing is lost or doubled. Your mod decides where containers are and when one opens
(the Storage mod does this for tagged furniture: a map maker only tags bodies, see the Storage mod's API.md). All keys
are host registry keys.

| Key | What it does |
|---|---|
| `inventory.container.<cid>.slots = n` | Declares a container (`cid`: letters, digits and `_`). At most 216 cells; the panel shows 36 a page (6 x 6) with page buttons, and `c:<n>` counts on through the pages. Drag an item onto a page button to carry it to that page. |
| `inventory.container.<cid>.name = "Footlocker"` | Its name, shown as the panel's header (`_` shows as a space). |
| `inventory.container.<cid>.put = "id[:n[:ammo]] ..."` | Puts items in (append to it; read and cleared): stacks fill first, then free cells. What doesn't fit, or an id still unknown after 10 s, is added to `.full` as `"id:n ..."`. |
| `inventory.container.<cid>.spill = "x,y,z"` | Drops everything in it at that point as items in the world, and forgets the container: the whole `inventory.container.<cid>` is cleared (declare it again to use the cid again). Use it when the furniture breaks. A `.put` written in the same tick is laid in first, so it falls out too. |
| `inventory.container.<cid>.count` | Written by the Inventory: how many cells hold something. |
| `inventory.open.<player> = cid` | Opens that player's screen with the container. The Inventory clears it when the player closes the screen (I, Esc, or E while a container is open, from 0.3 s after it opened), dies, is blocked or leaves. Clear it yourself to shut the screen (they walked away). A cid nobody declared: cleared, nothing opens. |
| `inventory.picked.<player>` | Written by the Inventory: goes up by 1 on every E press that hit an item lying in the world. See below. |
| `inventory.aimitem` | Local, on every machine: `true` while the player's "E: pick up" hint shows. Hide your own E hint then. |

In the screen: drag between the container and the grid both ways (onto an empty cell, a stack of the same item, or a
swap). Right-click a container cell moves it into the grid; right-click a grid cell moves it into the container. A
hotkey dragged onto a container cell puts the item it points at in. Dragged out of the window, a container's item is
dropped in the world. A tool keeps its ammo. A tool taken into a grid that already holds that tool gives it its ammo
(as picking up a second one does), and a tool coming in gets the first free hotkey. Two players can look into one
container at once: they see the same cells.

**E on an item lying on a container.** Your E opens the container, the Inventory's E picks up the item: let the
pickup win. Read `inventory.picked.<player>` every tick and keep the last value. When E is pressed, remember the
value you read the tick BEFORE the press, and open one tick later only if the key still has that value. This works
whichever script ticks first.

```lua
-- server.tick, per player p (a sketch)
local picked = GetInt("inventory.picked." .. p)
if pending[p] then                                  -- the tick after the press: no pickup in between -> open
    if picked == pending[p].before then SetString("inventory.open." .. p, pending[p].cid) end
    pending[p] = nil
end
if InputPressed("interact", p) and lookingAt[p] then
    pending[p] = {cid = lookingAt[p], before = lastPicked[p] or picked}
end
lastPicked[p] = picked
```

Contents are kept for the map only (not yet across maps or sessions).

## Fingerprints: who touched an item

Every item remembers the last 3 players who took it into their hands, newest first, with the time: picked up from
the ground, taken out of a container, bought, or given by a mod (`inventory.give`). Moving it inside your own
inventory or wearing it adds nothing. Putting it down (dropped, dropped at death, put into a container) touches it
too: so an item wiped with bleach while carried and then dropped bare-handed has the player's prints again. The prints
travel with the item through the grid, the ground, containers and other players; when two stacks merge the newest 3 of
both stay, a split part keeps a copy. They are kept on the host only and are not saved from map to map.

Gloves (either key below): while they last the player leaves no prints, picking up or putting down. What they carried
before keeps the prints it has. Nothing happens when the gloves come off: an item picked up in gloves gets its wearer's
prints only when they put it down bare-handed later.

You never read or write the prints yourself: you declare a tool that does it, and the Inventory uses it.

| Key (on every machine, as for any tool) | Meaning |
|---|---|
| `inventory.tools.<tool>.prints = "show"` | The tool is a fingerprint kit: used on an item it shows a card "Fingerprints on <item>" with the names, newest first, no times ("No fingerprints" when there are none). |
| `inventory.tools.<tool>.prints = "wipe"` | The tool is bleach: used on an item it wipes its prints ("Wiped clean: <item>"). |
| `inventory.tools.<tool>.ammo = n` / `.spent = true` | As for any tool: n uses per item, gone after the last one. One use per application. |
| `inventory.items.<id>.prints` | The same for a plain item (not a tool): one of the stack per use. Only by dragging (below). |
| `inventory.items.<id>.noprints = true` / `inventory.clothing.<id>.noprints = true` | Gloves: while a player WEARS this item, they leave no prints (above). |
| `inventory.noprints.<player> = true` (host) | While set, that player leaves no prints (a mod's own gloves: set and clear it yourself). |

Using it (the Inventory does it all, on the host):

- **In the inventory screen:** drag the kit or bleach onto an item in the grid, the equipment or an open container.
  Nothing moves; the item is checked or wiped.
- **In the world:** with the tool in the hands, click (`usetool`) at an item lying on the ground: the item looked at
  when E would pick it up. "Aim at an item" otherwise. The item stays where it lies.

Each use counts as a shot of that tool: `inventory.shots.<player>.<tool>` goes up by one (play your puff of dust or
spray from it). The Inventory does not animate or draw the tool in the hands: register it, give it a model and tick
`toolanimation.lua` for it as for any tool of your own (see Melee weapons / the Basic Tools Pack's blowtorch).

## For mods that react to the player's gear

On the host, the inventory publishes what each player's worn items add up to:

| Key | Meaning |
|---|---|
| `inventory.stat.<player>.defense` | 0 to 1, the share of a hit blocked. |
| `inventory.stat.<player>.immunity` | The defence / 5 (full plate, defence 0.73: 0.146): see [How armour works](#how-armour-works). |
| `inventory.stat.<player>.mobility` | A factor, 1 = normal (on land). |
| `inventory.stat.<player>.swim` | A factor, 1 = normal: the swimming speed. The inventory applies it at the surface (from the chest down in water); a diving mod multiplies its own under-water speed by it. |
| `inventory.stat.<player>.noise` | A factor, 1 = normal. A creature mod multiplies the sound it hears from that player by it. |
| `inventory.metal.<player>` | How many metal items the player carries (grid and worn; a stack counts once), written when it changes: for metal detectors. An item is metal by its `.metal` (`inventory.items` / `tools` / `clothing` / `weapons.<id>.metal = true / false`), else when its [materials](#what-items-are-made-of) contain a metal, else (nothing known about it yet) tools, weapons and ammo are metal. |

### Melee hits on things that are not players

Melee weapons damage players by themselves. Everything else a blow lands on is announced, so a mod with its own
creatures (NPCs made of invisible hitbox shapes, monsters) can take the damage itself. On the host, for every place
a swing lands on a shape that is not a player's, the fields are written first and the counter last:

| Key | Meaning |
|---|---|
| `inventory.melee.hits` | `true` once this event exists (check it before relying on the keys below). |
| `inventory.melee.hit.last` | int: the number of the latest hit, n. Read the hits from your last n up to this one. |
| `inventory.melee.hit.<n % 16>.shape` / `.body` | int: the shape hit and its body. |
| `inventory.melee.hit.<n % 16>.x` / `.y` / `.z` | float: the point where the weapon met it. |
| `inventory.melee.hit.<n % 16>.attacker` | int: the player who swung. |
| `inventory.melee.hit.<n % 16>.weapon` | string: the weapon's id. |
| `inventory.melee.hit.<n % 16>.power` | float: the weapon's power, the share of full health it takes off an unarmoured player (0 to 1). |
| `inventory.melee.hit.<n % 16>.knockback` | float: m/s a player it hits is thrown back with. |
| `inventory.melee.hit.<n % 16>.dir.x` / `.dir.y` / `.dir.z` | float: the direction of the weapon at that moment, unit length. |
| `inventory.melee.hit.<n % 16>.swing` | int: the swing's number, the same for every place one swing lands. |

One swing lands in several places, one event each: the blade crosses a shape all along its way (4 to 12 events
for one swing at a box, seen in game). **Count the power once per swing and target**, by `.swing`. Tag a shape `nohole` and the weapon cuts no hole in it (for
hitbox shapes that should not be damaged).

```lua
local seen = GetInt("inventory.melee.hit.last")         -- (at init)
local hurtBy = {}                                       -- swing number -> true: already counted
-- each tick on the host:
local last = GetInt("inventory.melee.hit.last")
for n = math.max(seen + 1, last - 15), last do
	local k = "inventory.melee.hit." .. (n % 16) .. "."
	local sh = GetInt(k .. "shape")
	local swing = GetInt(k .. "swing")
	if IsHandleValid(sh) and HasTag(sh, "mymonster") and not hurtBy[swing] then
		hurtBy[swing] = true
		-- hurt it by GetFloat(k .. "power")
	end
end
seen = last
```

### Item colours

Every item the inventory knows (tools, clothing, other mods' items) gets its colours, written by the host and synced to
every machine, keyed by the item's id (the tool id, the clothing id, the item id):

| Key | Meaning |
|---|---|
| `inventory.colors.<id>.name` | The main colour, one word: `black grey white red pink orange brown beige yellow olive green cyan blue purple gold` (gold: orange or yellow metal). |
| `inventory.colors.<id>.text` | How a person would say it: `"red"`, `"grey and red"`, `"blue, white and black"`. |
| `inventory.colors.<id>.rgb` | The main colour as `"r g b"`, 0 to 1. |
| `inventory.colors.<id>.list` | Each colour with its share of the item's surface: `"grey:0.70 red:0.30"`. |
| `inventory.colors.<id>.material` | What most of it is made of, the game's material name (`metal`, `wood`, `plastic`, ...). |
| `inventory.colors.<id>.tinted` | `true`: mostly drawn in the owner's player colour. |
| `inventory.colors.<id>.source` | Written last. `"mod"`: the item's own mod said (its `.color` key). `"model"`: read off the item's model. `"none"`: no model to read, the other keys are missing. |

Where the colours come from: the item's own `.color` key if its mod set one (it wins, also when set later). Otherwise
the inventory reads the colours off the item's model: a tool's world model, else the item's `.drop` model. It
counts the colours on the outside of the model by area. The main colour is not always what a person would call the
item's colour (a gun of grey metal with a red grip is mostly grey), so use `.text` or `.list` when that matters.
The colours appear a few seconds after the map loads, one item every few frames.

```lua
local id = GetPlayerTool(player)
if GetString("inventory.colors." .. id .. ".source") ~= "" then
	DebugPrint("a " .. GetString("inventory.colors." .. id .. ".text") .. " " .. id)
end
```

## Dressing your own NPCs

A mod that draws NPCs as the game's own characters (it spawns `player/player_<character>.xml` itself, from a client
script, on every machine) can dress them in any pack's clothing, exactly as players are dressed: the character is
stripped to its body, the items are fitted to it and follow its bones. Write these keys from your **client** script,
on each machine (they are that machine's own: the animator handle exists only there):

| Key | Meaning |
|---|---|
| `inventory.npc.list` | string: your NPCs' keys, space separated (letters, digits, `_`; prefix them with your mod's name). Other mods add theirs to the same list: keep their words, change only yours. |
| `inventory.npc.<key>.anim` | int: the animator handle of the character you spawned for that NPC (`GetEntityType(e) == "animator"` among the entities `Spawn` returned). |
| `inventory.npc.<key>.char` | string: the character's id (`sven_lagom`): the game's characters get the clothes fitted to their own body. |
| `inventory.npc.<key>.wear` | string: item ids, space separated, one per slot. `""` = the character as it is; `none` = the bare body. |

- Change `.wear` whenever the outfit changes (a helmet off at rest): the NPC is dressed again.
- A new animator (the NPC spawned again) is dressed again by itself; the clothes go with a deleted character.
- The NPC's own shapes are only hidden (tagged `invisible`), not removed: they keep their weight, joints and
  collisions, so your hit tests on them and `MakeRagdoll` work as with an undressed NPC (the body falls, the clothes
  with it).
- When an NPC goes for good, take its key off the list and `ClearKey("inventory.npc.<key>")`: its clothes are removed
  and its own shapes show again.
- The clothes' parts take the collision filter of the NPC's own shapes on each bone and follow it when you change it
  (an NPC that players pass through, a ragdoll).
- Only what is listed in `inventory.clothing.<id>` is drawn: check `HasKey("inventory.clothing.<id>.name")` before
  using an item, a pack may not be installed. Packs need Inventory API 2 (`INVENTORY_API` in their
  `inventory_api.lua`) to draw on NPCs.
- Drawing only: no armour, no speed. Your mod applies the items' `inventory.clothing.<id>.armor` / `.mobility` /
  `.noise` to its NPCs itself (players: `taken = damage * (1 - armor1) * (1 - armor2) ...`, see
  [How armour works](#how-armour-works)).

```lua
-- client.tick, for each NPC character c you spawned (c.anim = its animator):
SetInt("inventory.npc.mymod_bob.anim", c.anim)
SetString("inventory.npc.mymod_bob.char", "sven_lagom")
SetString("inventory.npc.mymod_bob.wear", "tac_helmet tac_carrier tac_pants tac_boots")
-- and once: add "mymod_bob" to inventory.npc.list (keeping the other words in it)
```

## Checklist when something does not show up

- Is the Inventory mod enabled, and your mod too?
- `version = 2` in `info.txt`, `#version 2` on the first line of every script?
- Are your lines run on the client as well (`client.init`)? An item defined only on the host has no name or icon
  for the players.
- Is the id free of spaces and dots, and the same everywhere?
- Icon missing: is the path given without `MOD/`, and spelled as the file is (capitals count)?
- Not in the store: does it have a `.price` (items) that is not `-1`?
- Testing with friends: multiplayer only runs mods from the Workshop, and everyone needs the same version.
