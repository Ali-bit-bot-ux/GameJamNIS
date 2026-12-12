class_name LocalizationScript
extends Node

## Central RU/EN localization autoload synchronized with SaveManager ("language").

signal language_changed(lang: String)

const DEFAULT_LANGUAGE: String = "ru"
const SUPPORTED_LANGUAGES: Array[String] = ["ru", "en"]

const TRANSLATIONS: Dictionary = {
	"ru": {
		"menu.title": "Формулы на полях",
		"menu.subtitle": "Учебник физики, в который играют",
		"menu.sound_on": "Звук: Вкл",
		"menu.sound_off": "Звук: Выкл",
		"menu.music_on": "Музыка: Вкл",
		"menu.music_off": "Музыка: Выкл",
		"menu.vectors_on": "Векторы сил: Вкл",
		"menu.vectors_off": "Векторы сил: Выкл",
		"menu.touch_auto": "Тач-кнопки: Авто",
		"menu.touch_on": "Тач-кнопки: Вкл",
		"menu.touch_off": "Тач-кнопки: Выкл",
		"menu.journal": "Дневник",
		"menu.settings": "Настройки",
		"menu.lang_ru": "Язык: RU",
		"menu.lang_en": "Язык: EN",
		"menu.prologue": "§0. Пролог",
		"menu.prologue_first": "§0. Пролог (начни здесь!)",
		"menu.open": "Открыть",
		"menu.close": "Закрыть",
		"menu.open_chapter": "Открыть параграф",
		"menu.free_exp": "Свободный опыт",
		"menu.solved_stamp": "РЕШЕНО!",
		"menu.best_prefix": "Лучшее",
		"menu.grade_prefix": "Оценка",
		"chapter_0.title": "§0. Как читать поля",
		"chapter_0.desc": "Закон: g  |  Первое знакомство с формулами на полях",
		"chapter_1.title": "§1. Тяготение и Отскок",
		"chapter_1.desc": "Законы: g, e  |  Катапульта, батуты и антигравитация",
		"chapter_2.title": "§2. Трение и Сокрушительный Импульс",
		"chapter_2.desc": "Законы: μ, m  |  Калька, весы-качели и таран стен",
		"chapter_3.title": "§3. Магнетизм и Цепная Реакция",
		"chapter_3.desc": "Законы: B + g, μ, m  |  Мосты, ускоритель и задача со звёздочкой",
		"chapter_4.title": "§4. Плавучесть (Закон Архимеда)",
		"chapter_4.desc": "Законы: ρ, m, g  |  Резервуары воды, плоты и подводные шлюзы",
		"chapter_5.title": "§5. Оптика и Зеркала",
		"chapter_5.desc": "Законы: θ, m, B, g  |  Лазеры, зеркала и фотодатчики",
		"chapter_6.title": "§6. Контрольная работа",
		"chapter_6.desc": "Все 7 законов: g, e, μ, m, B, ρ, θ  |  Финальный экзамен",
		"chapter_7.title": "§7. Аэродинамика и Потоки",
		"chapter_7.desc": "Законы: W, m, g  |  Воздушные потоки и балконы",
		"chapter_8.title": "§8. Масштаб времени",
		"chapter_8.desc": "Законы: dt, g, e, m  |  Хроно-шлюзы и замедление времени",
		"chapter_9.title": "§9. Взлом Формул",
		"chapter_9.desc": "Подмена переменных  |  Зачёркивание массы и трения",
		"chapter_10.title": "§10. Сгиб Страницы",
		"chapter_10.desc": "3D-складка листа  |  Смыкание берегов и прямой лазер",
		"chapter_11.title": "§11. Калька-Призрак",
		"chapter_11.desc": "Двойник-призрак  |  Кооператив на нефиксируемых весах",
		"sandbox.title": "Черновик (Свободная песочница)",
		"sandbox.desc": "Все 9 формул открыты  |  13 объектов и стенды",
		"daily_challenge.title": "Задача дня",
		"daily_challenge.desc": "Ежедневное испытание с фиксированными законами",
		"hud.menu": "Оглавление",
		"hud.vectors_on": "Векторы (V): Вкл",
		"hud.vectors_off": "Векторы (V): Выкл",
		"hud.sound_on": "Звук: Вкл",
		"hud.sound_off": "Звук: Выкл",
		"hud.norm": "Норма (F)",
		"hud.restart": "Заново (R)",
		"hud.formulas_show": "Формулы [+]",
		"hud.formulas_hide": "Формулы [-]",
		"hud.margins_header": "Формулы на полях",
		"hud.hint": "Подсказка (H)",
		"hud.no_hints": "Подсказок нет",
		"hud.controls_hint": "A/D — движение  |  Space — прыжок  |  1-9 — законы  |  H — подсказка  |  F — норма  |  R — заново",
		"hud.oob_toast": "Выход за поля! Возврат к закладке...",
		"hud.touch_jump": "^ Прыжок",
		"hud.fold": "Сгиб (Tab)",
		"hud.unfold": "Развернуть (Tab)",
		"hud.fold_blocked": "Выйди из зоны сгиба!",
		"hud.ghost_record": "Запись [T]",
		"hud.ghost_stop": "Стоп [T]",
		"hud.ghost_clear": "Стереть [T]",
		"hud.ghost_rec_status": "Запись кальки-призрака...",
		"hud.ghost_play_status": "Призрак воспроизводит маршрут",
		"law.gravity.title": "Тяготение (g)",
		"law.elasticity.title": "Упругость (e)",
		"law.friction.title": "Трение (μ)",
		"law.hero_mass.title": "Масса (m)",
		"law.magnetic_field.title": "Магнит (B)",
		"law.fluid_density.title": "Плотность (ρ)",
		"law.mirror_angle.title": "Зеркала (θ)",
		"law.wind_power.title": "Поток (W)",
		"law.time_scale.title": "Время (dt)",
		"preset.anti": "Анти",
		"preset.moon": "Луна",
		"preset.earth": "Земля",
		"preset.ball": "Мяч",
		"preset.dull": "Глухо",
		"preset.ice": "Лёд",
		"preset.sandpaper": "Наждак",
		"preset.light": "Лёгкий",
		"preset.heavy": "Ядро",
		"preset.repel": "Отталк",
		"preset.zero": "0",
		"preset.attract": "Притяж",
		"preset.ether": "Эфир",
		"preset.water": "Вода",
		"preset.mercury": "Ртуть",
		"preset.wind_down": "Вниз -12",
		"preset.wind_up": "Вверх +16",
		"sandbox.pause": "Пауза",
		"sandbox.start": "Старт",
		"sandbox.clear": "Очистить",
		"sandbox.preset": "Стенд",
		"sandbox.save_bp": "Сохр.",
		"sandbox.load_bp": "Загр.",
		"sandbox.item.steel_ball": "Стальной шар",
		"sandbox.item.destructible_block": "Блок",
		"sandbox.item.domino_tile": "Домино",
		"sandbox.item.bouncy_eraser": "Батут",
		"sandbox.item.magnet_coil": "Магнит",
		"sandbox.item.pendulum": "Маятник",
		"sandbox.item.ruler_catapult": "Катапульта",
		"sandbox.item.fluid_tank": "Резервуар",
		"sandbox.item.buoyant_raft": "Плот",
		"sandbox.item.laser_emitter": "Лазер",
		"sandbox.item.optic_mirror": "Зеркало",
		"sandbox.item.thermal_vent": "Поток",
		"sandbox.item.timed_gate": "Шлюз",
		"results.solved": "РЕШЕНО!",
		"results.next_chapter": "Следующая глава",
		"results.to_sandbox": "В «Черновик»",
		"results.replay": "Переиграть",
		"results.menu": "Оглавление",
		"results.time": "Время",
		"results.best_time": "Лучшее время",
		"results.grade": "Оценка",
		"results.switches": "Переключений законов",
		"results.flawless": "БЕЗ ОШИБОК!",
		"journal.title": "Дневник оценок",
		"journal.summary": "Пройдено: %d/%d  |  Звёзды: %d/%d  |  Без ошибок: %d  |  Средняя оценка: %s",
		"journal.grade_fmt": "Оценка: %s",
		"journal.flawless_yes": "Без ошибок",
		"settings.title": "Настройки",
		"settings.music_vol": "Громкость музыки",
		"settings.sfx_vol": "Громкость эффектов",
		"settings.large_font_on": "Крупный шрифт: Вкл",
		"settings.large_font_off": "Крупный шрифт: Выкл",
		"settings.colorblind_on": "Дальтонизм: Вкл",
		"settings.colorblind_off": "Дальтонизм: Выкл",
		"settings.language": "Язык: RU / EN",
		"settings.reset_progress": "Сбросить прогресс",
		"settings.reset_confirm": "Точно сбросить весь прогресс прохождения?",
		"settings.yes": "Да",
		"settings.no": "Нет",
		"chapter_0.note_0": "Высокая ступень! Уменьши тяготение [1] g -> 1.6 («Луна») или включи [1] g = -10.0 («Анти»), чтобы подняться к закладке и флагу.",
		"chapter_0.note_1": "Отлично! Верни земную норму [1] g = 9.8 («Земля») или [F] и катись к финишному флагу.",
		"chapter_0.hint_0": "Нажми [1] или выбери «Луна» (g=1.6) / «Анти» (g=-10.0) в «Формулах на полях» справа.",
		"chapter_0.hint_1": "Нажми «Земля» (g=9.8) или [F], чтобы вернуться на верхнюю полку и коснуться флага.",
		"hack.header": "Взлом формул [X]",
		"hack.mass_in_gravity": "[X m] F_g без массы",
		"hack.gravity_uses_speed": "F_g = v · g",
		"hack.mass_uses_magnet": "m = |B|",
		"hack.friction_mu": "[X μ] Лёд везде",
		"chapter_9.note_0": "Уступ 4.6 м слишком высок для тяжёлого ядра! Поставь [4] m -> 9.0 («Ядро») и нажми [X] «[X m] F_g без массы», чтобы запрыгнуть и пробить блоки и весы!",
		"chapter_9.note_1": "Пропасть 7 м с красной чертой! Включи «F_g = v · g» — при торможении гравитация падает до нуля и шар планирует над чертой к закладке!",
		"chapter_9.note_2": "Финал: включи «m = |B|», «[X μ] Лёд везде» и [5] B = +1.0 («Притяж») — магнит даст массу для блоков/весов и поднимет шар к флагу!",
		"chapter_9.hint_0": "Поставь [4] m = 9.0 («Ядро») и нажми [X] («[X m] F_g без массы»), чтобы запрыгнуть на уступ 4.6 м и пробить блоки.",
		"chapter_9.hint_1": "Нажми кнопку «F_g = v · g» в блоке Взлом формул, прыгни через край и притормози в воздухе.",
		"chapter_9.hint_2": "Включи «m = |B|», «[X μ] Лёд везде» и [5] B = +1.0 («Притяж»), чтобы пробить стену, нажать весы и подняться к флагу.",
		"chapter_10.note_0": "Пропасть и высокая перегородка в центре! Нажми [Tab] («Сгиб»), чтобы сложить центр листа гармошкой и сомкнуть берега.",
		"chapter_10.note_1": "Теперь рубиновый лазер бьёт прямо в зеркало! Настрой [7] θ -> +35°, чтобы отразить луч в фотодатчик и открыть ворота.",
		"chapter_10.note_2": "Ворота открыты! Перепрыгни зеркало или катись дальше к финишному флагу.",
		"chapter_10.hint_0": "Отойди на левый берег (или правый) за красную границу и нажми [Tab] или кнопку «Сгиб (Tab)».",
		"chapter_10.hint_1": "Сложи страницу [Tab] и выставь [7] θ = +35°, чтобы луч попал в датчик над дверью.",
		"chapter_10.hint_2": "Пройди под открытой дверью фотодатчика к флагу цели!",
		"chapter_11.note_0": "Нефиксируемые весы! Сделай шар тяжёлым [4] m -> 9.0, встань на весы и нажми [T], чтобы записать Кальку-Призрака.",
		"chapter_11.note_1": "Нажми [T] ещё раз: призрак останется на весах с массой 9.0! Облегчи свой шар [4] m -> 1.0 и катись через ворота.",
		"chapter_11.note_2": "Батут у правой полки! Настрой упругость [2] e -> 0.90 и подпрыгни на ластике к финишному флагу.",
		"chapter_11.hint_0": "Поставь [4] m = 9.0 («Ядро»), встань на весы слева от ворот и нажми [T] или кнопку «Запись [T]».",
		"chapter_11.hint_1": "Нажми [T] («Стоп [T]»), чтобы призрак остался держать весы, затем поставь [4] m = 0.75 («Лёгкий») и пройди в ворота.",
		"chapter_11.hint_2": "Поставь [2] e = 0.90 («Мяч») и прыгни на батут-ластик перед высокой полкой с флагом.",
		"menu.daily_challenge": "Задача дня",
		"daily.title": "Задача дня",
		"daily.subtitle": "Ежедневная полоса испытаний (%s)",
		"journal.tab_grades": "Оценки",
		"journal.tab_achievements": "Достижения (%d/14)",
		"journal.unlocked_ratio": "Открыто печатей: %d / %d",
		"journal.ach_unlocked": "ПОЛУЧЕНО",
		"journal.ach_locked": "Закрыто",
		"hud.achievement_unlocked": "Печать получена: %s",
		"hud.time_rank_gold": "Ранг времени: ЗОЛОТО",
		"hud.time_rank_silver": "Ранг времени: СЕРЕБРО",
		"hud.time_rank_bronze": "Ранг времени: БРОНЗА",
		"hud.top_times": "Топ-3 времени",
		"pen.fall_oob": "[!] Красной ручкой: выход за поля! Проверь опору.",
		"pen.antigrav": "[!] Красной ручкой: вверх ногами? Смелый ход с g < 0!",
		"pen.heavy_mass": "[!] Красной ручкой: 8+ кг! Парта трещит по швам.",
		"pen.fast_chrono": "[!] Красной ручкой: куда так спешим при dt >= 1.5x?",
		"pen.formula_hack": "[X] Красной ручкой: переписывать учебник запрещено! (Но круто)",
		"pen.paper_fold": "[!] Красной ручкой: загнутый угол страницы - это чистый фокус!",
		"pen.ghost_play": "[!] Красной ручкой: списывать у собственной кальки-призрака?",
		"pen.gold_finish": "[5+] Красной ручкой: блестящий золотой зачёт!",
		"ach.first_step.title": "Первый шаг",
		"ach.first_step.desc": "Пройти любую главу учебника",
		"ach.gravity_tamer.title": "Укротитель тяготения",
		"ach.gravity_tamer.desc": "Включить антигравитацию (g < 0) или пройти §1",
		"ach.brick_breaker.title": "Крушитель стен",
		"ach.brick_breaker.desc": "Пройти §2 «Трение и Сокрушительный Импульс»",
		"ach.magician.title": "Мастер магнетизма",
		"ach.magician.desc": "Пройти §3 «Магнетизм и Цепная Реакция»",
		"ach.buoyancy_master.title": "Ученик Архимеда",
		"ach.buoyancy_master.desc": "Пройти §4 «Плавучесть (Закон Архимеда)»",
		"ach.optic_surgeon.title": "Оптик-снайпер",
		"ach.optic_surgeon.desc": "Пройти §5 «Оптика и Зеркала»",
		"ach.wind_rider.title": "Повелитель ветра",
		"ach.wind_rider.desc": "Пройти §6 или §7 «Аэродинамика и Потоки»",
		"ach.exam_ace.title": "Хроно-отличник",
		"ach.exam_ace.desc": "Пройти §8 «Масштаб времени»",
		"ach.formula_hacker.title": "Взломщик формул",
		"ach.formula_hacker.desc": "Взломать формулу или пройти §9 «Взлом Формул»",
		"ach.origami_master.title": "Мастер оригами",
		"ach.origami_master.desc": "Сложить страницу или пройти §10 «Сгиб Страницы»",
		"ach.ghost_duo.title": "Дуэт с призраком",
		"ach.ghost_duo.desc": "Запустить кальку-призрака или пройти §11",
		"ach.gold_speedrunner.title": "Золотой спринтер",
		"ach.gold_speedrunner.desc": "Получить золотой ранг времени в любой главе",
		"ach.honors_student.title": "Отличник [5+]",
		"ach.honors_student.desc": "Получить 5+ (3 звезды без ошибок) в 3+ главах",
		"ach.professor_margins.title": "Профессор полей",
		"ach.professor_margins.desc": "Пройти все 12 глав учебника (§0-§11)",
		"unit.n": "Н",
		"unit.mps": "м/с",
		"unit.mps2": "м/с²",
		"unit.kg": "кг",
		"unit.kgmps": "кг*м/с",
		"unit.tesla": "Тл",
		"unit.density": "т/м³",
		"formula.off": "выкл",
		"formula.attract": "притяжение",
		"formula.repel": "отталкивание",
		"formula.mirror_turn": "поворот зеркал",
		"formula.fric_sym": "F_тр",
		"formula.dt_label": "dt",
		"vector.friction": "Fтр",
	},
	"en": {
		"menu.title": "Margins of Physics",
		"menu.subtitle": "A physics textbook you can play",
		"menu.sound_on": "Sound: On",
		"menu.sound_off": "Sound: Off",
		"menu.music_on": "Music: On",
		"menu.music_off": "Music: Off",
		"menu.vectors_on": "Force Vectors: On",
		"menu.vectors_off": "Force Vectors: Off",
		"menu.touch_auto": "Touch Pad: Auto",
		"menu.touch_on": "Touch Pad: On",
		"menu.touch_off": "Touch Pad: Off",
		"menu.journal": "Gradebook",
		"menu.settings": "Settings",
		"menu.lang_ru": "Lang: RU",
		"menu.lang_en": "Lang: EN",
		"menu.prologue": "§0. Prologue",
		"menu.prologue_first": "§0. Prologue (Start Here!)",
		"menu.open": "Open",
		"menu.close": "Close",
		"menu.open_chapter": "Open chapter",
		"menu.free_exp": "Free experiment",
		"menu.solved_stamp": "SOLVED!",
		"menu.best_prefix": "Best",
		"menu.grade_prefix": "Grade",
		"chapter_0.title": "§0. How to Read the Margins",
		"chapter_0.desc": "Law: g  |  First steps with live margin formulas",
		"chapter_1.title": "§1. Gravity and Bounce",
		"chapter_1.desc": "Laws: g, e  |  Catapult, erasers, and anti-gravity",
		"chapter_2.title": "§2. Friction and Crushing Momentum",
		"chapter_2.desc": "Laws: μ, m  |  Ice paper, balance scales, and wall ram",
		"chapter_3.title": "§3. Magnetism and Chain Reaction",
		"chapter_3.desc": "Laws: B + g, μ, m  |  Bridges, railgun, and bonus tower",
		"chapter_4.title": "§4. Buoyancy (Archimedes)",
		"chapter_4.desc": "Laws: ρ, m, g  |  Ink tanks, wooden rafts, and underwater gates",
		"chapter_5.title": "§5. Optics and Mirrors",
		"chapter_5.desc": "Laws: θ, m, B, g  |  Lasers, rotating mirrors, and sensors",
		"chapter_6.title": "§6. Final Exam",
		"chapter_6.desc": "All 7 laws: g, e, μ, m, B, ρ, θ  |  Comprehensive test",
		"chapter_7.title": "§7. Aerodynamics and Streams",
		"chapter_7.desc": "Laws: W, m, g  |  Updrafts and high balconies",
		"chapter_8.title": "§8. Time Scale",
		"chapter_8.desc": "Laws: dt, g, e, m  |  Chrono gates and time dilation",
		"chapter_9.title": "§9. Formula Hacker",
		"chapter_9.desc": "Variable substitution  |  Strike out mass and friction",
		"chapter_10.title": "§10. Page Fold",
		"chapter_10.desc": "3D page crease  |  Bridge chasms and pass lasers directly",
		"chapter_11.title": "§11. Tracing Ghost",
		"chapter_11.desc": "Ghost double  |  Co-op on unlatched pressure scales",
		"sandbox.title": "Draft Sheet (Free Sandbox)",
		"sandbox.desc": "All 9 formulas unlocked  |  13 props and test stands",
		"daily_challenge.title": "Daily Challenge",
		"daily_challenge.desc": "Daily deterministic puzzle with fixed laws",
		"hud.menu": "Contents",
		"hud.vectors_on": "Vectors (V): On",
		"hud.vectors_off": "Vectors (V): Off",
		"hud.sound_on": "Sound: On",
		"hud.sound_off": "Sound: Off",
		"hud.norm": "Reset (F)",
		"hud.restart": "Restart (R)",
		"hud.formulas_show": "Formulas [+]",
		"hud.formulas_hide": "Formulas [-]",
		"hud.margins_header": "Margins of Physics",
		"hud.hint": "Hint (H)",
		"hud.no_hints": "No hints available",
		"hud.controls_hint": "A/D - move  |  Space - jump  |  1-9 - laws  |  H - hint  |  F - reset  |  R - restart",
		"hud.oob_toast": "Out of bounds! Returning to bookmark...",
		"hud.touch_jump": "^ Jump",
		"hud.fold": "Fold (Tab)",
		"hud.unfold": "Unfold (Tab)",
		"hud.fold_blocked": "Step clear of the fold!",
		"hud.ghost_record": "Record [T]",
		"hud.ghost_stop": "Stop [T]",
		"hud.ghost_clear": "Clear [T]",
		"hud.ghost_rec_status": "Recording tracing ghost...",
		"hud.ghost_play_status": "Ghost replaying path",
		"law.gravity.title": "Gravity (g)",
		"law.elasticity.title": "Elasticity (e)",
		"law.friction.title": "Friction (μ)",
		"law.hero_mass.title": "Mass (m)",
		"law.magnetic_field.title": "Magnet (B)",
		"law.fluid_density.title": "Density (ρ)",
		"law.mirror_angle.title": "Mirrors (θ)",
		"law.wind_power.title": "Airflow (W)",
		"law.time_scale.title": "Time Scale (dt)",
		"preset.anti": "Anti",
		"preset.moon": "Moon",
		"preset.earth": "Earth",
		"preset.ball": "Bouncy",
		"preset.dull": "Dead",
		"preset.ice": "Ice",
		"preset.sandpaper": "Grit",
		"preset.light": "Light",
		"preset.heavy": "Heavy",
		"preset.repel": "Repel",
		"preset.zero": "0",
		"preset.attract": "Attract",
		"preset.ether": "Ether",
		"preset.water": "Water",
		"preset.mercury": "Mercury",
		"preset.wind_down": "Down -12",
		"preset.wind_up": "Up +16",
		"sandbox.pause": "Pause",
		"sandbox.start": "Start",
		"sandbox.clear": "Clear",
		"sandbox.preset": "Stand",
		"sandbox.save_bp": "Save",
		"sandbox.load_bp": "Load",
		"sandbox.item.steel_ball": "Steel Ball",
		"sandbox.item.destructible_block": "Block",
		"sandbox.item.domino_tile": "Domino",
		"sandbox.item.bouncy_eraser": "Eraser",
		"sandbox.item.magnet_coil": "Magnet",
		"sandbox.item.pendulum": "Pendulum",
		"sandbox.item.ruler_catapult": "Catapult",
		"sandbox.item.fluid_tank": "Fluid Tank",
		"sandbox.item.buoyant_raft": "Raft",
		"sandbox.item.laser_emitter": "Laser",
		"sandbox.item.optic_mirror": "Mirror",
		"sandbox.item.thermal_vent": "Air Vent",
		"sandbox.item.timed_gate": "Gate",
		"results.solved": "SOLVED!",
		"results.next_chapter": "Next Chapter",
		"results.to_sandbox": "To Sandbox",
		"results.replay": "Replay",
		"results.menu": "Contents",
		"results.time": "Time",
		"results.best_time": "Best Time",
		"results.grade": "Grade",
		"results.switches": "Law switches",
		"results.flawless": "FLAWLESS!",
		"journal.title": "Gradebook",
		"journal.summary": "Cleared: %d/%d  |  Stars: %d/%d  |  Flawless: %d  |  Average Grade: %s",
		"journal.grade_fmt": "Grade: %s",
		"journal.flawless_yes": "Flawless",
		"settings.title": "Settings",
		"settings.music_vol": "Music Volume",
		"settings.sfx_vol": "SFX Volume",
		"settings.large_font_on": "Large Font: On",
		"settings.large_font_off": "Large Font: Off",
		"settings.colorblind_on": "Colorblind Mode: On",
		"settings.colorblind_off": "Colorblind Mode: Off",
		"settings.language": "Language: EN / RU",
		"settings.reset_progress": "Reset Progress",
		"settings.reset_confirm": "Reset all chapter progress?",
		"settings.yes": "Yes",
		"settings.no": "No",
		"chapter_0.note_0": "High ledge ahead! Lower gravity [1] g -> 1.6 (Moon) or flip [1] g = -10.0 (Anti) to reach the bookmark and flag.",
		"chapter_0.note_1": "Great! Restore Earth gravity [1] g = 9.8 (Earth) or press [F] and roll to the finish flag.",
		"chapter_0.hint_0": "Press [1] or choose Moon (g=1.6) / Anti (g=-10.0) in the Margins panel on the right.",
		"chapter_0.hint_1": "Choose Earth (g=9.8) or press [F] to drop onto the upper shelf and touch the flag.",
		"hack.header": "Formula Hack [X]",
		"hack.mass_in_gravity": "[X m] F_g ignores mass",
		"hack.gravity_uses_speed": "F_g = v · g",
		"hack.mass_uses_magnet": "m = |B|",
		"hack.friction_mu": "[X μ] Zero friction",
		"chapter_9.note_0": "The 4.6m ledge is too high for a heavy core! Set [4] m -> 9.0 (Heavy) and strike [X] '[X m] F_g ignores mass' to leap up and smash the blocks and scale!",
		"chapter_9.note_1": "7m red-line chasm! Enable 'F_g = v · g' — slowing down drops gravity toward zero so you can glide across to the bookmark!",
		"chapter_9.note_2": "Finale: enable 'm = |B|', '[X μ] Zero friction', and [5] B = +1.0 (Attract) so the magnet supplies mass for the blocks/scale and lifts you to the flag!",
		"chapter_9.hint_0": "Set [4] m = 9.0 (Heavy) and press [X] ('[X m] F_g ignores mass') to leap onto the 4.6m ledge and break the crates.",
		"chapter_9.hint_1": "Click 'F_g = v · g' in Formula Hack, jump off the ledge, and slow down mid-air to hover across.",
		"chapter_9.hint_2": "Enable 'm = |B|', '[X μ] Zero friction', and [5] B = +1.0 (Attract) to smash the wall, press the scale, and lift up to the flag.",
		"chapter_10.note_0": "A red chasm and divider wall block the middle! Press [Tab] (Fold) to crease the center strip and join both pages.",
		"chapter_10.note_1": "The ruby laser now reaches the mirror! Set [7] θ -> +35° to bounce the beam into the photo sensor and open the gate.",
		"chapter_10.note_2": "The gate is open! Hop past the mirror and roll straight to the finish flag.",
		"chapter_10.hint_0": "Roll clear of the central fold zone and press [Tab] or click 'Fold (Tab)'.",
		"chapter_10.hint_1": "Fold the page with [Tab] and set [7] θ = +35° so the reflected beam hits the sensor lens.",
		"chapter_10.hint_2": "Roll beneath the raised gate to reach the goal flag!",
		"chapter_11.note_0": "Unlatched scale ahead! Set [4] m -> 9.0, stand on the scale, and press [T] to record your Tracing Ghost.",
		"chapter_11.note_1": "Press [T] again: your ghost holds the scale at m = 9.0! Drop your mass [4] m -> 1.0 and roll through the open gate.",
		"chapter_11.note_2": "Eraser pad before the high shelf! Raise elasticity [2] e -> 0.90 and bounce up to the finish flag.",
		"chapter_11.hint_0": "Set [4] m = 9.0 (Heavy), stand on the scale before the gate, and press [T] or click 'Record [T]'.",
		"chapter_11.hint_1": "Press [T] ('Stop [T]') so the ghost holds the scale down, then switch [4] m = 0.75 (Light) and roll through.",
		"chapter_11.hint_2": "Set [2] e = 0.90 (Bouncy) and bounce off the eraser pad onto the high goal shelf.",
		"menu.daily_challenge": "Daily Challenge",
		"daily.title": "Daily Challenge",
		"daily.subtitle": "Daily trial course (%s)",
		"journal.tab_grades": "Grades",
		"journal.tab_achievements": "Achievements (%d/14)",
		"journal.unlocked_ratio": "Stamps unlocked: %d / %d",
		"journal.ach_unlocked": "UNLOCKED",
		"journal.ach_locked": "Locked",
		"hud.achievement_unlocked": "Stamp unlocked: %s",
		"hud.time_rank_gold": "Time Rank: GOLD",
		"hud.time_rank_silver": "Time Rank: SILVER",
		"hud.time_rank_bronze": "Time Rank: BRONZE",
		"hud.top_times": "Top-3 Times",
		"pen.fall_oob": "[!] Red Pen: out of bounds! Watch your footing.",
		"pen.antigrav": "[!] Red Pen: upside down? Bold move with g < 0!",
		"pen.heavy_mass": "[!] Red Pen: 8+ kg! The desk is groaning.",
		"pen.fast_chrono": "[!] Red Pen: why the rush at dt >= 1.5x?",
		"pen.formula_hack": "[X] Red Pen: rewriting the textbook is forbidden! (Nice)",
		"pen.paper_fold": "[!] Red Pen: folding the page corner is pure wizardry!",
		"pen.ghost_play": "[!] Red Pen: copying off your own tracing ghost?",
		"pen.gold_finish": "[5+] Red Pen: brilliant gold-rank finish!",
		"ach.first_step.title": "First Step",
		"ach.first_step.desc": "Complete any textbook chapter",
		"ach.gravity_tamer.title": "Gravity Tamer",
		"ach.gravity_tamer.desc": "Enable anti-gravity (g < 0) or clear §1",
		"ach.brick_breaker.title": "Brick Breaker",
		"ach.brick_breaker.desc": "Clear §2 Friction and Crushing Momentum",
		"ach.magician.title": "Magnet Master",
		"ach.magician.desc": "Clear §3 Magnetism and Chain Reaction",
		"ach.buoyancy_master.title": "Buoyancy Master",
		"ach.buoyancy_master.desc": "Clear §4 Buoyancy (Archimedes)",
		"ach.optic_surgeon.title": "Optic Surgeon",
		"ach.optic_surgeon.desc": "Clear §5 Optics and Mirrors",
		"ach.wind_rider.title": "Wind Rider",
		"ach.wind_rider.desc": "Clear §6 Final Exam or §7 Aerodynamics",
		"ach.exam_ace.title": "Chrono Ace",
		"ach.exam_ace.desc": "Clear §8 Time Scale",
		"ach.formula_hacker.title": "Formula Hacker",
		"ach.formula_hacker.desc": "Hack a formula or clear §9 Formula Hacker",
		"ach.origami_master.title": "Origami Master",
		"ach.origami_master.desc": "Fold the page or clear §10 Page Fold",
		"ach.ghost_duo.title": "Ghost Duo",
		"ach.ghost_duo.desc": "Play a tracing ghost or clear §11",
		"ach.gold_speedrunner.title": "Gold Speedrunner",
		"ach.gold_speedrunner.desc": "Earn a Gold time trial rank in any chapter",
		"ach.honors_student.title": "Honors Student [5+]",
		"ach.honors_student.desc": "Earn 5+ (3 stars flawless) in 3+ chapters",
		"ach.professor_margins.title": "Professor of Margins",
		"ach.professor_margins.desc": "Complete all 12 textbook chapters (§0-§11)",
		"unit.n": "N",
		"unit.mps": "m/s",
		"unit.mps2": "m/s²",
		"unit.kg": "kg",
		"unit.kgmps": "kg*m/s",
		"unit.tesla": "T",
		"unit.density": "t/m³",
		"formula.off": "off",
		"formula.attract": "attract",
		"formula.repel": "repel",
		"formula.mirror_turn": "mirror angle",
		"formula.fric_sym": "F_f",
		"formula.dt_label": "dt",
		"vector.friction": "Ff",
	},
}

