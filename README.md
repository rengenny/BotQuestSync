<img width="960" height="674" alt="image" src="https://github.com/user-attachments/assets/5c37aa31-ae9a-4c5b-8351-6f23385bd124" /># BotQuestSync — Group Quest Synchronization for Playerbots

I’d like to share a lightweight addon that I—or, to be more honest, Gemini and I—created specifically for **WoW Forever** and **AnoCore** to make questing with playerbots much smoother and cleaner. It integrates directly into the default Blizzard Objective Tracker and GameTooltip without cluttering your chat.

## Key Features

* **Real Bot Quest Progress in Tooltips:** Hovering over a quest in the Objective Tracker silently queries your bots (`q [Quest]`) and replaces placeholder lines with their actual objective counters (e.g., `4/8`, `Ready for turn-in`) and authentic Blizzard checkmarks.
<img width="960" height="684" alt="image" src="https://github.com/user-attachments/assets/807cdd54-5e8a-47a9-8abb-c396370ff2f0" />
<img width="918" height="814" alt="image" src="https://github.com/user-attachments/assets/e1525a06-e59a-4de3-958e-9b84bd4e16fa" />

* **"Mismatched Quests" Tracker Module:** Adds a native-looking collapsible section right below your tracked quests. Click the refresh button (`↻`) to scan your party or raid and see every quest that isn't shared across all members, with color-coded names (**Green** = completed, **Gray** = in progress, **Red** = missing). Click a quest to link it in chat, or **Shift-Click** to share it directly.
<img width="998" height="1064" alt="image" src="https://github.com/user-attachments/assets/228eca50-0bab-49ca-82bb-8851aa11de87" />

* **Smart Auto-Share:** Automatically pushes missing quests to your bots on hover, with built-in anti-spam protection and session memory for unshareable/class quests.
* **Zero Chat Spam:** Hides background `q` / `quests` whispers and system sharing errors while leaving your own bot macros (like `r [Item]`, `stats`, `gear`, etc.) completely untouched.
* **Full WoW Forever Quest Database:** Includes over 6,000 quests (both Classic and custom WoW Forever content) to automatically translate bot responses into your client's language.
* **Multi-language UI:** Automatically adapts to English, Russian, German, Polish, French, Spanish, and Italian clients.
* **Customizable Settings:** Accessible via `Esc -> Options -> AddOns -> BotQuestSync` (configure hover delay, cooldowns, auto-hide when all quests match, tooltip filtering, tracker scale, max rows, and cache reset).

## Installation

1. Download the latest `BotQuestSync.zip` from the [**Releases**](../../releases) page.
2. Extract the archive into your `Interface\AddOns` folder (make sure the resulting path is `Interface\AddOns\BotQuestSync`).
3. Restart the game or type `/reload`.
