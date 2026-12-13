# Формулы на полях / Margins of Physics — itch.io Store Page & Launch Kit

## English Pitch (Copy to itch.io Description)

**Margins of Physics** is a 2.5D pop-up physics puzzle-sandbox built in **Godot 4.7.2** (`GL Compatibility`, `web_nothreads`) on the open pages of an interactive school notebook. Roll a brass gyro-sphere across wooden rulers, ink tanks, magnets, mirrors, and domino towers — while **editing the laws of physics in real time** right on the red margins!

### Why It Stands Out
- **Optional Guided 6-Station Interactive Tutorial (`Tutorial`):** Recommended for first-time players (freely skippable and replayable anytime) covering controls and all 9 physics constants without hazard traps.
- **9 Live Physics Constants (`1`–`9`):** Gravity (`g`), Elasticity (`e`), Friction (`μ`), Hero Mass (`m`), Magnetism (`B`), Fluid Density (`ρ`), Mirror Angle (`θ`), Wind Power (`W`), and Time Scale (`dt`).
- **Break the Rules Literally (Signature Chapters `§9`–`§13`):**
  - **Formula Hacker (`§9`, `[X]`):** Cross out mass (`[X m]`) in gravity, swap to $F_g = v \cdot g$, couple mass to magnetic field ($m = |B|$), or strike friction (`[X μ]`).
  - **3D Paper Fold (`§10`, `[Tab]`):** Fold the middle chasm of the notebook page accordion-style in 3D, bridging impossible gaps and sending ruby laser beams straight across pages.
  - **Tracing-Paper Ghost (`§11`, `[T]`):** Record up to 10 seconds of trajectory and heavy mass onto translucent tracing paper, then co-op with your looping ghost double on unlatched scales.
  - **Boss Chapter XII — Living 3D Teacher's Red Pen (`§12`, `[E]`):** An animated 3D fountain pen patrols the notebook and counters exploits: draws an ink ceiling against anti-gravity (`g < 0`), slams a `6.5 kg` exclamation block (`!`) against heavy mass (`m > 5`), and guards a stealable crimson `[−]` token you trigger with `[E]`.
  - **Formula Alchemy (`§13`, Drag-and-Drop Constructor, `[C]`):** Drag variable tiles (`m`, `g`, `v`, `B`, `0`, `e`) into live equation slots (`F_g = [_] * [_]`, `p = [_] * v`, `e = [_]`) to invent Zero-G, hyper-bouncy erasers (`e = g -> 0.98`), or gravity-powered impact slams (`p = g * v`).
- **Full Campaign + Replayability:**
  - **Interactive Tutorial + 14 Chapters (`§0`–`§13`)** with contextual **Hints (`H`)** and live **Teacher's Red Pen** remarks.
  - **Daily Challenge (`YYYY-MM-DD`)** deterministic 3-stage course & **Free Sandbox («Черновик»)** with 13 props, 3 stands, and JSON blueprint save/load.
  - **Gradebook, 14 Ink Stamps & Time Trial:** Gold/Silver/Bronze time ranks and top-3 speedrun records.
- **Play Anywhere:** Browser **WebAssembly (`web_nothreads` — no SharedArrayBuffer required)**, Keyboard + Mouse, **Gamepad**, adaptive **Mobile Touch HUD**, full **RU / EN** localization, Colorblind markers, and Large Font mode.

### Controls (PC / Mobile / Gamepad)
| Action | Keyboard | Gamepad |
|---|---|---|
| Move | `A` / `D` or `Left` / `Right` | Left Stick / D-Pad |
| Jump | `Space` / `W` / `Up` | `A` (South) |
| Toggle Force Vectors | `V` | `Y` (North) |
| Reset Laws to Normal | `F` | — |
| Contextual Chapter Action (`[X]` / `[Tab]` / `[T]` / `[E]` / `[C]`) | `X` / `Tab` / `T` / `E` / `C` | `X` (West) |
| Cycle Law Preset | `1`–`9` | `LB` / `RB` |
| Hint | `H` | D-Pad Up |
| Restart Chapter | `R` | `Back` / `Select` |
| Return to Table of Contents | `Esc` | `Start` |

---

## Русское описание (для itch.io / защиты джема)

**«Формулы на полях»** — 2.5D pop-up физическая головоломка-песочница на страницах школьного учебника физики (**Godot 4.7.2**, `web_nothreads`). Управляйте латунным гирошаром и **крутите 9 законов физики на красных полях в реальном времени**, пока 3D-мир реагирует по-настоящему!