var _language: String = DEFAULT_LANGUAGE
var _syncing_save: bool = false


func _ready() -> void:
	_connect_save_manager()
	_sync_from_save_manager()


func _exit_tree() -> void:
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_signal("settings_changed"):
		if save_mgr.is_connected("settings_changed", _on_save_settings_changed):
			save_mgr.disconnect("settings_changed", _on_save_settings_changed)


## Sets active language ("ru" or "en"), syncs to SaveManager, and emits language_changed.
func set_language(lang: String) -> void:
	var normalized: String = lang.strip_edges().to_lower()
	if not SUPPORTED_LANGUAGES.has(normalized):
		return
	var changed: bool = _language != normalized
	_language = normalized
	_push_language_to_save(_language)
	if changed:
		language_changed.emit(_language)


## Returns current active language code ("ru" or "en").
func get_language() -> String:
	return _language


## Returns localized string for key in active language, or fallback/key if missing.
func tr_key(key: String, fallback: String = "") -> String:
	var active_dict: Dictionary = TRANSLATIONS.get(_language, {}) as Dictionary
	if active_dict.has(key):
		return str(active_dict[key])
	var ru_dict: Dictionary = TRANSLATIONS.get(DEFAULT_LANGUAGE, {}) as Dictionary
	if ru_dict.has(key):
		return str(ru_dict[key])
	return fallback if not fallback.is_empty() else key


