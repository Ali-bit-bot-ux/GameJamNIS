# PROGRESS LOG — «Формулы на полях» (Margins of Physics)

## Текущий статус: Этап 7 — Версия на 1-е место (Шаг 32 выполнен)

- [x] Просмотр референсного видео и настройка 3 субагентов (`asset-modeler`, `game-coder`, `gamedesign-sound-integrator`)
- [x] Проведено интервью и сформулированы `SPEC.md`, `AGENTS.md` и `PLAN.md`
- [x] Утверждение `SPEC.md` и `PLAN.md` пользователем
- [x] Шаг 1: Инициализация Godot 4.7.2 и headless TDD-раннера (26 assertions PASS)
- [x] Шаг 2: TDD-реализация `PhysicsLaws` (116 assertions PASS)
- [x] Шаг 3: PBR-материалы, 3D-префабы ключевых сущностей и `assets/MANIFEST.md` (186 assertions PASS)
- [x] Шаг 4: Игровые сущности (`HeroBall`, разрушаемые блоки, магнетизм, чекпоинты) (104 assertions PASS)
- [x] Шаг 5: Глава I — «§1. Тяготение и Отскок» (33 assertions PASS)
- [x] Шаг 6: Глава II — «§2. Трение и Сокрушительный Импульс» (30 assertions PASS)
- [x] Шаг 7: Глава III — «§3. Магнетизм и Цепная Реакция» (29 assertions PASS)
- [x] Шаг 8: Режим свободной песочницы «Черновик» (177 assertions PASS)
- [x] Шаг 9: Меню-обложка, адаптивный HUD (ПК + тач), векторы сил, итоги и `SaveManager` (107 assertions PASS)
- [x] Шаг 10: Саунд-дизайн (`AudioManager`), VFX/«сочность» и Web-сборка (101 assertions PASS)
- [x] Шаг 11: Живой плейтест в Playwright MCP, полировка и независимое код-ревью + анти-чиз редизайн Глав I–III (**997 passed, 0 failed**)
- [x] Шаг 12: Расширение `PhysicsLaws` ($\rho$ Архимед и $\theta$ Оптика) (393 assertions PASS, итого 1276 PASS)
- [x] Шаг 13: Текстуры и 5 префабов воды/оптики (341 assertions PASS, итого 1397 PASS)
- [x] Шаг 14: Контроллеры `FluidTank`, `BuoyantRaft`, `LaserEmitter`, `OpticMirror`, `PhotoSensorGate` и HUD `[6]`/`[7]` (104 assertions PASS, итого 1501 PASS)
- [x] Шаг 15: Главы IV («Плавучесть») и V («Оптика и Зеркала») (132 assertions PASS, итого 1633 PASS)
- [x] Шаг 16: Глава VI («Контрольная работа»), расширение «Черновика» (11 объектов) и Оглавления (**2077 passed, 0 failed across 9 suite(s)**)
- [x] Шаг 17: Web-сборка, Playwright-проверка Глав IV–VI и независимое ревью (**2079 passed, 0 failed across 9 suite(s)**)
- [x] Шаг 18: Расширение `PhysicsLaws` (`wind_power` и `time_scale`) + документация Этапа 6 (603 assertions PASS, итого 2291 PASS)
- [x] Шаг 19: Декор парты, текстуры и префабы `ThermalVent` / `TimedGate` (446 assertions PASS, итого 2396 PASS)
- [x] Шаг 20: Контроллеры `ThermalVent`, `TimedGate`, VFX воды/лазера, процедурная музыка и HUD `[8]`–`[9]` (103 assertions PASS, итого 2499 PASS)
- [x] Шаг 21: Главы VII («Аэродинамика») и VIII («Масштаб времени») (146 assertions PASS, итого 2645 PASS)
- [x] Шаг 22: «Дневник оценок», 8-главое Меню и стенды/чертежи «Черновика» (**2966 passed, 0 failed across 10 suite(s)**)
- [x] Шаг 23: Кастомный Web-экран загрузки, `README.md` и архив `itch.io` (`margins-of-physics-web-itch.zip`, 13.5 МБ)
- [x] Шаг 24: Плейтест Этапа 6 в Playwright, независимое ревью и слияние в `main` (**2968 passed, 0 failed across 10 suite(s)**)
- [x] Шаг 25: Локализация RU/EN, расширенные Настройки, Подсказки (`H`) и Пролог `§0` (**6152 passed, 0 failed across 12 suite(s)**)
- [x] Шаг 26: «Взломай Формулу» (`Formula Hacker`) + Глава IX (**6576 passed, 0 failed across 13 suite(s)**)
- [x] Шаг 27: «Сгиб Страницы» в 3D (`[Tab]`) + Глава X (**6920 passed, 0 failed across 14 suite(s)**)
- [x] Шаг 28: «Калька-Призрак» (`[T]`) + Глава XI (**7352 passed, 0 failed across 15 suite(s)**)
- [x] Шаг 29: «Красная ручка учителя», 14 достижений, Time Trial и «Задача дня» (**9488 passed, 0 failed across 16 suite(s)**)
- [x] Шаг 30: 3D-перелистывание страниц, виньетка/звуки, геймпад и Меню RU/EN (**10188 passed, 0 failed across 17 suite(s)**)
- [x] Шаг 31: Web-экспорт, медиа для itch.io, `ITCH_PAGE.md` и плейтест Playwright (`0 errors`, `7` скриншотов в `build/itch_media/`)
- [x] Шаг 32: Независимое код-ревью Этапа 7 и исправление замечаний (**10897 passed, 0 failed across 17 suite(s)**)
- [x] Шаг 33: Слияние `feature/stage7-polish-and-depth` в `main` и финальный контроль (**10897 passed, 0 failed across 17 suite(s)**)
- [x] Шаг 34: Живая 3D Красная Ручка Учителя (`TeacherRedPen`) и Босс-Глава XII (`chapter_12.tscn`), ревью-фиксы, Web-экспорт и живая проверка в Playwright (**11428 passed, 0 failed across 18 suite(s)**, `0` console errors)
- [x] Шаг 35: Drag-and-Drop конструктор формул (`FormulaConstructorPanel`) и Глава XIII «§13. Алхимия Формул» (`chapter_13.tscn`), ревью-фиксы, Web-экспорт и Playwright (**12095 passed, 0 failed across 19 suite(s)**, `0` console errors)
- [x] Шаг 36: Оптимизация первого запуска и устранение микрофризов (`fix/perf-and-fast-load`): ленивый синтез 13 SFX и чанковый синтез 4-сек музыки с тригонометрической рекуррентностью в `AudioManager`, снятие цепочек `preload()` в `TracingGhostController`/`GameHUD`/`DailyChallengeController`, кэш стилей `TextbookTheme` + dirty-проверки `FormulaSlot`/`ForceVectorOverlay`, предпрогрев WebGL2-шейдеров в `GameManager`, WebP-сжатие текстур (`0.82`), `exclude_filter` в `export_presets.cfg`, тени `1024px` (`web`) и индикатор МБ-прогресса в `custom_shell.html`. Итоги: `index.pck` `4276.8 KB -> 1199 KB`, `margins-of-physics-web-itch.zip` `14,174,267 -> 11,103,283` байт, headless boot `7033.1 ms -> 5563.3 ms`, холодный старт в Playwright `3622 мс` (`0` errors, `0` warnings).
- [x] Шаг 37: Этап 10 — 3D Digital Game Art полировка (`feature/3d-game-art-polish`): сгенерированы 11 бесшовных normal maps (`assets/textures/normals/*_n.png`, WebP `0.85`), все 11 PBR-материалов усилены нормалями + clearcoat/rim и трипланарным UV (`mat_wood_desk`, `mat_crate_wood`, `mat_steel_metal`), убраны растянутые UV линеек в `chapter_13.tscn`, добавлен `StudioLighting` (3-точечный свет, Filmic tone mapping, bloom/glow, мягкие ортогональные тени `2048`/`1536`, `DeskDustMotes`), детализированы `BookSpread` (латунные уголки, корешковые рёбра, передняя закладка, чернильница, красный карандаш, латунный абажур лампы с тёплой лампой) и `HeroBall` (полюсные крышки + латунные заклёпки), выделены бейджи `§12`/`§13` в `MainMenu`, обновлены скриншоты в `build/itch_media/`. Итоги: **12274 passed, 0 failed across 20 suite(s)**, `index.pck = 1407.2 KB`, Playwright `0` console errors / `0` warnings.