- **Рекомендуемое интерактивное «Обучение» (необязательное, 6 станций):** можно пройти на первом старте, пропустить в 1 клик или перепройти в любой момент.
- **14 глав (`§0`–`§13`)**: от Пролога (`§0`), гравитации, трения, магнетизма, закона Архимеда, оптики, аэродинамики и масштаба времени до мета-глав:
  - **§9 «Взлом Формул» (`[X]`)** — зачёркивайте и подменяйте переменные прямо в формулах.
  - **§10 «Сгиб Страницы» (`[Tab]`)** — складывайте середину листа в 3D гармошкой, смыкая берега и пропуская лазер.
  - **§11 «Калька-Призрак» (`[T]`)** — запишите маршрут с тяжёлой массой для своего полупрозрачного двойника на нефиксируемых весах.
  - **§12 «Босс: Красная Ручка» (`[E]`)** — живая 3D перьевая ручка учителя контрит читы игрока и охраняет знак `−` для клавиши `E`.
  - **§13 «Алхимия Формул» (`Drag / [C]`)** — перетаскивайте или кликайте фишки (`m`, `g`, `v`, `B`, `0`, `e`) прямо в слоты уравнений $F_g$, $p$ и $e$.
- **Задача дня**, **Песочница «Черновик»** (13 объектов + 3 стенда + JSON-чертежи), **Дневник оценок**, **14 печатей-достижений**, **геймпад**, **RU / EN** и **тач-управление** на телефоне.

---

## itch.io Upload Guide & Theme Palette

### 1. Project & Embed Settings on `itch.io/game/new`
1. **Kind of project:** `HTML`
2. **Upload file:** `build/margins-of-physics-web-itch.zip` (`~11.3 MB`; `index.pck ~1.4 MB`, zero `*.import` files, exported with `web_nothreads` — keep **`SharedArrayBuffer support` OFF / unchecked**).
3. **Viewport dimensions:** `1280 x 720` (Desktop & Mobile responsive `canvas_items` / `expand`).
4. **Frame options:** check **`This file will be played in the browser`**, **`Fullscreen button`**, and **`Mobile friendly`**.
5. **Genre / Tags:** `Puzzle` · `Physics`, `2.5D`, `Sandbox`, `Godot`, `Educational`, `Book`, `Time-Trial`.
6. **Cover Image:** upload `build/itch_media/itch_cover_630x500.png` (`630 × 500`).
7. **Header Banner (Edit Theme):** upload `build/itch_media/itch_banner_960x300.png` (`960 × 300`).

### 2. Recommended itch.io Theme Editor Hex Palette
- **Background (`BG Color`):** `#2B211A` (Warm Mahogany Desk)
- **Page Surface (`BG2 Color`):** `#F7EEDC` (Cream Notebook Parchment)
- **Body Text (`Text Color`):** `#241B15` (Deep Fountain Ink)
- **Links & Highlights (`Link Color`):** `#C94038` (Notebook Margin Crimson)
- **Buttons (`Button Color`):** `#D9A441` (Polished Brass Accent)

### 3. Ready Media Pack (`build/itch_media/`)
- `itch_cover_630x500.png` — Official itch.io store thumbnail (`630 × 500`)
- `itch_banner_960x300.png` — Wide store header banner (`960 × 300`)
- `cover_menu.png` — Redesigned hardcover Table of Contents with Tutorial banner & color-coded chapter cards (`1280 × 720`)
- `en_localization.png` — Full English localization of the Table of Contents (`1280 × 720`)
- `tutorial_stage.png` — 6-station Interactive Tutorial showcasing all 9 physics controls (`1280 × 720`)
- `ch9_formula_hack.png` — Formula Hacker variable strike + Red Pen + Hint highlight
- `ch10_paper_fold.png` — 3D Paper Fold closing the gap + ruby laser beam + achievement stamp
- `ch11_tracing_ghost.png` — Co-op with translucent GhostBall on pressure scales
- `ch12_boss_red_pen.png` — Boss Chapter XII: hovering 3D Teacher's Red Pen + triplanar wood & soft shadows
- `ch13_formula_alchemy.png` — Chapter XIII: Drag-and-Drop Formula Workbench + clean ruler caps
- `journal_achievements.png` — Gradebook & 14 Achievement stamps modal (`1280 × 720`)
- `mobile_844.png` — Mobile `844 × 390` adaptive layout check