## Returns true if key exists in the active language dictionary.
func has_key(key: String) -> bool:
	var active_dict: Dictionary = TRANSLATIONS.get(_language, {}) as Dictionary
	return active_dict.has(key)


## Returns all translation keys available in the active language dictionary.
func get_all_keys() -> PackedStringArray:
	var active_dict: Dictionary = TRANSLATIONS.get(_language, {}) as Dictionary
	var keys := PackedStringArray()
	for k: Variant in active_dict.keys():
		keys.append(str(k))
	return keys


func _connect_save_manager() -> void:
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_signal("settings_changed"):
		if not save_mgr.is_connected("settings_changed", _on_save_settings_changed):
			save_mgr.connect("settings_changed", _on_save_settings_changed)


func _sync_from_save_manager() -> void:
	var save_mgr: Node = _get_save_manager()
	if save_mgr == null or not save_mgr.has_method("get_setting"):
		return
	var saved_lang: String = str(save_mgr.call("get_setting", "language", DEFAULT_LANGUAGE)).strip_edges().to_lower()
	if SUPPORTED_LANGUAGES.has(saved_lang):
		_language = saved_lang


func _push_language_to_save(lang: String) -> void:
	if _syncing_save:
		return
	var save_mgr: Node = _get_save_manager()
	if save_mgr == null or not save_mgr.has_method("set_setting"):
		return
	var existing: String = str(save_mgr.call("get_setting", "language", DEFAULT_LANGUAGE)).strip_edges().to_lower()
	if existing == lang:
		return
	_syncing_save = true
	save_mgr.call("set_setting", "language", lang)
	_syncing_save = false


func _on_save_settings_changed(key: String, value: Variant) -> void:
	if _syncing_save or key != "language":
		return
	var normalized: String = str(value).strip_edges().to_lower()
	if not SUPPORTED_LANGUAGES.has(normalized):
		return
	if _language != normalized:
		_language = normalized
		language_changed.emit(_language)


func _get_save_manager() -> Node:
	if not is_inside_tree() or get_tree() == null:
		return null
	return get_tree().root.get_node_or_null("SaveManager")
