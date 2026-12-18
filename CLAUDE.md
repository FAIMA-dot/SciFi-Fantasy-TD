@AGENTS.md

## Окружение на этой машине (Windows)

- Godot 4.8 stable: `C:\Users\strat\Downloads\Godot_v4.8-stable_win64.exe` (в PATH его нет).
- Проверки запускать из корня проекта:
  ```powershell
  $g='C:\Users\strat\Downloads\Godot_v4.8-stable_win64.exe'
  & $g --headless --import
  & $g --headless -s test.gd   # и остальные *_test.gd / check.gd из README.md
  ```
  Быстрые тесты идут секунды, `viaduct_test.gd` около минуты. `solo_test.gd` (~3 мин) и `switch_test.gd` (~5 мин) долгие, это проверки баланса.
- Читай журнал на `ERROR` даже при коде выхода 0.
- Исходники перенесены из ChatGPT Codex (облако) 18.12.2026, версия 0.7.0.
- Решение автора (0.9.0): не менять характеристики врагов (здоровье, скорость и т.п.) без игрового оправдания. Сложность поднимать числом врагов, составом волн, новыми врагами или механиками, которые видны и понятны игроку.
- Баланс новой главы подбирать пробником `chapter_probe_test.gd` (см. README), сравнивая с главой того же уровня.
- Сборка без шаблонов экспорта: `--export-pack "Windows" <путь>/FirstRift.pck` и рядом `FirstRift.exe` из прошлой сборки той же версии Godot. Сборки кладём в `C:\Users\strat\Projects\builds`.
