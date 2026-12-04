# UI-Bilder: Prompts für ChatGPT (Owner, ab 2026-12-03)

Planner 2026-12-03 (DECISION_LOG "2026-12-03 — owner: "Owned" picture, larger supplier rows"); PC-36 in `docs/CLAUDE_BACKLOG.md`; Task CM2-OWNEDART. Weitere UI-Bilderwünsche kommen hier als Batch 13, 14 … dazu (gleiches Format). Batch 13 (Events): Owner 2026-12-04.

## Kurz für dich (Deutsch)
1. Den alten Icon-Chat (Batch 1-11) nehmen, dann passt der Stil von selbst. Sonst zuerst den **Stil-Prompt** aus `docs/art/OWNER_ADVENT_DECOR_PROMPTS.md` schicken und auf "ready" warten.
2. Den Prompt von **Batch 12** unten als einen Block schicken.
3. Das Blatt als **PNG mit transparentem Hintergrund** herunterladen und in `C:\Users\valen\OneDrive\Dokumente\ChatGPT\Christmas Market\assets\ui\raw\` legen. Den Namen, den ChatGPT vergibt, darfst du lassen (wie bei PC-35); der Agent benennt es in `icon_sheet_12.png` um.
4. Prüfen, bevor du speicherst: **kein Text, keine Buchstaben, kein Haken-Wort** auf dem Knopf (das Wort "Owned" schreibt das Spiel selbst darüber); die zwei Bilder stehen nebeneinander mit Abstand. Wenn eins nicht passt: "Redo only item N, keep everything else identical".
5. Im Chat schreiben: "PC-36: Blatt 12 liegt in assets/ui/raw". Danach schickt dir der Chat einen Upload-Befehl (wie PC-33), den du ausführst.
- Bis das Bild da ist, zeigt das Spiel den heutigen braunen "Owned"-Knopf.
- Abgabe für das Release am So 2026-12-06: bis **Sa 2026-12-05 12:00**; später kommt es mit dem ersten Update nach der Werbung.

## Batch 12: "Owned" button and check badge
Sheet `icon_sheet_12.png`, **2×1 grid** (1536×1024, two cells of 768×1024), cut into 2 files, transparent background, no text.
| # | File | What it shows | Used where |
|---|---|---|---|
| 1 | `btn_owned.png` | a wide rounded pill button plate, fresh deep green, glossy top highlight, thin gold rim, chunky darker-green lip at the bottom, the middle plain and empty | the button skin of every owned state; the game writes "Owned" / "Bought" / "Yours!" over it (stretched as a 9-slice, so the middle must stay plain) |
| 2 | `badge_owned.png` | a round green seal with a thin gold rim and a big chunky cream check mark, one small sparkle | the corner badge on an owned shop card's picture |

Prompt (copy as one block):
> Next, one sheet image, 1536×1024, a 2×1 grid of two separate game UI pieces side by side, each centred in its cell with clear empty space between them, same style, transparent background, no text, no letters, no numbers:
> 1. A wide rounded pill-shaped game button plate, about three times as wide as tall, seen straight from the front, fresh deep Christmas green with a glossy highlight along the top, a thin gold rim and a chunky darker-green lip at the bottom edge; the middle of the button is completely plain and empty (no icon, no check mark, no text).
> 2. A round glossy green seal badge seen straight from the front, a thin gold rim, a big chunky cream-white check mark in the middle and one small gold sparkle at its upper right.

## For the agents (English)
- Cutting: `tools/ui` pipeline like CM2-SHOPART6 / CM2-DECOPICS (`cut_raw.py`, ART_NAMES), names `btn_owned`, `badge_owned`; art keys `art_btn_owned` (9-slice: slice fields like `art_btn_green`) and `art_badge_owned`. Raw sheet stays an untracked owner file. Upload is owner-only (PC entry with the command, like PC-37).
- Wiring and the fallback: CM2-OWNEDART in `docs/CLAUDE_BACKLOG.md` and its plan.

## Batch 13: Events (owner 2026-12-04 16:35: "immer noch keine Bilder für Events")
Kurz für dich (Deutsch): im selben Icon-Chat den Prompt unten als **einen** Block schicken; das Blatt als PNG mit transparentem Hintergrund in `assets\ui\raw\` legen, den Namen von ChatGPT lassen (der Agent benennt es in `icon_sheet_13.png` um); prüfen: kein Text, keine Zahlen, keine Buchstaben, sechs Bilder in Tabellen-Reihenfolge mit Abstand; sonst "Redo only item N, keep everything else identical". Dann im Chat: "Batch 13 liegt in assets/ui/raw". Bis dahin bleibt alles wie heute. Abgabe für das Release: bis **Sa 2026-12-05 12:00**, sonst mit dem ersten Update.

Sheet `icon_sheet_13.png`, **3×2 grid** (1536×1024, six cells of 512×512), cut into 6 files of 1024×1024, transparent background, no text.
| # | File | What it shows | Used where (today) |
|---|---|---|---|
| 1 | `event_candlelight.png` | a cluster of three lit cream candles in a small fir wreath with gold ribbon and warm glow | Candlelight Market (Advent 1): the event window header and the Candlelight Pack row (today a flat "event" glyph, rows have no picture) |
| 2 | `event_frost.png` | a big pale-blue ice crystal snowflake over a small frosted fir, icicles, cold sparkle | Frost Market (Advent 2): header and Frost Pack row |
| 3 | `event_fair.png` | a small red-and-cream striped fair tent with a gold pennant, a gift pile and a sled in front | Winter Fair (Advent 3): header and Fair Pack row |
| 4 | `event_christmaseve.png` | a glowing gold star above a tiny snowy village roof line at night-blue dusk, a red bow | Christmas Eve Market (Advent 4): header and Christmas Eve Pack row |
| 5 | `community_boost.png` | three cheerful gingerbread figures waving around a stack of gold coins with a glowing sparkle | the "Join our community!" pop-up (x2 cash for 30 min; today text only) |
| 6 | `vip_guest.png` | an elegant black top hat with a gold band and a holly sprig, a gold-topped walking cane leaning on it | the "A VIP guest is here!" toast (today the generic green check badge) |

Prompt (copy as one block):
> Next, one sheet image, 1536×1024, a 3×2 grid of six separate icons in exactly this order, row by row, left to right, each centred in its cell with clear empty space between cells, same style, transparent background, no text, no letters, no numbers:
> 1. Three lit cream-white candles of different heights standing in a small round fir wreath with red berries and a gold ribbon, warm golden candle glow.
> 2. A big glossy pale-blue ice-crystal snowflake hovering above a small frosted fir tree with tiny icicles, cold white sparkles around it.
> 3. A small Christmas fair tent with a red-and-cream striped roof and a little gold pennant on top, a pile of wrapped gifts and a small wooden sled in front, a little snow on the roof.
> 4. A big glowing gold star shining above a tiny row of snowy village rooftops with warm lit windows, a deep blue evening glow behind the roofs, a small red bow under the star.
> 5. Three cheerful gingerbread figures with white icing trim standing side by side and waving, gathered around a small stack of gold coins with a bright gold sparkle.
> 6. An elegant black top hat with a shiny gold band and a sprig of holly, a gold-topped dark walking cane leaning against it, a little snow on the hat brim.

For the agents (English)
- Cutting: `tools/ui` pipeline (`cut_raw.py`, ART_NAMES), rename the owner's file to `icon_sheet_13.png` first; names as in the table, art keys `art_<file name>`. Raw sheet stays an untracked owner file; upload is owner-only (PC entry with the command, like PC-37).
- Wiring needs a follow-up task (proposed id CM2-EVENTART; the backlog planner adds it and the PC entry): `UiTheme.ArtIcons` entries for the four event emblems (header icon chosen by the running event id Advent1..4, row picture by item key), a picture slot in the community pop-up and the VIP toast badge; until the art is ready every screen keeps today's look (tinted icon or no picture). The event header may map `event` to `art_tile_event` (Batch 5) in the meantime.
- Not in this batch (art exists): the snowstorm banner warning and active phase (`art_icon_storm`), Advent doors and Limited tag (Batches 5 and 8), event decor (Batches 9-11), the daily reward button (`art_tile_gamepass`). There is no bus feature in the code.
