
I’d like to share a lightweight addon that I—or, to be more honest, Gemini and I—created specifically for **WoW Forever** and **AnoCore** to make questing with playerbots much smoother and cleaner. It integrates directly into the default Blizzard Objective Tracker and GameTooltip without cluttering your chat.

## Key Features

* **Full Multi-Objective Bot Progress in Tooltips:** Hovering over a quest in the Objective Tracker silently queries your bots (`q [Quest]`) and displays **every individual objective** for each bot—matching your own character's layout with authentic Blizzard checkmarks, progress markers, and status colors (including `Ready for turn-in`).

<img width="590" height="579" alt="image" src="https://github.com/user-attachments/assets/d20348c0-d48c-4926-9576-027a027fa0fb" />

<img width="494" height="574" alt="image" src="https://github.com/user-attachments/assets/7aa8a89e-a85e-4bd4-989a-9cda79b8ce6a" />

* **"Mismatched Quests" Tracker Module:** Adds a native-looking collapsible section right below your tracked quests. Click the refresh button (`↻`) to scan your party or raid and see every quest that isn't shared across all members, with verified color-coded names (**Green** = completed, **Gray** = in progress, **Red** = missing). Click a quest to link it in chat, or **Shift-Click** to share it directly.

<img width="486" height="582" alt="image" src="https://github.com/user-attachments/assets/e9ecf711-67c1-4a68-a1f0-e96eca0e5174" />

* **Localized Quest Names & Tooltips Even Without the Quest:** Automatically fetches localized quest titles, descriptions, and accurate completion states from the server for quests held only by your bots—even if your active character has already completed or doesn't have them.

* **Smart Auto-Share:** Automatically pushes missing quests to your bots on hover, with built-in anti-spam protection and session memory for unshareable/class quests.

* **Zero Chat Spam:** Hides background `q` / `quests` whispers and system sharing errors while leaving your own bot macros (like `r [Item]`, `stats`, `gear`, etc.) completely untouched.

* **Full WoW Forever Quest Database & Self-Learning Cache:** Includes over 6,000 quests (both Classic and custom WoW Forever content) combined with an account-wide localization cache that automatically learns and translates bot responses into your client's language.

* **Multi-language UI:** Automatically adapts to English, Russian, German, Polish, French, Spanish, and Italian clients.

* **Customizable Settings:** Accessible via `Esc -> Options -> AddOns -> BotQuestSync` (configure hover delay, cooldowns, auto-hide when all quests match, tooltip filtering, tracker scale, max rows, and full cache reset).

## Installation

1. Download the latest `BotQuestSync.zip` from the [**Releases**](../../releases) page.
2. Extract the archive into your `Interface\AddOns` folder (make sure the resulting path is `Interface\AddOns\BotQuestSync`).
3. Restart the game or type `/reload`.
