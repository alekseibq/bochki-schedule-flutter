# ПО Расписание Бочки

Локальное desktop-приложение на Flutter для ручного составления расписания multi-day тренинга.

На текущем этапе репозиторий готовит baseline под desktop-first приложение для `macOS` и `Windows`.
`Linux` используется как вспомогательная среда разработки и CI.

## Почему Flutter

Вариант `Electron + Vue3` был отменен после проблем с запуском на `macOS`.
Текущий проект строится на Flutter как на более предсказуемом desktop stack для поставки пользователю на Mac.

## Структура монорепо

```text
.
├── melos.yaml
├── packages
│   ├── bochki_schedule_app
│   ├── bochki_schedule_domain
│   └── bochki_schedule_infra
└── .github
```

Пакеты:

- `bochki_schedule_app` - будущий desktop application shell.
- `bochki_schedule_domain` - доменные модели и правила.
- `bochki_schedule_infra` - файловая и системная инфраструктура.

Архитектурные решения фиксируются в [`docs/adr`](docs/adr).
Целевая схема создания, повторного открытия и закрытия desktop-окон описана в
[`docs/desktop-window-lifecycle.md`](docs/desktop-window-lifecycle.md).

## Текущая архитектура

Сейчас редактирование справочника `Участники` уже разложено по явным слоям и используется в коде.
Рефакторинг выполнен в рамках issue [`#17`](https://github.com/alekseibq/bochki-schedule-flutter/issues/17) и опирается на ADR про layered architecture и local JSON storage:

- [`docs/adr/0003-use-layered-lasagna-architecture.md`](docs/adr/0003-use-layered-lasagna-architecture.md)
- [`docs/adr/0004-store-project-data-as-local-json.md`](docs/adr/0004-store-project-data-as-local-json.md)

Цепочка сейчас такая:

```text
UI
  -> ParticipantsDirectoryDialog
  -> ParticipantsDirectoryUseCase
  -> ProjectDocumentRepository
  -> JsonProjectDocumentRepository
  -> project.json
```

В терминах слоёв:

```text
Presentation -> Application -> Domain Port -> Infrastructure -> File
```

Роли на текущий момент:

- `BochkiShell` загружает `ProjectDocument` и открывает диалог участников.
- `ParticipantsDirectoryDialog` отвечает только за presentation-state.
- `ParticipantsDirectoryUseCase` содержит бизнес-логику участников.
- `ProjectDocumentRepository` определяет контракт загрузки и сохранения документа.
- `JsonProjectDocumentRepository` пишет локальный JSON атомарно через `AtomicFileWriter`.

## Статистика процедур

В отчёте «Статистика процедур» флажок «Скрыть пустые» убирает столбцы,
в которых у всех выбранных людей нули за выбранный период в текущем режиме.
Если скрыты все процедуры, остаются имена и «Итого» с нулями.
Столбец «Итого» суммирует только виды процедур, включённые в окне
«Настроить Итого»; исключённые столбцы отображаются более бледным цветом.
Новые виды процедур по умолчанию учитываются в итоге.

Перед созданием отчёта «Статистика по сопровождениям» можно настроить
для каждого вида процедуры отдельный учёт участия и сопровождения.
Групповые назначения одного ведущего в одно время объединяются в отчёте.
В DOCX сначала идут таблицы участников, затем таблицы сопровождающих.
Каждая таблица охватывает до четырёх дней и начинается с новой страницы.
Если для роли нет людей, её таблицы пропускаются.

## Создание дня на основе расписания

Откройте «Дни» и нажмите «Создать». По умолчанию новый день
создаётся с пустым расписанием. Чтобы скопировать назначения, выберите
«На основе дня», укажите исходный день в списке и нажмите «Создать».

Если в расписании есть конфликты, приложение покажет время и причину каждой
проблемы. «Создать всё равно» перенесёт назначения со всеми пропусками
и конфликтами. «Отмена» вернёт к заполненной форме. Если исходный день
пуст, приложение отдельно попросит подтвердить создание пустого дня.

Расписания независимы. Можно открыть «Перестановки» для нового дня
и поменять участников, сохранив исходное расписание.

## Перестановки в рамках дня

В списке дней кнопка «Перестановки» открывает таблицы участников и тренеров
для выбранного дня. Двойной щелчок по строке позволяет обменять её значение
«Новый» со значением другой строки; кнопка «Сместить всех» сдвигает значения
по кругу. Обе таблицы сохраняются одновременно. Клиенты с семинарной ролью
участника заменяются во всех видах процедур, а таблица тренеров меняет
сопровождающих; назначения тренеров в роли клиентов не меняются.

Перед сохранением приложение показывает новые конфликты и позволяет вернуться
к таблицам или сохранить результат. При ошибке записи можно повторить её;
после успешной записи окно закрывается и расписание обновляется.

## Требования

- `git`
- `FVM`
- Flutter SDK версии из `.fvmrc`
- `melos`
- для Linux desktop integration: `clang`, `cmake`, `ninja-build`, `pkg-config`, `libgtk-3-dev`

## Подготовка окружения

1. Установить `FVM`.
2. Установить Flutter SDK через `FVM`.
3. Выполнить `dart pub get` в корне репозитория.
4. Активировать `melos`.

Пример локального workflow:

```bash
fvm install
fvm use
dart pub get
dart pub global activate melos
```

Если `melos` установлен глобально, убедитесь, что он доступен в `PATH`.
Альтернатива без глобальной установки: `dart run melos <command>`.

## Запуск в Windows

В PowerShell из корня репозитория:

```powershell
fvm install
fvm use
dart pub get
dart pub global activate melos
melos bootstrap
cd packages/bochki_schedule_app
fvm flutter config --enable-windows-desktop
fvm flutter run -d windows
```
В Windows для выполнения "fvm use" нужно включить "Режим разработчика". Для этого "Win + I", там в поиске "Для разработчика"
Если нужен release-артефакт для Windows, используйте:

```powershell
make windows-release
```

По умолчанию Windows-сборка хранит `project.json`, `ui_settings.json` и `logs/app.log` рядом с файлом запуска.
macOS-сборка хранит их в Application Support приложения (в sandbox-контейнере:
`~/Library/Containers/com.alekseibq.bochkiScheduleApp/Data/Library/Application Support/bochki_schedule_app/`).
Если нужен явный путь для CI или локального smoke-run, передайте `--app-data-dir=<path>`.

## Команды workspace

```bash
melos bootstrap
melos run analyze
melos run test
melos run format-check
melos run app-test-integration-linux
make windows-release
```

Отдельные manual smoke шаги для desktop baseline описаны в [`docs/testing.md`](docs/testing.md).

Смысл команд:

- `bootstrap` - подтянуть зависимости по всем пакетам.
- `analyze` - прогнать статический анализ по всем пакетам.
- `test` - прогнать тесты по всем пакетам.
- `format-check` - проверить форматирование без автоматической правки.
- `app-test-integration-linux` - прогнать integration test shell на Linux desktop runner.
- `make windows-release` - собрать Windows release и упаковать его в ZIP на Windows-машине.

## Процесс разработки

- Все изменения идут через feature branches и Pull Request.
- Merge в `main` - только через PR.
- Для коммитов используем Conventional Commits.
- Весь код пишет Codex, архитектурные и спорные решения обсуждаются отдельно и фиксируются в документации.

## CI

Основной pipeline запускается в GitHub Actions и состоит из таких проверок:

- `pr-title` - проверка названия PR по Conventional Commits.
- `linux-checks` - `bootstrap`, `format-check`, `analyze`, unit/widget tests и Linux desktop integration test.
- `windows-desktop` - Windows release build, desktop integration test и публикация ZIP artifact.
- `macos-release-build` - release-only macOS build jobs for Intel and Apple Silicon.
- `macos-release-publish` - публикация двух macOS ZIP artifact и прикрепление их к GitHub Release для tag builds.

Для merge в `main` должны быть зелеными все обязательные checks.
macOS артефакты на текущем этапе неподписаны и не notarized.

## Troubleshooting

- Если при создании или изменении дня появилась техническая ошибка, наведите
  указатель на значок ⓘ рядом с сообщением, чтобы увидеть причину. Нажмите на
  значок, чтобы открыть и скопировать подробности со stack trace. Перед отправкой
  проверьте текст: он может содержать локальные пути.
- Если `melos bootstrap` падает, сначала выполните `dart pub get` в корне репозитория.
- Если Linux desktop integration test не стартует локально, проверьте наличие `clang`, `cmake`, `ninja-build`, `pkg-config`, `libgtk-3-dev`.
- Если `window_manager` требует desktop target, убедитесь, что нужная платформа включена через `flutter config`.

## Следующие шаги

Текущий baseline уже включает:

- монорепо и workspace tooling,
- архитектурный фундамент и ADR,
- desktop shell,
- базовые UI-проверки,
- GitHub Actions pipeline.

Следующие инкременты добавят предметный функционал:

- document workflow (`New/Open/Save`),
- реальные справочники `Ассистенты` и `Участники`,
- модель расписания и операции редактирования,
- печать и экспорт.

## Текущие архитектурные оговорки

- Стратегия идентификаторов пока временная: используется глобальный последовательный `int` generator.
- Формат данных проектируется под локальный JSON-документ с обязательным `schemaVersion`.
- Справочники `Ассистенты` и `Участники` физически хранятся в общем collection `humans`; роль записи определяется флагами `isAssistant` и `isParticipant`.
