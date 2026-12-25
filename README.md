# Deep Drill

Офлайн 2D-копалка на **Godot 4.3-stable** (GDScript), портрет 1080×1920, `gl_compatibility`, Android arm64-v8a. Без сети, рекламы, энергии и гироскопа. Сохранение — `user://save.json` с fallback при битом файле.

## Скачать APK

Последний APK: [deep-drill-2.0.0.apk](https://github.com/omEZZka/deep-drill/releases/download/v2.0.0/deep-drill-2.0.0.apk) (debug-подпись).

## Игровой цикл

- **Шахта:** чанки 16×16 тайлов по 64×64 px с процедурными `ImageTexture` (шум, фаска, трещины), 4 биома по глубине с множителем прочности, 8 видов руды, сундуки с редкой рудой и монетами, выпадающие предметы с притяжением магнитом.
- **Бурение:** `CharacterBody2D`, расход прочности, криты и доп. дроп от аффиксов, частицы и всплывающий текст, тряска камеры.
- **Ковка:** 4 чертежа с масками сеток; тетрис-формы руды поворачиваются на 90°, проверяются на выход за маску и коллизии; итоговые статы и ролл 1–3 аффиксов из 8.
- **База:** продажа руды, покупка чертежей, ремонт бура, апгрейд рюкзака, выбор/ковка буров, телепорт из шахты.
- **Управление:** только экранные кнопки (D-pad, «БУР», «ТЕЛЕПОРТ НА БАЗУ»), hit-area 132×132 px.

## Модули

`core/` (EventBus, DataDB, SaveManager, GameState) · `data/` (4 JSON) · `world/` · `player/` · `crafting/` · `economy/` · `input/` · `ui/` · `scenes/main`.

## Сборка и тест

Версия зафиксирована: Godot 4.3-stable в `project.godot`, `export_presets.cfg` и `.github/workflows/build-apk.yml`. Workflow прогоняет smoke-тест и собирает APK.

Локально: `godot --headless --path . res://tests/smoke.tscn`.
