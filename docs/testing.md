# Testing

## Automated Coverage

- `melos run test` покрывает unit и widget tests по всему workspace.
- `melos run app-test-integration-linux` прогоняет integration test для desktop shell на Linux.
- В GitHub Actions desktop integration дополнительно гоняется на Windows.
- В Windows job CI после сборки публикуется ZIP artifact с release-папкой.

## Windows Release Build

На Windows-машине для локальной сборки release-артефакта используйте:

```bash
make windows-release
```

Команда включает Windows desktop target, собирает `flutter build windows --release` и кладет ZIP рядом с release-папкой:

- `packages/bochki_schedule_app/build/windows/x64/runner/Release/bochki_schedule_app-windows-release.zip`

## Windows Smoke Checklist

Use this checklist on the developer Windows machine after building or running the desktop app.

1. Start the desktop application.
2. Verify that the main window opens with the title `ПО Расписание Бочки`.
3. Verify that the window can be resized and does not collapse below the intended minimum layout.

4. Open the `Справочники` menu in the header.
5. Select `Ассистенты` and verify that the assistants dialog is shown.
6. Verify that the assistants dialog supports create, edit, and delete for assistant rows.
7. Open `Справочники` again, select `Участники`, and verify that the participants dialog is shown.
8. Verify that the participants dialog contains the participant name field and the add/edit/delete controls.
9. Verify that the application stays responsive and does not crash during those actions.

## Windows Window-Lifecycle Stress Checklist

Run this check on a Windows machine with the application console visible.

1. At least 50 times, open an `Назначенная процедура` window, save it, and
   close it. Repeat the sequence using both the in-app close action and the
   system `×` button.
2. At least 50 times, open a `День` editor, change its date through the
   calendar, and close it. Again use both the in-app close action and `×`.
3. During and after each sequence, verify that the console contains neither
   `FlutterEngineOnVsync ... kInternalInconsistency` nor a delayed
   `Destroyed managed flutter window` printed only when the next child window
   opens.

## Nested Windows Smoke Checklist

Run this check on both Windows and macOS:

1. Open a directory window and then its editor window.
2. Switch to another application, then return to the editor window.
3. Close the editor with the system close button; verify that the directory window is shown and focused.
4. Repeat using Cancel and a successful save; verify the same focus result.
5. With the editor open, close the directory window with the system close button; verify that both windows hide, the main window is focused, and reopening each window reuses it correctly.
6. Move the parent window to a secondary monitor, then open each child-window type; verify that it first appears once, centered on that monitor, without a flash at the top-left corner.

7. Open «Статистика процедур» and then «Настроить Итого». Toggle a procedure, close the settings window, and verify that the total refreshes. Reopen the settings window, confirm the flag and resized column widths persist, then close the main window with both children open.

8. Open «Статистика по сопровождениям», change both inclusion flags, open the DOCX, and verify that the window closes without explicitly bringing the parent over the document. Close the document, reopen the settings and repeat; verify the child is reused and its flags and widths persist. Exercise a failed DOCX open and verify the settings stay open. Close the main window with this child open.
9. Open «Статистика процедур» → «Настроить Итого», press «Ок», and verify the child hides, its parent is unblocked, and reopening reuses the child.

10. Open «Дни» → «Перестановки», change both tables, save and verify the main
    schedule refreshes. Cancel a second draft, then reopen the same window for
    another day and verify it shows fresh identity mappings and the new day.
    Check column resizing, scrolling, parent blocking, system close and cascade
    close while this nested window is open.
    After saving permutations, edit the same day's date and save it. Verify the
    editor closes, the list updates, and the change remains after restart. Also
    create a day after closing the permutations window and verify it appears
    once in the list and after restart.

11. In «Дни», create a day using «На основе дня». Check that a source must be
    selected explicitly. Cancel the conflict warning, verify the draft is intact,
    then confirm and compare both schedules. Repeat with an empty source and a
    clean group session. Reopen the editor and verify the default mode resets.
    Apply permutations to the copy and check that the source stays unchanged
    after restart. Check scrolling at minimum window size and increased UI scale.

## Linux Integration Prerequisites

For local Linux desktop integration runs, install:

- `clang`
- `cmake`
- `ninja-build`
- `pkg-config`
- `libgtk-3-dev`

## Desktop Launch Path

When the app is launched without arguments, Windows stores `project.json` next to the launched binary.
On macOS, it stores `project.json` in the app's Application Support directory inside the sandbox container.
For CI or local smoke runs, pass `--app-data-dir=<path>` so the app writes into an explicit temporary directory.

## macOS Release Artifacts

Release tags publish two separate macOS zips:

- `bochki_schedule_app-macos-intel-release.zip` for Intel Macs
- `bochki_schedule_app-macos-arm64-release.zip` for Apple Silicon Macs
