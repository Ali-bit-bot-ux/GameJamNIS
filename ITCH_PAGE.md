# Формулы на полях / Margins of Physics — itch.io Store Page

## English Pitch (Copy to itch.io Description)

**Margins of Physics** is a 2.5D pop-up physics puzzle-sandbox built in **Godot 4.7.2** on the open pages of an interactive school notebook. Roll a brass gyro-sphere across wooden rulers, ink tanks, magnets, mirrors, and domino towers — while **editing the laws of physics in real time** right on the red margins!

### Why It Stands Out
- **9 Live Physics Constants (`1`–`9`):** Gravity (`g`), Elasticity (`e`), Friction (`μ`), Hero Mass (`m`), Magnetism (`B`), Fluid Density (`ρ`), Mirror Angle (`θ`), Wind Power (`W`), and Time Scale (`dt`).
- **Break the Rules Literally (Signature Chapters §9–§11):**
  - **Formula Hacker (`[X]`):** Cross out mass (`[X m]`) in $F_g$, swap gravity to depend on velocity ($F_g = v \cdot g$), couple mass to magnetic field ($m = |B|$), or strike friction (`[X μ]`).
  - **3D Paper Fold (`[Tab]`):** Fold the middle chasm of the notebook page accordion-style in 3D, bridging impossible gaps and sending ruby laser beams straight across pages.
  - **Tracing-Paper Ghost (`[T]`):** Record up to 10 seconds of trajectory and mass (`m = 9.0`) onto translucent tracing paper, then loop your heavy ghost double to hold unlatched pressure scales while you slip through lightweight (`m = 1.0`).
  - **Boss Chapter XII — Living 3D Teacher's Red Pen (`§12`, `[E]`):** An animated 3D fountain pen patrols the notebook and dynamically counters physics exploits: switches gravity (`g < 0`) to draw a red ink ceiling, slams a heavy `6.5 kg` exclamation block (`!`) when hero mass exceeds `5.0`, and guards a stealable crimson `[−]` token you can inject via `[E]` to erase its final barrier.
  - **Formula Alchemy (`§13`, Drag-and-Drop Constructor, `[C]`):** Physically drag variable tiles (`m`, `g`, `v`, `B`, `0`, `e`) into live equation slots (`F_g = [_] * [_]`, `p = [_] * v`, `e = [_]`) to invent Zero-G, hyper-bouncy erasers (`e = g -> 0.98`), or gravity-powered impact slams (`p = g * v`).
- **Full Textbook Campaign + Replayability:**
  - **14 Chapters (`§0`–`§13`):** Interactive Prologue (`§0`) through Meta-Physics Chapters (`§9`–`§11`), **Boss Chapter XII (`§12`)**, and **Formula Alchemy (`§13`)**, plus **Hints (`H`)** and **Teacher's Red Pen** margin remarks.
  - **Daily Challenge (`YYYY-MM-DD`):** A deterministic 3-stage obstacle course generated cleanly from today's date.
  - **Free Sandbox («Черновик»):** All 9 formulas unlocked, 13 spawnable physical props, 3 ready-made physics stands, and JSON blueprint save/load.
  - **Gradebook, 14 Ink Stamps & Time Trial:** Top-3 fastest runs per chapter, Gold/Silver/Bronze time ranks, and 14 achievements.
- **Play Anywhere:** Built for **WebAssembly (Desktop & Mobile Touch HUD)**, **Keyboard + Mouse**, **Gamepad**, and **RU / EN** localization with Colorblind vector shapes and Large Font mode.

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

## Русское описание (для itch.io / описания джема)

**«Формулы на полях»** — 2.5D pop-up физическая головоломка-песочница на страницах школьного учебника физики (**Godot 4.7.2**). Управляйте латунным гирошаром и **меняйте 9 законов физики в реальном времени**, пока мир реагирует по-настоящему!

- **14 глав (`§0`–`§13`)**: от интерактивного Пролога (`§0`), гравитации, трения, магнетизма, закона Архимеда, оптики, аэродинамики и хроно-замедления до мета-глав, Босса и конструктора уравнений:
  - **§9 «Взлом Формул» (`[X]`)** — зачёркивайте и подменяйте переменные прямо в формулах.
  - **§10 «Сгиб Страницы» (`[Tab]`)** — складывайте середину листа в 3D гармошкой, смыкая берега и пропуская лазер.
  - **§11 «Калька-Призрак» (`[T]`)** — запишите маршрут с тяжёлой массой для своего полупрозрачного двойника и пройдите через шлюз в коопе с собой.
  - **§12 «Босс: Красная Ручка» (`[E]`)** — живая 3D ручка учителя патрулирует страницу, дорисовывает чернильный потолок против антигравитации, ставит гирю `!` за перегруз и хранит заветный знак `−`, который можно украсть и применить клавишей `E`.
  - **§13 «Алхимия Формул» (`Drag / [C]`)** — перетаскивайте или кликайте фишки (`m`, `g`, `v`, `B`, `0`, `e`) прямо в слоты уравнений $F_g$, $p$ и $e$, переписывая законы природы налету.
- **Задача дня**, **Песочница «Черновик»** (13 объектов и сохранение чертежей), **Красная ручка учителя**, **14 печатей-достижений**, таблица топ-3 рекордов времени, **поддержка геймпада**, **RU / EN** и **тач-управление** в браузере.

---

## itch.io Upload Checklist & Media Pack

1. **Web Build Zip:** Upload `build/margins-of-physics-web-itch.zip` (`~14.1 MB`, clean HTML5 `web_nothreads` package without `*.import` noise).
2. **Embed Settings on itch.io:**
   - Kind of project: `HTML`
   - Viewport dimensions: `1280 x 720` (Desktop & Mobile responsive `canvas_items`/`expand`)
   - Enable `This file will be played in the browser` and `Fullscreen button` + `Mobile friendly`
   - Recommended genre & tags: `Puzzle`, `Physics`, `2.5D`, `Sandbox`, `Godot`, `Educational`, `Book`, `Time-Trial`
3. **Screenshots (`build/itch_media/`):**
   - `cover_menu.png` — 12-chapter textbook cover & Table of Contents (`1280x720`)
   - `ch9_formula_hack.png` — Formula Hacker variable strike + Red Pen + Hint highlight
   - `ch10_paper_fold.png` — 3D Paper Fold closing the gap + ruby laser beam + achievement toast
   - `ch11_tracing_ghost.png` — Co-op with translucent GhostBall on pressure scales
   - `ch12_boss_red_pen.png` — Boss Chapter XII: hovering 3D Teacher's Red Pen counter-drawing red ink ceiling & dropping heavy `!` block
   - `ch13_formula_alchemy.png` — Chapter XIII: Drag-and-Drop Formula Constructor rewriting `e = [g]` with royal-indigo HeroBall glow
   - `journal_achievements.png` — Gradebook & 14 Achievement stamps modal
   - `en_localization.png` — Full English localization of the Table of Contents
   - `mobile_844.png` — Mobile `844x390` adaptive touch HUD running Daily Challenge

