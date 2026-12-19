I’d like to share a lightweight addon that I—or, to be more honest, Gemini and I—created specifically for **WoW Forever** and **AnoCore** to make questing with playerbots much smoother and cleaner. It integrates directly into the default Blizzard Objective Tracker and GameTooltip without cluttering your chat.

## Key Features

* **Full Multi-Objective Bot Progress in Tooltips:** Hovering over a quest in the Objective Tracker silently queries your bots (`q [Quest]`) and displays **every individual objective** for each bot—matching your own character's layout with authentic Blizzard checkmarks, progress markers, and status colors. You can filter tooltips to show only members who have the quest and toggle character last names in the quest log and details.
 
<img width="426" height="406" alt="image" src="https://github.com/user-attachments/assets/3e689fd6-4713-48ad-b883-a29ac70702e6" /> <img width="365" height="406" alt="image" src="https://github.com/user-attachments/assets/8cf050c1-59c7-4a4c-a97a-013bb8d407ae" />

* **"Mismatched Quests" Tracker Module:** Adds a native-looking collapsible section right below your tracked quests. Click the refresh button (`↻`) to scan your party or raid (with optional auto-sync on login/reload and auto-refresh on quest log changes) and see every quest that isn't shared across all members, with verified color-coded names (**Green** = completed, **Gray** = in progress, **Red** = missing). Quests that require using an item display the item button just like in the default tracker, and clicking it makes your bots use that item. Quest clicks match the default Blizzard Objective Tracker behavior, and you can choose between **Separate** (Amber, Red, or Silver) or **Unified** SuperTrack focus pointers.
 
<img width="378" height="406" alt="image" src="https://github.com/user-attachments/assets/24b63808-b332-4064-a766-97ce7263939a" /> <img width="426" height="406" alt="image" src="https://github.com/user-attachments/assets/af749606-4a3d-41f2-94b5-d04f66a3cedd" />

* **Bot Reward Selection Window:** Lets you pre-assign or manage quest reward choices across your group with unusable items dimmed for each bot's class (**Click** to assign, **Alt+Click** to assign to all, **Shift+Click** to link, **Ctrl+Click** to preview). Supports both server modes (`AltBotRewardChoice = 0` where bots choose automatically and `AltBotRewardChoice = 1` where bots ask in chat), default reward rules (**Most expensive** by vendor sell price, **Let bot decide** via `r auto`, or **Do not select** to leave the prompt in chat), and a reward button indicator (**Yellow icon glow** or **Radial pulse waves**).

<img width="773" height="550" alt="image" src="https://github.com/user-attachments/assets/dbe08ce9-fd3f-4a20-b0a6-7ac173369c42" />

* **World Map & Minimap Pins:** Displays bot-only quest objectives and turn-ins on both the World Map and Minimap with custom icons, round border/dark badge toggles, independent World Map and Minimap icon scales, minimum pin spacing, near-player fade distance on the Minimap, and per-category icon overrides.

<img width="447" height="355" alt="image" src="https://github.com/user-attachments/assets/99c9f9f4-1c01-4e7c-adb0-703485ce570c" /> <img width="478" height="355" alt="image" src="https://github.com/user-attachments/assets/816ba3d5-f078-46be-a5f6-fb14f48c4a2b" />

* **Class Quests on Map & Hidden Quests Manager:** Displays available class quests on the World Map and Minimap in **Auto** mode (matching current party classes and races) or **Manual** class selection, with `Ctrl` chain preview, right-click to mark completed/hide, active party bot polling (from highest level down), an option to hide your own class when **Questie** is enabled to avoid duplicate pins, and a dedicated **Hidden Class Quests** window with status filters (`Active`, `Manual`, `Auto`), sorting, and one-click restore.

<img width="481" height="429" alt="image" src="https://github.com/user-attachments/assets/dcf868d4-be90-412e-91dd-ce50734a0881" /> <img width="477" height="429" alt="Без имени" src="https://github.com/user-attachments/assets/8d6875d4-f7ad-422a-b80e-97f087426882" />

* **Localized Quest Names & Tooltips Even Without the Quest:** Automatically fetches localized quest titles, descriptions, and accurate completion states from the server for quests held only by your bots—even if your active character has already completed or doesn't have them.
<img width="908" height="550" alt="image" src="https://github.com/user-attachments/assets/ac71db1b-49d4-41ec-a23e-fc51bc06ff9b" />
                   ***Note: I did not change the client language, so the translation in the screenshot is only partial.***

 * **Smart Auto-Share & Calibrated Anti-Spam Queue:** Automatically pushes missing quests to your bots on hover with session memory for unshareable/class quests, while hiding background `q` / `quests` whispers and system sharing errors so your own bot macros (`r [Item]`, `stats`, `gear`, etc.) stay untouched. Includes **Standard**, **Adaptive** (built-in server calibration), and **Fast** queue speed modes.

* **Expanded WoW Forever Databases & Self-Learning Cache:** Ships with **6,085** quest entries, **6,095** localized text entries, **3,953** map coordinate entries, **2,420** NPC entries, **1,057** class quest entries, **599** reward entries, and **217** quest item entries, combined with an account-wide localization cache.

* ***Note: Not all narrative quest descriptions are publicly available; therefore, some are provided only in English.***

* **12-Language UI:** Supports automatic client matching and manual switching across English (`enUS`), Russian (`ruRU`), German (`deDE`), French (`frFR`), Spanish EU (`esES`), Spanish LA (`esMX`), Portuguese BR (`ptBR`), Korean (`koKR`), Simplified Chinese (`zhCN`), Traditional Chinese (`zhTW`), Polish (`plPL`), and Italian (`itIT`).

* **Customizable Settings:** Accessible via `Esc -> Options -> AddOns -> BotQuestSync` (interface language, hover delay and cooldowns, tracker scale/font size/max rows and auto-hide when all quests match, focus pointer mode and color, quest item press animation fix, queue speed and calibration, reward rules and button indicator, map/minimap pins and icon overrides, class quest filters, debug mode, and cache reset).

## Installation

1. Download the latest `BotQuestSync.zip` from the [**Releases**](../../releases) page.
2. Extract the archive into your `Interface\AddOns` folder (make sure the resulting path is `Interface\AddOns\BotQuestSync`).
3. Restart the game or type `/reload`.