## Решения и заметки
- **Движок:** Godot `4.7.2.stable` (найден в `D:\User\Загрузки\Godot_v4.7.2-stable_win64.exe\`, шаблоны экспорта Web `4.7.2.stable` уже установлены).
- **Формат:** 2.5D Pop-up 3D на раскрытом тёплом учебнике с управлением героем-гирошаром и изменением формул на полях в реальном времени; адаптация под ПК и мобильный браузер.
- **Объём MVP:** Обложка/Оглавление + 3 глубокие главы (Гравитация+Отскок, Трение+Импульс/Разрушение, Магнетизм+Цепная реакция) + песочница «Черновик» + экран итогов и локальные сохранения.
- **Процесс:** 4-этапный пайплайн из референсного видео с разделением ролей между 3 субагентами, TDD на каждом шаге и обязательным живым плейтестом перед сдачей.
- **Полировка Этапа 4 (Playwright MCP):** убраны все tofu-символы встроенного Web-шрифта (`→`, `←`, `↑`, `▾`, `∝`, `★`), усилен контраст клетчатой и разлинованной бумаги + смягчён свет (`light_energy = 0.82`, `ambient = 0.42`), починено авто-определение мобильного экрана `844x390` и авто-сворачивание панели формул.
- **Независимое ревью (`independent-review`):** устранены 2 Critical-бага (полный перезапуск главы через `GameManager.restart_current_chapter()` с восстановлением разрушенных блоков и закрытием `ResultsModal`; утечка осколков при итерации в `DestructibleBlock.clear_all_debris()`) и 3 Warning-замечания (игнор `DEVICE_ID_EMULATION` в песочнице, сброс тач-оси при рестарте/смене главы, проверка `is_finite` вместо `is_nan` в `PhysicsLaws`), на все добавлены регрессионные автотесты.
- **Редизайн баланса и физических пазл-ворот (анти-чиз):** ребалансированы `HeroBall` (`jump_velocity = 5.4`, `move_max_speed = 6.2`, сцепление по `μ`) и `BouncyEraser`, добавлены `HazardStrip` (красная черта), `PressureGate` (латунные весы с заслонкой) и быстрые хоткеи `[1]..[5]` в HUD. Главы I–III перестроены с герметичными потолками/стенами и обязательной сменой законов на каждом участке (**997 passed, 0 failed across 8 suite(s)**, Web-сборка пересобрана и проверена в Playwright с 0 ошибок консоли).
- **Фикс кадрирования камеры и HUD:** увеличена дистанция камеры (`camera_z = 18.6`, `CAMERA_MIN_Y = 4.8`, `CAMERA_MAX_Y = 6.2`) и добавлена моментальная привязка камеры в `_ready()` (нижний край учебника всегда в кадре), высота `MarginCard` автоматически подстраивается под число активных законов, добавлена десктопная подсказка клавиш `ControlsHint`.
- **Этап 5 (Главы IV–VI + Playwright + независимое ревью):** реализованы законы Архимеда (`ρ`) и оптики (`θ`), 5 новых префабов, Главы IV–VI, 11 объектов в «Черновике» и 6-главое Оглавление. Пройдена проверка Web-сборки в Playwright MCP (`1280x720` и `844x390`: 0 консольных ошибок, все глифы `§`, `μ`, `ρ`, `θ`, `α`, `β`, `°` без tofu, скролл 7 формул и вектор `FA` работают); по итогам независимого ревью устранены все 4 Warning-замечания (звук открытия фото-ворот, одностороннее отражение зеркала с регрессионным тестом, ступенька у `PhotoSensorGate2` в Главе V, уточнение `FR-15` в `SPEC.md`), пройдено **2079 passed, 0 failed across 9 suite(s)** и пересобрана релизная Web-версия `build/web/index.html`.
- **Этап 6 (Полное издание — 8 глав, 9 законов, Дневник, сочность и релиз для itch.io):** добавлены декор парты (`DeskPencil`, `DeskCompass`), законы `wind_power` и `time_scale`, `ThermalVent`, `TimedGate`, VFX брызг/искр/ветра, процедурная музыка, Главы VII–VIII, «Дневник оценок» (`5+`/`5`/`4`/`3`, режим «без ошибок»), 13 объектов + 3 стенда + сохранение чертежа в «Черновике», кастомный Web-экран загрузки `custom_shell.html`, `README.md` и архив `build/margins-of-physics-web-itch.zip`. Проверена Web-сборка в Playwright (`1280x720` и `844x390`: 0 консольных ошибок и предупреждений), по итогам независимого ревью (`0` Critical) устранены двойной счётчик `HazardStrip`, дебаунсирован подсчёт переключений ползунка (`350 мс`), добавлен `reset_to_defaults()` в `load_preset()`, стабилизированы проверки заметок в `tests/test_chapters.gd` и очищен ZIP от `*.import`; итого **2968 passed, 0 failed across 10 suite(s)**, выполнено слияние в `main`.
- **Хотфикс кликов HUD и раскладки после релиза Этапа 7:** в `scripts/ui/game_hud.gd` отложен `release_focus()` (`call_deferred("release_focus")`), чтобы `BaseButton` не отменял клики мыши по кнопкам пресетов (`Ядро`, `Лёгкий`, `Анти`, `Мяч` и др.) и кнопкам «Взлома формул»; добавлен `_effective_keycode()` через `physical_keycode` (для работы горячих клавиш на любой раскладке клавиатуры), `_refit_note_banner()` (компактная высота `MarginNoteBanner`), а блок `FormulaHackSection` перенесён наверх `MarginCard`; добавлены `SubViewport`-тесты реальных кликов (**10914 passed, 0 failed across 17 suite(s)**) и живая проверка Web в Playwright (`0` ошибок).
- **Оптимизация производительности (FPS/статтеры):** переведены тени `DirectionalLight3D` (`DeskLamp`) в однокаскадный `SHADOW_ORTHOGONAL` (`2048` desktop / `1024` mobile, filter quality `1`/`0`), убрана перегенерация меша `LaserEmitter` (один кэшированный `BoxMesh` + `scale` и `cast_shadow = OFF`), убраны ежекадровые перерисовки `ForceVectorOverlay` (dirty-чек состояния), в `GameHUD` кэшируются стили секции «Взлома формул» и обновление таймера 1 раз в секунду, в `VFXManager` и `DestructibleBlock` кэшируются градиенты/геометрия осколков без теней и действует лимит активных `CPUParticles3D` (`<= 16`). Все **10914 passed, 0 failed across 17 suite(s)**, пересобраны Web-билд и `build/margins-of-physics-web-itch.zip`.

