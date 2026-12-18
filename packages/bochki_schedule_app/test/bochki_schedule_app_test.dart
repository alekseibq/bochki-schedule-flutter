import 'dart:io';

import 'package:bochki_schedule_app/bochki_schedule_app.dart';
import 'package:bochki_schedule_app/src/data/ui_settings/ui_settings_repository.dart';
import 'package:bochki_schedule_app/src/domain/procedure_statistics/build_procedure_statistics_table_use_case.dart';
import 'package:bochki_schedule_app/src/domain/schedule_gaps/build_schedule_gaps_use_case.dart';
import 'package:bochki_schedule_domain/bochki_schedule_domain.dart';
import 'package:bochki_schedule_infra/bochki_schedule_infra.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'fallback free time opens a prefilled editor and refreshes after save',
      (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final context = _buildTestContext(
      enableFreeTime: true,
      participants: [Participant(id: '1', name: 'Иван')],
      procedureKinds: [
        ProcedureKind(
            id: '1',
            patternId: ProcedureKindPatterns.single.patternId,
            name: 'Бочка',
            participantBusyTime: 30)
      ],
      workdays: [
        Workday(id: '1', name: 'День', calendarDate: DateTime(2026, 1, 1))
      ],
    );
    await tester.pumpWidget(BochkiScheduleApp(
        services: context.services, enableDesktopWindows: false));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('reports_menu_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Свободное время').last);
    await tester.pumpAndSettle();
    expect(find.text('Свободное время'), findsWidgets);
    expect(find.text('Не удалось загрузить свободное время.'), findsNothing);
    expect(find.text('Нет данных по выбранным фильтрам'), findsNothing);
    await tester.tap(find.text('Занять участника'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('procedure_session_create_dialog')),
        findsOneWidget);
    await tester.tap(find.byKey(const Key('procedure_session_save_button')));
    await tester.pumpAndSettle();
    expect(
        context.procedureSessionsRepository.sessions.single.startTime, '08:00');
    expect(
        context.procedureSessionsRepository.sessions.single.participantId, '1');
    expect(find.text('08:30'), findsWidgets);
  });

  testWidgets('fallback editor opens statistics without a recursive editor',
      (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final context = _buildTestContext(
      participants: [Participant(id: '1', name: 'Иван')],
      procedureKinds: [
        ProcedureKind(
            id: '1',
            patternId: ProcedureKindPatterns.single.patternId,
            name: 'Бочка',
            participantBusyTime: 30)
      ],
      workdays: [
        Workday(id: '1', name: 'День', calendarDate: DateTime(2026, 1, 1))
      ],
    );
    await tester.pumpWidget(BochkiScheduleApp(
        services: context.services, enableDesktopWindows: false));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add_procedure_session_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('procedure_statistics_button')));
    await tester.pumpAndSettle();
    final addButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Добавить запись'));
    expect(addButton.onPressed, isNull);
    expect(find.byKey(const Key('procedure_statistics_day')), findsOneWidget);
  });

  testWidgets('participant filter matches either role and resets to all',
      (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final context = _buildTestContext(
      participants: [Participant(id: '1', name: 'Иван')],
      assistants: [Assistant(id: '2', name: 'Мария')],
      workdays: [
        Workday(id: '3', name: 'День', calendarDate: DateTime(2026, 1, 1))
      ],
      procedureKinds: [
        ProcedureKind(
            id: '4',
            patternId: 'curated',
            name: 'Бочка',
            participantBusyTime: 30,
            assistantBusyTime: 30)
      ],
      procedureSessions: [
        ProcedureSessionRaw(
            id: '5',
            dayId: '3',
            participantId: '2',
            assistantId: '1',
            startTime: '09:00',
            procedureKindId: '4'),
        ProcedureSessionRaw(
            id: '6',
            dayId: '3',
            participantId: '1',
            assistantId: '2',
            startTime: '10:00',
            procedureKindId: '4'),
        ProcedureSessionRaw(
            id: '7',
            dayId: '3',
            clientId: '1',
            startTime: '11:00',
            procedureKindId: '4'),
      ],
    );
    await tester.pumpWidget(BochkiScheduleApp(
        services: context.services, enableDesktopWindows: false));
    await tester.pumpAndSettle();
    await tester
        .tap(find.byKey(const Key('procedure_sessions_participant_filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Мария').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('procedure_session_row_5')), findsOneWidget);
    expect(find.byKey(const Key('procedure_session_row_6')), findsOneWidget);
    expect(find.byKey(const Key('procedure_session_row_7')), findsNothing);
    await tester
        .tap(find.byKey(const Key('procedure_sessions_participant_filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Все').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('procedure_session_row_7')), findsOneWidget);
  });

  testWidgets('compression filters assignments before showing whole groups',
      (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final context = _buildTestContext(
      participants: [
        Participant(id: '1', name: 'Иван'),
        Participant(id: '2', name: 'Анна'),
      ],
      assistants: [Assistant(id: '3', name: 'Мария')],
      workdays: [
        Workday(id: '4', name: 'День', calendarDate: DateTime(2026, 1, 1))
      ],
      procedureKinds: [
        ProcedureKind(
            id: '5',
            patternId: 'grouped',
            name: 'Медитация',
            participantBusyTime: 30,
            assistantBusyTime: 30),
        ProcedureKind(
            id: '6',
            patternId: ProcedureKindPatterns.single.patternId,
            name: 'Бег',
            participantBusyTime: 30),
      ],
      procedureSessions: [
        for (final (id, client, start) in [
          ('7', '1', '09:00'),
          ('8', '2', '09:00'),
          ('9', '2', '10:00')
        ])
          ProcedureSessionRaw(
              id: id,
              dayId: '4',
              clientId: client,
              companionId: '3',
              startTime: start,
              procedureKindId: '5'),
        ProcedureSessionRaw(
            id: '10',
            dayId: '4',
            clientId: '2',
            startTime: '09:10',
            procedureKindId: '6'),
      ],
    );
    await tester.pumpWidget(BochkiScheduleApp(
        services: context.services, enableDesktopWindows: false));
    await tester.pumpAndSettle();

    Future<void> tapKey(String key) async {
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    Future<void> selectPerson(String name) async {
      await tapKey('procedure_sessions_participant_filter');
      await tester.tap(find.text(name).last);
      await tester.pumpAndSettle();
    }

    const compress = 'procedure_sessions_compress_checkbox';
    expect(tester.widget<Checkbox>(find.byKey(const Key(compress))).value,
        isFalse);
    await tapKey('procedure_session_row_8');
    await tapKey(compress);
    expect(find.text('Группа (2)'), findsOneWidget);
    expect(find.text('Группа (1)'), findsOneWidget);
    expect(find.byTooltip('Анна\nИван'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Изм.'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Удл.'), findsOneWidget);
    expect(find.byKey(const Key('procedure_session_edit_10')), findsOneWidget);
    expect(
        tester
            .widget<GestureDetector>(
                find.byKey(const Key('procedure_session_row_8')))
            .onDoubleTap,
        isNull);
    await tapKey(compress);
    final selected = tester.widget<Container>(
        find.byKey(const Key('procedure_session_row_content_8')));
    expect(
        (selected.decoration as BoxDecoration).color, const Color(0xFFE7F1FB));
    await selectPerson('Иван');
    expect(find.byKey(const Key('procedure_session_row_8')), findsNothing);
    await tapKey(compress);
    expect(find.text('Группа (2)'), findsOneWidget);
    expect(find.byTooltip('Анна\nИван'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Изм.'), findsNothing);
    expect(find.widgetWithText(TextButton, 'Удл.'), findsNothing);
    final marker = find
        .byKey(const Key('procedure_session_conflict_marker_7_participant'));
    expect(tester.widget<Tooltip>(marker).message, contains('Анна'));
    await tapKey('procedure_sessions_conflicts_checkbox');
    expect(find.text('Конфликтов по текущим фильтрам нет.'), findsOneWidget);
    for (final person in ['Анна', 'Мария']) {
      await selectPerson(person);
      expect(find.text('Группа (2)'), findsOneWidget);
      expect(find.text('Группа (1)'), findsNothing);
    }
    expect(find.byKey(const Key('procedure_session_row_10')), findsNothing);
  });

  test('package exports compile', () {
    expect(BochkiScheduleApp, isNotNull);
  });

  testWidgets('main window applies the persisted UI scale', (tester) async {
    final context = _buildTestContext(
      programSettings: const ProgramSettings(
        minimumTime: ProgramSettingsTime(hour: 8, minute: 0),
        maximumTime: ProgramSettingsTime(hour: 20, minute: 0),
        uiScale: 1.5,
      ),
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();

    final shellContext = tester.element(find.text('Добавить запись...'));
    expect(MediaQuery.textScalerOf(shellContext).scale(10), 15);
  });

  testWidgets('shell shows top menu and procedure sessions workspace', (
    tester,
  ) async {
    final context = _buildTestContext();

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();

    expect(find.text('ПО Расписание Бочки'), findsOneWidget);
    expect(find.text('Данные'), findsOneWidget);
    expect(find.text('Отчёты'), findsOneWidget);
    expect(find.text('Распечатки'), findsOneWidget);
    expect(find.text('Добавить запись...'), findsOneWidget);
    expect(find.text('Список назначенных процедур пуст.'), findsOneWidget);
  });

  testWidgets('clear schedule requires typed confirmation and removes sessions',
      (tester) async {
    final context = _buildTestContext(
      participants: [Participant(id: '1', name: 'Участник')],
      procedureKinds: [
        ProcedureKind(
          id: '1',
          patternId: ProcedureKindPatterns.single.patternId,
          name: 'Процедура',
          capacity: 1,
          participantBusyTime: 30,
          resourceBusyTime: 30,
        ),
      ],
      workdays: [
        Workday(id: '1', name: 'День', calendarDate: DateTime(2026, 1, 1)),
      ],
      procedureSessions: [
        ProcedureSessionRaw(
          id: '1',
          dayId: '1',
          participantId: '1',
          startTime: '09:00',
          procedureKindId: '1',
        ),
      ],
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    final templatesMenu = find.byKey(const Key('templates_menu_button'));
    await tester.ensureVisible(templatesMenu);
    await tester.tap(templatesMenu);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('clear_schedule_menu_item')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('clear_schedule_confirmation_dialog')),
        findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const Key('clear_schedule_confirm_button')),
          )
          .onPressed,
      isNull,
    );

    await tester.enterText(
      find.byKey(const Key('clear_schedule_confirmation_field')),
      ' Очистить ',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('clear_schedule_confirm_button')));
    await tester.pumpAndSettle();

    expect(context.procedureSessionsRepository.sessions, isEmpty);
    expect(find.text('Удалено процедур: 1'), findsOneWidget);
  });

  testWidgets('clear schedule reports when there are no sessions',
      (tester) async {
    final context = _buildTestContext();

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    final templatesMenu = find.byKey(const Key('templates_menu_button'));
    await tester.ensureVisible(templatesMenu);
    await tester.tap(templatesMenu);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('clear_schedule_menu_item')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('clear_schedule_confirmation_dialog')),
        findsNothing);
    expect(find.text('Назначенных процедур нет.'), findsOneWidget);
  });

  testWidgets('shell orders header actions from left to right', (tester) async {
    final context = _buildTestContext();

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();

    final labels = [
      'Добавить запись...',
      'Данные',
      'Отчёты',
      'Распечатки',
      'Быстрые перестановки',
      'Шаблоны',
    ];
    final positions =
        labels.map((label) => tester.getCenter(find.text(label)).dx).toList();

    for (var index = 1; index < positions.length; index++) {
      expect(positions[index], greaterThan(positions[index - 1]));
    }
  });

  testWidgets('a new app services instance recreates the shell state', (
    tester,
  ) async {
    final oldContext = _buildTestContext(
      participants: [Participant(id: '1', name: 'Старый участник')],
      procedureKinds: [
        ProcedureKind(
          id: '2',
          patternId: ProcedureKindPatterns.single.patternId,
          name: 'Старая процедура',
          capacity: 1,
          participantBusyTime: 30,
          resourceBusyTime: 30,
        ),
      ],
      workdays: [
        Workday(id: '3', name: 'Старый день', calendarDate: DateTime(2026)),
      ],
      procedureSessions: [
        ProcedureSessionRaw(
          id: '4',
          dayId: '3',
          participantId: '1',
          startTime: '10:00',
          procedureKindId: '2',
        ),
      ],
    );
    final newContext = _buildTestContext(
      participants: [Participant(id: '11', name: 'Новый участник')],
      procedureKinds: [
        ProcedureKind(
          id: '12',
          patternId: ProcedureKindPatterns.single.patternId,
          name: 'Новая процедура',
          capacity: 1,
          participantBusyTime: 30,
          resourceBusyTime: 30,
        ),
      ],
      workdays: [
        Workday(id: '13', name: 'Новый день', calendarDate: DateTime(2026)),
      ],
      procedureSessions: [
        ProcedureSessionRaw(
          id: '14',
          dayId: '13',
          participantId: '11',
          startTime: '11:00',
          procedureKindId: '12',
        ),
      ],
    );

    await tester.pumpWidget(
      BochkiScheduleApp(
        key: ValueKey(oldContext.services),
        services: oldContext.services,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Старая процедура'), findsOneWidget);

    await tester.pumpWidget(
      BochkiScheduleApp(
        key: ValueKey(newContext.services),
        services: newContext.services,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Старая процедура'), findsNothing);
    expect(find.text('Новая процедура'), findsOneWidget);
  });

  testWidgets('procedure session filters use a scrollable form', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(600, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final context = _buildTestContext(
      participants: [
        Participant(id: '1', name: 'Александра Константинопольская'),
      ],
      procedureKinds: [
        ProcedureKind(
          id: '1',
          patternId: ProcedureKindPatterns.curated.patternId,
          name: 'Очень длинное название процедуры',
          capacity: 6,
          participantBusyTime: 30,
          assistantBusyTime: 10,
          resourceBusyTime: 5,
        ),
      ],
      workdays: [
        Workday(
          id: '1',
          name: 'Самый длинный рабочий день',
          calendarDate: DateTime(2026, 7, 11),
        ),
      ],
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();

    final dayField = find.byKey(const Key('procedure_sessions_day_filter'));
    final procedureField = find.byKey(
      const Key('procedure_sessions_procedure_filter'),
    );
    final filters = find.byKey(
      const Key('procedure_sessions_filters_scroll_view'),
    );
    final divider = find.byKey(
      const Key('procedure_sessions_filters_results_divider'),
    );

    expect(filters, findsOneWidget);
    expect(divider, findsOneWidget);
    expect(find.text('День'), findsOneWidget);
    expect(find.text('Процедура'), findsOneWidget);
    expect(find.text('Участник'), findsOneWidget);
    expect(tester.getCenter(dayField).dy, tester.getCenter(procedureField).dy);
    expect(
      tester.getTopLeft(divider).dy,
      greaterThan(tester.getBottomLeft(filters).dy),
    );
    expect(tester.getSize(divider).width, lessThan(900));
    final dividerWidget = tester.widget<Divider>(divider);
    expect(dividerWidget.color, const Color(0xFFC4CDD5));
    expect(dividerWidget.thickness, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shell opens print preset params dialog from toolbar', (
    tester,
  ) async {
    final context = _buildTestContext(
      workdays: [
        Workday(
          id: '1',
          name: 'Пятница',
          calendarDate: DateTime(2026, 7, 17),
        ),
      ],
      printPresetParams: const PrintPresetParams(
        workdayId: '1',
        textBefore: 'Начало',
        textAfter: 'Конец',
      ),
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('print_preset_params_button')),
    );
    await tester.tap(find.byKey(const Key('print_preset_params_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('print_preset_params_dialog')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('print_preset_params_dialog')),
        matching: find.text('Распечатки'),
      ),
      findsOneWidget,
    );
    expect(find.text('По фамилиям'), findsOneWidget);
    expect(find.text('Начало'), findsOneWidget);
    expect(find.text('Конец'), findsOneWidget);
  });

  testWidgets('print preset params cancel discards edits', (tester) async {
    final context = _buildTestContext(
      workdays: [
        Workday(
          id: '1',
          name: 'Пятница',
          calendarDate: DateTime(2026, 7, 17),
        ),
      ],
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('print_preset_params_button')),
    );
    await tester.tap(find.byKey(const Key('print_preset_params_button')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('print_preset_text_before_field')),
      'Черновик',
    );
    await tester
        .tap(find.byKey(const Key('print_preset_params_cancel_button')));
    await tester.pumpAndSettle();

    expect(
      context.printPresetParamsRepository.params,
      PrintPresetParams.defaults,
    );
  });

  testWidgets('print preset params save generates file and closes dialog', (
    tester,
  ) async {
    final context = _buildTestContext(
      participants: [
        Participant(id: '1', name: 'Иванов Иван'),
      ],
      procedureKinds: [
        ProcedureKind(
          id: '1',
          patternId: ProcedureKindPatterns.single.patternId,
          name: 'Бочка',
          capacity: 1,
          participantBusyTime: 30,
          resourceBusyTime: 30,
        ),
      ],
      workdays: [
        Workday(
          id: '1',
          name: 'Пятница',
          calendarDate: DateTime(2026, 7, 17),
        ),
        Workday(
          id: '2',
          name: 'Суббота',
          calendarDate: DateTime(2026, 7, 18),
        ),
      ],
      procedureSessions: [
        ProcedureSessionRaw(
          id: '1',
          dayId: '2',
          participantId: '1',
          startTime: '10:00',
          procedureKindId: '1',
        ),
      ],
      printPresetParams: const PrintPresetParams(
        workdayId: '1',
        textBefore: '',
        textAfter: '',
      ),
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('print_preset_params_button')),
    );
    await tester.tap(find.byKey(const Key('print_preset_params_button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('print_preset_workday_field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Суббота (18.07.2026)').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('print_preset_text_before_field')),
      'Начало дня',
    );
    await tester.enterText(
      find.byKey(const Key('print_preset_text_after_field')),
      'Конец дня',
    );

    await tester.tap(find.byKey(const Key('print_preset_params_save_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('print_preset_params_dialog')), findsNothing);
    expect(
      context.printPresetParamsRepository.params.toJson(),
      const PrintPresetParams(
        workdayId: '2',
        textBefore: 'Начало дня',
        textAfter: 'Конец дня',
      ).toJson(),
    );
    expect(context.printScheduleExporter.callCount, 1);
    expect(context.documentOpener.callCount, 0);
    expect(
      context.printScheduleExporter.lastDocument?.title,
      'Дата расписания 18.07.2026',
    );
  });

  testWidgets('print preset params open generates and opens file',
      (tester) async {
    final context = _buildTestContext(
      participants: [
        Participant(id: '1', name: 'Иванов Иван'),
      ],
      procedureKinds: [
        ProcedureKind(
          id: '1',
          patternId: ProcedureKindPatterns.single.patternId,
          name: 'Бочка',
          capacity: 1,
          participantBusyTime: 30,
          resourceBusyTime: 30,
        ),
      ],
      workdays: [
        Workday(
          id: '1',
          name: 'Пятница',
          calendarDate: DateTime(2026, 7, 17),
        ),
      ],
      procedureSessions: [
        ProcedureSessionRaw(
          id: '1',
          dayId: '1',
          participantId: '1',
          startTime: '09:30',
          procedureKindId: '1',
        ),
      ],
      printPresetParams: const PrintPresetParams(
        workdayId: '1',
        textBefore: 'Начало',
        textAfter: 'Конец',
      ),
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('print_preset_params_button')),
    );
    await tester.tap(find.byKey(const Key('print_preset_params_button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('print_preset_params_open_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('print_preset_params_dialog')), findsNothing);
    expect(context.printScheduleExporter.callCount, 1);
    expect(context.documentOpener.callCount, 1);
  });

  testWidgets('print preset params actions are disabled without workdays', (
    tester,
  ) async {
    final context = _buildTestContext();

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('print_preset_params_button')),
    );
    await tester.tap(find.byKey(const Key('print_preset_params_button')));
    await tester.pumpAndSettle();

    final openButton = tester.widget<FilledButton>(
      find.byKey(const Key('print_preset_params_open_button')),
    );
    final saveButton = tester.widget<FilledButton>(
      find.byKey(const Key('print_preset_params_save_button')),
    );

    expect(openButton.onPressed, isNull);
    expect(saveButton.onPressed, isNull);
    expect(find.text('Нет доступных дней'), findsOneWidget);
  });

  testWidgets('shell opens participants dialog from menu', (tester) async {
    final context = _buildTestContext();

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openParticipantsDialog(tester);

    expect(
      find.byKey(const Key('participants_directory_dialog')),
      findsOneWidget,
    );
    expect(find.text('Список участников'), findsOneWidget);
    expect(find.text('Участники (0)'), findsOneWidget);
    expect(find.text('Добавить новую запись'), findsOneWidget);
    expect(find.byKey(const Key('participants_table_divider')), findsOneWidget);
    expect(find.text('Ok'), findsOneWidget);
  });

  testWidgets('directories menu opens and closes without animation', (
    tester,
  ) async {
    final context = _buildTestContext();

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();

    final menu = tester.widget<PopupMenuButton<DirectorySection>>(
      find.byKey(const Key('directories_menu_button')),
    );
    expect(menu.popUpAnimationStyle, AnimationStyle.noAnimation);
    expect(menu.tooltip, 'Данные');

    await tester.tap(find.byKey(const Key('directories_menu_button')));
    await tester.pump();
    expect(find.byType(PopupMenuItem<DirectorySection>), findsNWidgets(5));

    await tester.tap(find.text('Участники (0)').last);
    await tester.pump();
    expect(find.byType(PopupMenuItem<DirectorySection>), findsNothing);
    expect(
      find.byKey(const Key('participants_directory_dialog')),
      findsOneWidget,
    );
  });

  testWidgets('directories menu shows active directory counts', (tester) async {
    final context = _buildTestContext(
      participants: [
        Participant(id: '1', name: 'Иван'),
        Participant(id: '2', name: 'Мария'),
      ],
      assistants: [Assistant(id: '3', name: 'Анна')],
      procedureKinds: [
        ProcedureKind(
          id: '4',
          patternId: ProcedureKindPatterns.single.patternId,
          name: 'Бочка',
          capacity: 1,
          participantBusyTime: 30,
        ),
      ],
      workdays: [
        Workday(
          id: '5',
          name: 'Понедельник',
          calendarDate: DateTime(2026, 8, 24),
        ),
        Workday(
          id: '6',
          name: 'Вторник',
          calendarDate: DateTime(2026, 8, 25),
        ),
        Workday(
          id: '7',
          name: 'Среда',
          calendarDate: DateTime(2026, 8, 26),
        ),
      ],
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('directories_menu_button')));
    await tester.pumpAndSettle();

    expect(find.text('Процедуры (1)'), findsOneWidget);
    expect(find.text('Дни (3)'), findsOneWidget);
    expect(find.text('Сопровождающие (1)'), findsOneWidget);
    expect(find.text('Участники (2)'), findsOneWidget);
    expect(find.text('Настройки'), findsOneWidget);
    expect(find.text('Настройки (0)'), findsNothing);

    final labels = [
      'Участники (2)',
      'Сопровождающие (1)',
      'Процедуры (1)',
      'Дни (3)',
      'Настройки',
    ];
    final positions =
        labels.map((label) => tester.getCenter(find.text(label)).dy).toList();
    for (var index = 1; index < positions.length; index++) {
      expect(positions[index], greaterThan(positions[index - 1]));
    }
  });

  testWidgets('directories menu refreshes a count after closing its dialog', (
    tester,
  ) async {
    final context = _buildTestContext();

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openParticipantsDialog(tester);
    await tester.tap(find.byKey(const Key('participant_add_row')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('participant_name_field')),
      'Иван',
    );
    await tester.tap(find.text('Участники (0)'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Закрыть'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('directories_menu_button')));
    await tester.pumpAndSettle();

    expect(find.text('Участники (1)'), findsOneWidget);
  });

  testWidgets('shell opens assistants dialog from menu', (tester) async {
    final context = _buildTestContext();

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openAssistantsDialog(tester);

    expect(
      find.byKey(const Key('assistants_directory_dialog')),
      findsOneWidget,
    );
    expect(find.text('Список сопровождающих'), findsOneWidget);
    expect(find.text('Сопровождающие (0)'), findsOneWidget);
    expect(find.byKey(const Key('assistants_table_divider')), findsOneWidget);
    expect(find.text('Краткое имя'), findsNothing);
  });

  testWidgets('shell opens procedure kinds dialog from menu', (tester) async {
    final context = _buildTestContext();

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openProcedureKindsDialog(tester);

    expect(find.byKey(const Key('procedure_kinds_dialog')), findsOneWidget);
    expect(find.text('Список процедур'), findsOneWidget);
    expect(
      find.byKey(const Key('procedure_kind_add_button')),
      findsOneWidget,
    );
  });

  testWidgets('shell opens workdays dialog from menu', (tester) async {
    final context = _buildTestContext();

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openWorkdaysDialog(tester);

    expect(find.byKey(const Key('workdays_dialog')), findsOneWidget);
    expect(find.text('Список дней'), findsOneWidget);
    expect(find.byKey(const Key('workday_add_button')), findsOneWidget);
  });

  testWidgets('shell opens program settings dialog from menu', (tester) async {
    final context = _buildTestContext();

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openProgramSettingsDialog(tester);

    expect(find.byKey(const Key('program_settings_dialog')), findsOneWidget);
    expect(find.text('Настройки'), findsOneWidget);
    expect(find.text('Отмена'), findsOneWidget);
    expect(find.text('Сохранить'), findsOneWidget);
  });

  testWidgets('program settings dialog saves singleton object', (tester) async {
    final context = _buildTestContext();

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openProgramSettingsDialog(tester);

    await tester.tap(find.byKey(const Key('program_settings_ui_scale_field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('120%').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('program_settings_save_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('program_settings_dialog')), findsNothing);
    expect(context.programSettingsRepository.settings.uiScale, 1.2);
    final shellContext = tester.element(find.text('Добавить запись...'));
    expect(MediaQuery.textScalerOf(shellContext).scale(10), 11);
  });

  testWidgets('procedure sessions screen supports create', (
    tester,
  ) async {
    final context = _buildTestContext(
      participants: [
        Participant(id: '1', name: 'Иван'),
      ],
      assistants: [
        Assistant(id: '2', name: 'Петр'),
      ],
      procedureKinds: [
        ProcedureKind(
          id: '1',
          patternId: ProcedureKindPatterns.curated.patternId,
          name: 'Бочка',
          capacity: 6,
          participantBusyTime: 30,
          assistantBusyTime: 10,
          resourceBusyTime: 5,
        ),
      ],
      workdays: [
        Workday(
          id: '1',
          name: 'День А',
          calendarDate: DateTime(2026, 7, 11),
        ),
      ],
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const Key('add_procedure_session_button')),
    );
    await tester.tap(find.byKey(const Key('add_procedure_session_button')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('procedure_session_create_dialog')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('procedure_session_save_button')));
    await tester.pumpAndSettle();

    expect(find.text('Иван'), findsOneWidget);
    expect(find.text('Бочка'), findsOneWidget);
    expect(context.procedureSessionsRepository.sessions, hasLength(1));
  });

  testWidgets('new procedure session uses the last successfully saved values',
      (tester) async {
    final context = _buildTestContext(
      participants: [
        Participant(id: '101', name: 'Анна'),
        Participant(id: '102', name: 'Борис'),
      ],
      assistants: [
        Assistant(id: '201', name: 'Вера'),
        Assistant(id: '202', name: 'Глеб'),
      ],
      procedureKinds: [
        ProcedureKind(
          id: '301',
          patternId: ProcedureKindPatterns.curated.patternId,
          name: 'Бочка',
          capacity: 6,
          participantBusyTime: 30,
          assistantBusyTime: 10,
          resourceBusyTime: 5,
        ),
        ProcedureKind(
          id: '302',
          patternId: ProcedureKindPatterns.curated.patternId,
          name: 'Кедровая бочка',
          capacity: 6,
          participantBusyTime: 30,
          assistantBusyTime: 10,
          resourceBusyTime: 5,
        ),
      ],
      workdays: [
        Workday(
          id: '401',
          name: 'День А',
          calendarDate: DateTime(2026, 7, 11),
        ),
        Workday(
          id: '402',
          name: 'День Б',
          calendarDate: DateTime(2026, 7, 12),
        ),
      ],
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add_procedure_session_button')));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const Key('procedure_session_procedure_kind_field')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Кедровая бочка').last);
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const Key('procedure_session_participant_field')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Борис').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('procedure_session_hour_field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('procedure_session_day_field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('День Б').last);
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const Key('procedure_session_assistant_field')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Глеб').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('procedure_session_save_button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('add_procedure_session_button')));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<DropdownButtonFormField<String>>(
            find.byKey(const Key('procedure_session_procedure_kind_field')),
          )
          .initialValue,
      '302',
    );
    expect(
      tester
          .widget<DropdownButtonFormField<String>>(
            find.byKey(const Key('procedure_session_participant_field')),
          )
          .initialValue,
      '102',
    );
    expect(
      tester
          .widget<DropdownButtonFormField<String>>(
            find.byKey(const Key('procedure_session_hour_field')),
          )
          .initialValue,
      '10',
    );
    expect(
      tester
          .widget<DropdownButtonFormField<String>>(
            find.byKey(const Key('procedure_session_day_field')),
          )
          .initialValue,
      '402',
    );
    expect(
      tester
          .widget<DropdownButtonFormField<String>>(
            find.byKey(const Key('procedure_session_assistant_field')),
          )
          .initialValue,
      '202',
    );
  });

  testWidgets('procedure sessions table is compact and resizes columns', (
    tester,
  ) async {
    final context = _buildTestContext(
      participants: [Participant(id: '1', name: 'Иван')],
      procedureKinds: [
        ProcedureKind(
          id: '1',
          patternId: ProcedureKindPatterns.curated.patternId,
          name: 'Бочка',
          capacity: 6,
          participantBusyTime: 30,
          assistantBusyTime: 10,
          resourceBusyTime: 5,
        ),
      ],
      workdays: [
        Workday(
          id: '1',
          name: 'День А',
          calendarDate: DateTime(2026, 7, 11),
        ),
      ],
      procedureSessions: [
        ProcedureSessionRaw(
          id: '1',
          dayId: '1',
          participantId: '1',
          startTime: '09:00',
          procedureKindId: '1',
        ),
      ],
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();

    final firstHeader = find.byKey(
      const Key('procedure_sessions_column_header_0'),
    );
    final secondHeader = find.byKey(
      const Key('procedure_sessions_column_header_1'),
    );
    final resizer = find.byKey(
      const Key('procedure_sessions_column_resizer_0'),
    );

    expect(
      find.byKey(const Key('procedure_sessions_table_horizontal_scroll')),
      findsOneWidget,
    );
    expect(tester.getSize(firstHeader).width, 75);
    expect(tester.getSize(secondHeader).width, 180);
    expect(
      tester
          .getSize(find.byKey(const Key('procedure_session_row_content_1')))
          .height,
      30,
    );
    expect(
      tester
          .widget<MouseRegion>(
            find.ancestor(of: resizer, matching: find.byType(MouseRegion)),
          )
          .cursor,
      SystemMouseCursors.resizeLeftRight,
    );

    await tester.drag(resizer, const Offset(20, 0));
    await tester.pumpAndSettle();

    expect(tester.getSize(firstHeader).width, 95);
    expect(tester.getSize(secondHeader).width, 160);

    await tester.drag(resizer, const Offset(-100, 0));
    await tester.pumpAndSettle();

    expect(tester.getSize(firstHeader).width, 60);
    expect(tester.getSize(secondHeader).width, 195);
  });

  testWidgets('procedure sessions mark the columns causing conflicts', (
    tester,
  ) async {
    final context = _buildTestContext(
      participants: [Participant(id: '1', name: 'Иван')],
      procedureKinds: [
        ProcedureKind(
          id: '1',
          patternId: ProcedureKindPatterns.single.patternId,
          name: 'Бочка',
          capacity: 1,
          participantBusyTime: 30,
          resourceBusyTime: 30,
        ),
      ],
      workdays: [
        Workday(
          id: '1',
          name: 'День А',
          calendarDate: DateTime(2026, 7, 11),
        ),
      ],
      procedureSessions: [
        ProcedureSessionRaw(
          id: '1',
          dayId: '1',
          participantId: '1',
          startTime: '09:00',
          procedureKindId: '1',
        ),
        ProcedureSessionRaw(
          id: '2',
          dayId: '1',
          participantId: '1',
          startTime: '09:10',
          procedureKindId: '1',
        ),
      ],
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();

    for (final id in ['1', '2']) {
      expect(
        find.byKey(Key('procedure_session_conflict_marker_${id}_participant')),
        findsOneWidget,
      );
      expect(
        find.byKey(Key('procedure_session_conflict_marker_${id}_procedure')),
        findsOneWidget,
      );
      expect(
        find.byKey(Key('procedure_session_conflict_marker_${id}_assistant')),
        findsNothing,
      );
      expect(
        find.byKey(Key('procedure_session_conflict_marker_${id}_startTime')),
        findsNothing,
      );
      expect(
        find.byKey(Key('procedure_session_conflict_marker_${id}_finishTime')),
        findsNothing,
      );
    }
  });

  testWidgets('person summary tooltips use the shared assignment schedule', (
    tester,
  ) async {
    final context = _buildTestContext(
      participants: [
        Participant(id: '1', name: 'Анна'),
        Participant(id: '3', name: 'Борис'),
      ],
      assistants: [Assistant(id: '2', name: 'Алексей')],
      procedureKinds: [
        ProcedureKind(
          id: '1',
          patternId: ProcedureKindPatterns.curated.patternId,
          name: 'Парная процедура',
          capacity: 2,
          participantBusyTime: 30,
          assistantBusyTime: 10,
          resourceBusyTime: 5,
        ),
        ProcedureKind(
          id: '2',
          patternId: ProcedureKindPatterns.single.patternId,
          name: 'Одиночная процедура',
          capacity: 1,
          participantBusyTime: 30,
          resourceBusyTime: 5,
        ),
      ],
      workdays: [
        Workday(
          id: '1',
          name: 'Понедельник',
          calendarDate: DateTime(2026, 7, 20),
        ),
        Workday(
          id: '2',
          name: 'Вторник',
          calendarDate: DateTime(2026, 7, 21),
        ),
      ],
      procedureSessions: [
        ProcedureSessionRaw(
            id: '1',
            dayId: '1',
            participantId: '1',
            startTime: '09:00',
            procedureKindId: '2'),
        ProcedureSessionRaw(
            id: '2',
            dayId: '1',
            participantId: '1',
            startTime: '10:00',
            procedureKindId: '2'),
        ProcedureSessionRaw(
            id: '3',
            dayId: '2',
            participantId: '1',
            startTime: '09:00',
            procedureKindId: '1',
            assistantId: '2'),
        ProcedureSessionRaw(
            id: '4',
            dayId: '2',
            participantId: '3',
            startTime: '10:00',
            procedureKindId: '1',
            assistantId: '2'),
      ],
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();

    final participantSummary = find.byKey(
      const Key('procedure_session_participant_summary_1'),
    );
    final participantTooltip = tester.widget<Tooltip>(participantSummary);
    expect(participantTooltip.message, isNull);
    expect(participantTooltip.richMessage, isNotNull);
    expect(participantTooltip.waitDuration, const Duration(milliseconds: 300));
    expect(participantTooltip.exitDuration, Duration.zero);

    expect(
      participantTooltip.richMessage!.toPlainText(),
      'Расписание Анна\n'
      'ТЕКУЩИЙ 09:00-09:30 Одиночная процедура\n'
      '10:00-10:30 Одиночная процедура\n',
    );
    final participantSpans =
        (participantTooltip.richMessage! as TextSpan).children!;
    expect(
        (participantSpans[1] as TextSpan).style!.fontWeight, FontWeight.bold);
    final assistantSummary = find.byKey(
      const Key('procedure_session_assistant_summary_4'),
    );
    final assistantTooltip = tester.widget<Tooltip>(assistantSummary);
    expect(
      assistantTooltip.richMessage!.toPlainText(),
      'Расписание Алексей\n'
      '09:00-09:10 Парная процедура-АССИСТЕНТ - уч. Анна\n'
      'ТЕКУЩИЙ 10:00-10:10 Парная процедура-АССИСТЕНТ - уч. Борис\n',
    );
    final assistantSpans =
        (assistantTooltip.richMessage! as TextSpan).children!;
    expect((assistantSpans[2] as TextSpan).style!.fontWeight, FontWeight.bold);
  });

  testWidgets('procedure sessions show all day entries', (tester) async {
    final context = _buildTestContext(
      participants: [
        Participant(id: '1', name: 'Иван'),
      ],
      assistants: [
        Assistant(id: '2', name: 'Петр'),
      ],
      procedureKinds: [
        ProcedureKind(
          id: '1',
          patternId: ProcedureKindPatterns.curated.patternId,
          name: 'Бочка',
          capacity: 6,
          participantBusyTime: 30,
          assistantBusyTime: 10,
          resourceBusyTime: 5,
        ),
      ],
      workdays: [
        Workday(
          id: '1',
          name: 'День А',
          calendarDate: DateTime(2026, 7, 11),
        ),
      ],
      procedureSessions: [
        ProcedureSessionRaw(
          id: '1',
          dayId: '1',
          participantId: '1',
          startTime: '12:55',
          procedureKindId: '1',
          assistantId: '2',
        ),
        ProcedureSessionRaw(
          id: '2',
          dayId: '1',
          participantId: '1',
          startTime: '13:00',
          procedureKindId: '1',
          assistantId: '2',
        ),
      ],
      programSettings: const ProgramSettings(
        minimumTime: ProgramSettingsTime(hour: 8, minute: 0),
        maximumTime: ProgramSettingsTime(hour: 20, minute: 0),
      ),
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('procedure_session_row_1')), findsOneWidget);
    expect(find.byKey(const Key('procedure_session_row_2')), findsOneWidget);

    expect(find.byKey(const Key('procedure_session_row_1')), findsOneWidget);
    expect(find.byKey(const Key('procedure_session_row_2')), findsOneWidget);
  });

  testWidgets('procedure sessions ignore legacy lunch settings',
      (tester) async {
    final context = _buildTestContext(
      participants: [
        Participant(id: '1', name: 'Иван'),
      ],
      assistants: [
        Assistant(id: '2', name: 'Петр'),
      ],
      procedureKinds: [
        ProcedureKind(
          id: '1',
          patternId: ProcedureKindPatterns.curated.patternId,
          name: 'Бочка',
          capacity: 6,
          participantBusyTime: 30,
          assistantBusyTime: 10,
          resourceBusyTime: 5,
        ),
      ],
      workdays: [
        Workday(
          id: '1',
          name: 'День А',
          calendarDate: DateTime(2026, 7, 11),
        ),
      ],
      procedureSessions: [
        ProcedureSessionRaw(
          id: '1',
          dayId: '1',
          participantId: '1',
          startTime: '13:55',
          procedureKindId: '1',
          assistantId: '2',
        ),
        ProcedureSessionRaw(
          id: '2',
          dayId: '1',
          participantId: '1',
          startTime: '14:00',
          procedureKindId: '1',
          assistantId: '2',
        ),
      ],
      programSettings: const ProgramSettings(
        minimumTime: ProgramSettingsTime(hour: 8, minute: 0),
        maximumTime: ProgramSettingsTime(hour: 20, minute: 0),
      ),
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('procedure_session_row_1')), findsOneWidget);
    expect(find.byKey(const Key('procedure_session_row_2')), findsOneWidget);
  });

  testWidgets('procedure sessions screen supports edit existing record', (
    tester,
  ) async {
    final context = _buildTestContext(
      participants: [
        Participant(id: '1', name: 'Иван'),
      ],
      assistants: [
        Assistant(id: '2', name: 'Петр'),
      ],
      procedureKinds: [
        ProcedureKind(
          id: '1',
          patternId: ProcedureKindPatterns.curated.patternId,
          name: 'Бочка',
          capacity: 6,
          participantBusyTime: 30,
          assistantBusyTime: 10,
          resourceBusyTime: 5,
        ),
      ],
      workdays: [
        Workday(
          id: '1',
          name: 'День А',
          calendarDate: DateTime(2026, 7, 11),
        ),
      ],
      procedureSessions: [
        ProcedureSessionRaw(
          id: '1',
          dayId: '1',
          participantId: '1',
          startTime: '09:00',
          procedureKindId: '1',
          assistantId: '2',
        ),
      ],
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();

    expect(find.text('09:00'), findsOneWidget);
    expect(find.text('09:30'), findsOneWidget);

    await _doubleMouseClick(
      tester,
      find.byKey(const Key('procedure_session_row_1')),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('procedure_session_edit_dialog')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('procedure_session_hour_field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('procedure_session_minute_field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('30').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('procedure_session_save_button')));
    await tester.pumpAndSettle();

    expect(find.text('10:30'), findsOneWidget);
    expect(find.text('11:00'), findsOneWidget);
    expect(
      context.procedureSessionsRepository.sessions.single.startTime,
      '10:30',
    );

    await tester.tap(find.byKey(const Key('add_procedure_session_button')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<DropdownButtonFormField<String>>(
            find.byKey(const Key('procedure_session_hour_field')),
          )
          .initialValue,
      '10',
    );
    expect(
      tester
          .widget<DropdownButtonFormField<String>>(
            find.byKey(const Key('procedure_session_minute_field')),
          )
          .initialValue,
      '30',
    );
  });

  testWidgets(
      'procedure sessions blocks saving existing record outside configured start range',
      (tester) async {
    final context = _buildTestContext(
      participants: [
        Participant(id: '1', name: 'Иван'),
      ],
      assistants: [
        Assistant(id: '2', name: 'Петр'),
      ],
      procedureKinds: [
        ProcedureKind(
          id: '1',
          patternId: ProcedureKindPatterns.curated.patternId,
          name: 'Бочка',
          capacity: 6,
          participantBusyTime: 30,
          assistantBusyTime: 10,
          resourceBusyTime: 5,
        ),
      ],
      workdays: [
        Workday(
          id: '1',
          name: 'День А',
          calendarDate: DateTime(2026, 7, 11),
        ),
      ],
      procedureSessions: [
        ProcedureSessionRaw(
          id: '1',
          dayId: '1',
          participantId: '1',
          startTime: '09:00',
          procedureKindId: '1',
          assistantId: '2',
        ),
      ],
      programSettings: const ProgramSettings(
        minimumTime: ProgramSettingsTime(hour: 10, minute: 0),
        maximumTime: ProgramSettingsTime(hour: 18, minute: 0),
      ),
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();

    await _doubleMouseClick(
      tester,
      find.byKey(const Key('procedure_session_row_1')),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('procedure_session_schedule_hint')),
      findsNothing,
    );

    await tester.tap(find.byKey(const Key('procedure_session_save_button')));
    await tester.pumpAndSettle();

    expect(
      find.text('Процедура начинается раньше минимального времени 10:00.'),
      findsOneWidget,
    );
    expect(
        context.procedureSessionsRepository.sessions.single.startTime, '09:00');
  });

  testWidgets(
    'procedure sessions row becomes selected on mouse down before tap completes',
    (tester) async {
      final context = _buildTestContext(
        participants: [
          Participant(id: '1', name: 'Иван'),
        ],
        assistants: [
          Assistant(id: '2', name: 'Петр'),
        ],
        procedureKinds: [
          ProcedureKind(
            id: '1',
            patternId: ProcedureKindPatterns.curated.patternId,
            name: 'Бочка',
            capacity: 6,
            participantBusyTime: 30,
            assistantBusyTime: 10,
            resourceBusyTime: 5,
          ),
        ],
        workdays: [
          Workday(
            id: '1',
            name: 'День А',
            calendarDate: DateTime(2026, 7, 11),
          ),
        ],
        procedureSessions: [
          ProcedureSessionRaw(
            id: '1',
            dayId: '1',
            participantId: '1',
            startTime: '09:00',
            procedureKindId: '1',
            assistantId: '2',
          ),
        ],
      );

      await tester.pumpWidget(BochkiScheduleApp(services: context.services));
      await tester.pumpAndSettle();

      final row = find.byKey(const Key('procedure_session_row_1'));
      final rowContent =
          find.byKey(const Key('procedure_session_row_content_1'));
      final gesture = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
        buttons: kPrimaryMouseButton,
      );
      final center = tester.getCenter(row);

      await gesture.addPointer(location: center);
      await gesture.moveTo(center);
      await tester.pump();
      await gesture.down(center);
      await tester.pump();

      final container = tester.widget<Container>(rowContent);
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.color, const Color(0xFFE7F1FB));
      expect(
        find.byKey(const Key('procedure_session_edit_dialog')),
        findsNothing,
      );

      await gesture.up();
      await gesture.removePointer();
      await tester.pump(const Duration(milliseconds: 50));
    },
  );

  testWidgets('procedure kinds dialog shows updated table headers', (
    tester,
  ) async {
    final context = _buildTestContext(
      procedureKinds: [
        ProcedureKind(
          id: '1',
          patternId: ProcedureKindPatterns.curated.patternId,
          name: 'Парение',
          capacity: 6,
          participantBusyTime: 30,
          assistantBusyTime: 10,
          resourceBusyTime: 5,
        ),
        ProcedureKind(
          id: '2',
          patternId: ProcedureKindPatterns.single.patternId,
          name: 'Бег',
          capacity: 1,
          participantBusyTime: 30,
        ),
        ProcedureKind(
          id: '3',
          patternId: ProcedureKindPatterns.grouped.patternId,
          name: 'Медитация',
          capacity: 8,
          participantBusyTime: 30,
        ),
      ],
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openProcedureKindsDialog(tester);

    final headerTexts = tester
        .widgetList<Text>(
          find.descendant(
            of: find.byKey(const Key('procedure_kinds_table_header')),
            matching: find.byType(Text),
          ),
        )
        .map((widget) => widget.data)
        .toList();

    expect(headerTexts, [
      '',
      'Название',
      'Тип',
      'емкость',
      't участн.',
      't ассист.',
      't ресурс.',
      '',
      '',
    ]);
    expect(find.byIcon(Icons.people_outline), findsOneWidget);
    expect(find.byIcon(Icons.person_outline), findsOneWidget);
    expect(find.byIcon(Icons.groups_outlined), findsOneWidget);
    expect(find.byTooltip('С сопровождением'), findsOneWidget);
    expect(find.byTooltip('Одиночная'), findsOneWidget);
    expect(find.byTooltip('Групповая'), findsOneWidget);
  });

  testWidgets('participants dialog supports create edit and delete', (
    tester,
  ) async {
    final context = _buildTestContext();

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openParticipantsDialog(tester);

    await tester.tap(find.byKey(const Key('participant_add_row')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('participant_name_field')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('participant_name_field')),
      '  Иван   Иванов  ',
    );
    await tester.tap(find.text('Участники (0)'));
    await tester.pumpAndSettle();

    expect(find.text('Иван Иванов'), findsOneWidget);
    expect(context.repository.participants.single.name, 'Иван Иванов');

    await tester.tap(find.byKey(const Key('participant_add_row')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('participant_name_field')),
      'Борис',
    );
    await tester.tap(find.text('Участники (1)'));
    await tester.pumpAndSettle();

    final firstRow = find.byKey(const Key('participant_row_1'));
    await tester.tap(firstRow);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('participant_name_field')),
      'Иван Петров',
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(find.text('Иван Петров'), findsOneWidget);
    expect(context.repository.participants.first.name, 'Иван Петров');

    final secondRow = find.byKey(const Key('participant_row_2'));
    await _mouseClick(tester, secondRow, buttons: kSecondaryMouseButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Удалить').last);
    await tester.pumpAndSettle();

    expect(
      context.repository.participants.map((participant) => participant.name),
      ['Иван Петров'],
    );
    expect(find.text('Участники (1)'), findsOneWidget);
  });

  testWidgets('assistants dialog supports create edit and delete', (
    tester,
  ) async {
    final context = _buildTestContext();

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openAssistantsDialog(tester);

    await tester.tap(find.byKey(const Key('assistant_add_row')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('assistant_name_field')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('assistant_name_field')),
      '  Иван   Сопровождающий  ',
    );
    await tester.tap(find.text('Сопровождающие (0)'));
    await tester.pumpAndSettle();

    expect(find.text('Иван Сопровождающий'), findsOneWidget);
    expect(context.assistantsRepository.assistants.single.name,
        'Иван Сопровождающий');

    await tester.tap(find.byKey(const Key('assistant_add_row')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('assistant_name_field')),
      'Борис',
    );
    await tester.tap(find.text('Сопровождающие (1)'));
    await tester.pumpAndSettle();

    final firstRow = find.byKey(const Key('assistant_row_1'));
    await tester.tap(firstRow);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('assistant_name_field')),
      'Иван Петров',
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(find.text('Иван Петров'), findsOneWidget);
    expect(context.assistantsRepository.assistants.first.name, 'Иван Петров');

    final secondRow = find.byKey(const Key('assistant_row_2'));
    await _mouseClick(tester, secondRow, buttons: kSecondaryMouseButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Удалить').last);
    await tester.pumpAndSettle();

    expect(
      context.assistantsRepository.assistants
          .map((assistant) => assistant.name),
      ['Иван Петров'],
    );
    expect(find.text('Сопровождающие (1)'), findsOneWidget);
  });

  testWidgets('procedure kinds dialog supports create edit and delete', (
    tester,
  ) async {
    final context = _buildTestContext();

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openProcedureKindsDialog(tester);

    await tester.tap(find.byKey(const Key('procedure_kind_add_button')));
    await tester.pumpAndSettle();
    expect(
        find.byKey(const Key('procedure_kind_create_dialog')), findsOneWidget);
    expect(
      tester
          .widget<TextField>(
            find.byKey(const Key('procedure_kind_short_name_field')),
          )
          .controller!
          .text,
      isEmpty,
    );
    await tester.tap(
      find.byKey(const Key('procedure_kind_use_capacity_restriction_field')),
    );
    await tester.pump();

    await tester.enterText(
      find.byKey(const Key('procedure_kind_name_field')),
      '  Баня   1  ',
    );
    await tester.enterText(
      find.byKey(const Key('procedure_kind_capacity_field')),
      '6',
    );
    await tester.enterText(
      find.byKey(const Key('procedure_kind_participant_busy_time_field')),
      '30',
    );
    await tester.enterText(
      find.byKey(const Key('procedure_kind_assistant_busy_time_field')),
      '10',
    );
    await tester.enterText(
      find.byKey(const Key('procedure_kind_resource_busy_time_field')),
      '5',
    );
    await tester.tap(find.text('Создать'));
    await tester.pumpAndSettle();

    expect(find.text('Баня 1'), findsOneWidget);
    expect(
        context.procedureKindsRepository.procedureKinds.single.name, 'Баня 1');
    expect(
      context.procedureKindsRepository.procedureKinds.single.shortName,
      'Баня 1',
    );

    await tester.tap(find.byKey(const Key('procedure_kind_edit_1')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(
            find.byKey(const Key('procedure_kind_short_name_field')),
          )
          .controller!
          .text,
      isEmpty,
    );
    await tester.enterText(
      find.byKey(const Key('procedure_kind_name_field')),
      'Медитация',
    );
    await tester.tap(find.byKey(const Key('procedure_kind_pattern_field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Групповая (медитация)').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    expect(find.text('Медитация'), findsOneWidget);
    expect(context.procedureKindsRepository.procedureKinds.single.patternId,
        ProcedureKindPatterns.grouped.patternId);
    expect(
      context.procedureKindsRepository.procedureKinds.single.shortName,
      'Медитация',
    );
    expect(
        context
            .procedureKindsRepository.procedureKinds.single.assistantBusyTime,
        30);

    await tester.tap(find.byKey(const Key('procedure_kind_delete_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Удалить').last);
    await tester.pumpAndSettle();

    expect(context.procedureKindsRepository.procedureKinds, isEmpty);
  });

  testWidgets('procedure kind deletion is blocked by assigned procedures', (
    tester,
  ) async {
    final context = _buildTestContext(
      procedureKinds: [
        ProcedureKind(
          id: '1',
          patternId: ProcedureKindPatterns.single.patternId,
          name: 'Бег',
          capacity: 1,
          participantBusyTime: 20,
        ),
      ],
      procedureSessions: [
        ProcedureSessionRaw(
          id: '2',
          dayId: '1',
          startTime: '10:00',
          procedureKindId: '1',
        ),
      ],
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openProcedureKindsDialog(tester);

    await tester.tap(find.byKey(const Key('procedure_kind_delete_1')));
    await tester.pumpAndSettle();

    expect(find.text('Невозможно удалить процедуру'), findsOneWidget);
    expect(find.textContaining('1 назначенная процедура'), findsOneWidget);
    expect(find.text('Понятно'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AlertDialog).last,
        matching: find.text('Удалить'),
      ),
      findsNothing,
    );
    expect(context.procedureKindsRepository.procedureKinds, hasLength(1));
  });

  testWidgets('procedure kind form uses compact two-column layout', (
    tester,
  ) async {
    final context = _buildTestContext();

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openProcedureKindsDialog(tester);

    await tester.tap(find.byKey(const Key('procedure_kind_add_button')));
    await tester.pumpAndSettle();

    final dialog = find.byKey(const Key('procedure_kind_create_dialog'));

    expect(
      find.descendant(of: dialog, matching: find.text('Тип процедуры')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dialog, matching: find.text('Название')),
      findsOneWidget,
    );
    expect(
        find.byKey(const Key('procedure_kind_use_capacity_restriction_field')),
        findsOneWidget);
    await tester.tap(
      find.byKey(const Key('procedure_kind_use_capacity_restriction_field')),
    );
    await tester.pump();
    expect(find.descendant(of: dialog, matching: find.text('Емкость')),
        findsOneWidget);
    expect(
      find.descendant(
        of: dialog,
        matching: find.text('Время участника (мин)'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: dialog,
        matching: find.text('Время сопровождающего (мин)'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dialog, matching: find.text('на время')),
      findsOneWidget,
    );

    final patternFieldWidth = tester
        .getSize(find.byKey(const Key('procedure_kind_pattern_field')))
        .width;
    final nameFieldWidth = tester
        .getSize(find.byKey(const Key('procedure_kind_name_field')))
        .width;
    final capacityFieldWidth = tester
        .getSize(find.byKey(const Key('procedure_kind_capacity_field')))
        .width;
    final participantTimeFieldWidth = tester
        .getSize(
          find.byKey(const Key('procedure_kind_participant_busy_time_field')),
        )
        .width;

    expect(nameFieldWidth, greaterThan(capacityFieldWidth));
    expect(patternFieldWidth, greaterThan(capacityFieldWidth));
    expect(capacityFieldWidth, equals(participantTimeFieldWidth));
  });

  testWidgets('procedure kind create form uses an empty time draft', (
    tester,
  ) async {
    final context = _buildTestContext();

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openProcedureKindsDialog(tester);

    await tester.tap(find.byKey(const Key('procedure_kind_add_button')));
    await tester.pumpAndSettle();

    expect(
        find.byKey(const Key('procedure_kind_capacity_field')), findsNothing);
    await tester.tap(
      find.byKey(const Key('procedure_kind_use_capacity_restriction_field')),
    );
    await tester.pump();
    for (final key in const [
      Key('procedure_kind_participant_busy_time_field'),
      Key('procedure_kind_assistant_busy_time_field'),
      Key('procedure_kind_resource_busy_time_field'),
    ]) {
      expect(tester.widget<TextField>(find.byKey(key)).controller!.text, '');
    }
  });

  testWidgets('procedure kind form restricts numeric values', (tester) async {
    final context = _buildTestContext(
      procedureKinds: [
        ProcedureKind(
          id: '1',
          patternId: ProcedureKindPatterns.curated.patternId,
          name: 'Парение',
          capacity: 1,
          participantBusyTime: 30,
          assistantBusyTime: 10,
          resourceBusyTime: 0,
        ),
        ProcedureKind(
          id: '2',
          patternId: ProcedureKindPatterns.single.patternId,
          name: 'Бег',
          capacity: 2,
          participantBusyTime: 20,
        ),
      ],
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openProcedureKindsDialog(tester);
    await tester.tap(find.byKey(const Key('procedure_kind_add_button')));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const Key('procedure_kind_use_capacity_restriction_field')),
    );
    await tester.pump();

    final capacity = find.byKey(const Key('procedure_kind_capacity_field'));
    await tester.enterText(capacity, '1abc');
    expect(tester.widget<TextField>(capacity).controller!.text, '1');
    await tester.enterText(capacity, '0');
    expect(tester.widget<TextField>(capacity).controller!.text, '0');
  });

  testWidgets(
      'workday fallback copies a clean schedule directly and returns to the list',
      (tester) async {
    final context = _buildTestContext(
      participants: [Participant(id: '2', name: 'Иван')],
      procedureKinds: [
        ProcedureKind(
            id: '3',
            patternId: 'single',
            name: 'Бочка',
            participantBusyTime: 30)
      ],
      workdays: [
        Workday(id: '10', name: 'Источник', calendarDate: DateTime(2026))
      ],
      procedureSessions: [
        ProcedureSessionRaw(
            id: '20',
            dayId: '10',
            clientId: '2',
            procedureKindId: '3',
            startTime: '10:00')
      ],
    );
    await tester.pumpWidget(BochkiScheduleApp(
        services: context.services, enableDesktopWindows: false));
    await tester.pumpAndSettle();
    await _openWorkdaysDialog(tester);
    await tester.tap(find.byKey(const Key('workday_add_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('На основе дня'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byKey(const Key('workday_create_dialog')),
        matching: find.byType(DropdownButton<String>)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Источник — 01.01.2026').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Создать').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('workday_create_dialog')), findsNothing);
    expect(find.byKey(const Key('workday_row_11')), findsOneWidget);
    expect(context.procedureSessionsRepository.sessions.map((s) => s.dayId),
        ['10', '11']);
  });

  testWidgets(
      'workdays dialog supports create edit delete and opens permutations', (
    tester,
  ) async {
    final context = _buildTestContext(
      workdays: [
        Workday(
          id: '1',
          name: 'День 1',
          calendarDate: DateTime(2026, 7, 11),
        ),
      ],
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openWorkdaysDialog(tester);

    await tester.tap(find.byKey(const Key('workday_add_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('workday_create_dialog')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('workday_name_field')),
        matching: find.text('День 2'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('workday_date_field')),
        matching: find.text('12.07.2026'),
      ),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const Key('workday_name_field')),
      '  День   22 ',
    );
    final dateField = find.byKey(const Key('workday_date_field'));
    expect(tester.widget<OutlinedButton>(dateField), isNotNull);
    await tester.tap(dateField);
    await tester.pumpAndSettle();
    expect(find.byType(CalendarDatePicker), findsOneWidget);
    await tester.tap(
      find
          .descendant(
            of: find.byType(DatePickerDialog),
            matching: find.byType(TextButton),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: dateField, matching: find.text('12.07.2026')),
      findsOneWidget,
    );

    await tester.tap(dateField);
    await tester.pumpAndSettle();
    await tester.tap(find.text('15').last);
    await tester.tap(find.text('ОК'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Создать').last);
    await tester.pumpAndSettle();

    expect(find.text('День 22'), findsOneWidget);
    expect(find.text('15.07.2026'), findsOneWidget);
    expect(context.workdaysRepository.workdays.last.name, 'День 22');

    await tester.tap(find.byKey(const Key('workday_edit_2')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('workday_name_field')),
      'День 3',
    );
    await tester.tap(find.byKey(const Key('workday_date_field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('16').last);
    await tester.tap(find.text('ОК'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    expect(find.text('День 3'), findsOneWidget);
    expect(find.text('16.07.2026'), findsOneWidget);
    expect(context.workdaysRepository.workdays.last.name, 'День 3');

    await tester.tap(find.byKey(const Key('workday_reorder_2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('workday_reorder_dialog')), findsOneWidget);
    expect(find.text('Перестановки: День 3'), findsOneWidget);
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();

    final row = find.byKey(const Key('workday_row_2'));
    await _doubleMouseClick(tester, row);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('workday_edit_dialog')), findsNothing);
    expect(find.descendant(of: row, matching: find.text('▶')), findsOneWidget);

    await _mouseClick(tester, row, buttons: kSecondaryMouseButton);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('workday_reorder_dialog')), findsNothing);

    await tester.ensureVisible(find.byKey(const Key('workday_delete_2')));
    await tester.tap(find.byKey(const Key('workday_delete_2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Продолжить'));
    await tester.pumpAndSettle();

    expect(
      context.workdaysRepository.workdays.map((workday) => workday.name),
      ['День 1'],
    );
  });

  testWidgets('single click opens inline edit for row', (
    tester,
  ) async {
    final context = _buildTestContext(
      participants: [
        Participant(id: '1', name: 'Анна'),
      ],
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openParticipantsDialog(tester);

    final row = find.byKey(const Key('participant_row_1'));
    await _mouseClick(tester, row);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('participant_name_field')), findsOneWidget);
  });

  testWidgets('row becomes selected on mouse down before tap completes', (
    tester,
  ) async {
    final context = _buildTestContext(
      participants: [
        Participant(id: '1', name: 'Анна'),
      ],
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openParticipantsDialog(tester);

    final row = find.byKey(const Key('participant_row_1'));
    final gesture = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
      buttons: kPrimaryMouseButton,
    );
    final center = tester.getCenter(row);

    await gesture.addPointer(location: center);
    await gesture.moveTo(center);
    await tester.pump();
    await gesture.down(center);
    await tester.pump();

    expect(find.descendant(of: row, matching: find.text('▶')), findsOneWidget);
    expect(find.byKey(const Key('participant_name_field')), findsNothing);

    await gesture.up();
    await gesture.removePointer();
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('enter commits edited row after inline edit starts',
      (tester) async {
    final context = _buildTestContext(
      participants: [
        Participant(id: '1', name: 'Анна'),
      ],
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openParticipantsDialog(tester);

    final row = find.byKey(const Key('participant_row_1'));
    await _doubleMouseClick(tester, row);

    await tester.enterText(
      find.byKey(const Key('participant_name_field')),
      'Анна Петрова',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('participant_name_field')), findsNothing);
    expect(find.text('Анна Петрова'), findsOneWidget);
    expect(context.repository.participants.single.name, 'Анна Петрова');
    expect(find.descendant(of: row, matching: find.text('▶')), findsOneWidget);
  });

  testWidgets('Ok saves edited participant and closes the dialog',
      (tester) async {
    final context = _buildTestContext(
      participants: [Participant(id: '1', name: 'Анна')],
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openParticipantsDialog(tester);
    await _doubleMouseClick(tester, find.byKey(const Key('participant_row_1')));
    await tester.enterText(
      find.byKey(const Key('participant_name_field')),
      'Анна Петрова',
    );

    await tester.tap(find.text('Ok'));
    await tester.pumpAndSettle();

    expect(context.repository.participants.single.name, 'Анна Петрова');
    expect(
        find.byKey(const Key('participants_directory_dialog')), findsNothing);
  });

  testWidgets('Ok keeps participant dialog open when saving fails',
      (tester) async {
    final context = _buildTestContext(
      participants: [
        Participant(id: '1', name: 'Анна'),
        Participant(id: '2', name: 'Борис'),
      ],
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openParticipantsDialog(tester);
    await _doubleMouseClick(tester, find.byKey(const Key('participant_row_1')));
    await tester.enterText(
      find.byKey(const Key('participant_name_field')),
      'Борис',
    );

    await tester.tap(find.text('Ok'));
    await tester.pumpAndSettle();

    expect(
        find.byKey(const Key('participants_directory_dialog')), findsOneWidget);
    expect(find.byKey(const Key('participant_name_field')), findsOneWidget);
    expect(find.text('Участник с таким именем уже есть.'), findsOneWidget);
  });

  testWidgets('Ok cancels an empty new participant row', (tester) async {
    final context = _buildTestContext();

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openParticipantsDialog(tester);
    await tester.tap(find.byKey(const Key('participant_add_row')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ok'));
    await tester.pumpAndSettle();

    expect(context.repository.participants, isEmpty);
    expect(
        find.byKey(const Key('participants_directory_dialog')), findsNothing);
  });

  testWidgets('Ok saves edited assistant and closes the dialog',
      (tester) async {
    final context = _buildTestContext(
      assistants: [Assistant(id: '1', name: 'Иван')],
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openAssistantsDialog(tester);
    await _doubleMouseClick(tester, find.byKey(const Key('assistant_row_1')));
    await tester.enterText(
      find.byKey(const Key('assistant_name_field')),
      'Иван Петров',
    );

    await tester.tap(find.text('Ok'));
    await tester.pumpAndSettle();

    expect(context.assistantsRepository.assistants.single.name, 'Иван Петров');
    expect(find.byKey(const Key('assistants_directory_dialog')), findsNothing);
  });

  testWidgets('empty add row is cancelled on click outside', (tester) async {
    final context = _buildTestContext();

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openParticipantsDialog(tester);

    await tester.tap(find.byKey(const Key('participant_add_row')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('participant_name_field')), findsOneWidget);

    await tester.tap(find.text('Участники (0)'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('participant_name_field')), findsNothing);
    expect(context.repository.participants, isEmpty);
    expect(find.text('Введите имя участника.'), findsNothing);
  });

  testWidgets('double click opens inline edit for row', (tester) async {
    final context = _buildTestContext(
      participants: [
        Participant(id: '1', name: 'Анна'),
      ],
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openParticipantsDialog(tester);

    await _doubleMouseClick(
      tester,
      find.byKey(const Key('participant_row_1')),
    );

    expect(find.byKey(const Key('participant_name_field')), findsOneWidget);
  });

  testWidgets('escape rolls back dirty existing row', (tester) async {
    final context = _buildTestContext(
      participants: [
        Participant(id: '1', name: 'Анна'),
      ],
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openParticipantsDialog(tester);

    await _doubleMouseClick(
      tester,
      find.byKey(const Key('participant_row_1')),
    );
    await tester.enterText(
      find.byKey(const Key('participant_name_field')),
      'Анна Петрова',
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('participant_name_field')), findsNothing);
    expect(find.text('Анна'), findsOneWidget);
    expect(context.repository.participants.single.name, 'Анна');
  });

  testWidgets('arrow navigation selects edge rows from no selection', (
    tester,
  ) async {
    final context = _buildTestContext(
      participants: [
        Participant(id: '1', name: 'Анна'),
        Participant(id: '2', name: 'Борис'),
      ],
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openParticipantsDialog(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();

    final firstRow = find.byKey(const Key('participant_row_1'));
    expect(find.descendant(of: firstRow, matching: find.text('▶')),
        findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();

    final secondRow = find.byKey(const Key('participant_row_2'));
    expect(find.descendant(of: secondRow, matching: find.text('▶')),
        findsOneWidget);
  });

  testWidgets('context menu closes on escape without animation wait', (
    tester,
  ) async {
    final context = _buildTestContext(
      participants: [
        Participant(id: '1', name: 'Анна'),
      ],
    );

    await tester.pumpWidget(BochkiScheduleApp(services: context.services));
    await tester.pumpAndSettle();
    await _openParticipantsDialog(tester);

    final row = find.byKey(const Key('participant_row_1'));
    await _mouseClick(tester, row, buttons: kSecondaryMouseButton);
    await tester.pumpAndSettle();

    expect(find.text('Delete'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.text('Delete'), findsNothing);
    expect(find.descendant(of: row, matching: find.text('▶')), findsOneWidget);
  });
}

Future<void> _mouseClick(
  WidgetTester tester,
  Finder finder, {
  int buttons = kPrimaryMouseButton,
}) async {
  final gesture = await tester.createGesture(
    kind: PointerDeviceKind.mouse,
    buttons: buttons,
  );
  final center = tester.getCenter(finder);
  await gesture.addPointer(location: center);
  await gesture.moveTo(center);
  await tester.pump();
  await gesture.down(center);
  await gesture.up();
  await gesture.removePointer();
}

Future<void> _doubleMouseClick(
  WidgetTester tester,
  Finder finder,
) async {
  await _mouseClick(tester, finder);
  await tester.pump(const Duration(milliseconds: 50));
  await _mouseClick(tester, finder);
  await tester.pumpAndSettle();
}

Future<void> _openParticipantsDialog(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('directories_menu_button')));
  await tester.pumpAndSettle();
  await tester.tap(find.textContaining('Участники (').last);
  await tester.pumpAndSettle();
}

Future<void> _openAssistantsDialog(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('directories_menu_button')));
  await tester.pumpAndSettle();
  await tester.tap(find.textContaining('Сопровождающие (').last);
  await tester.pumpAndSettle();
}

Future<void> _openProcedureKindsDialog(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('directories_menu_button')));
  await tester.pumpAndSettle();
  await tester.tap(find.textContaining('Процедуры (').last);
  await tester.pumpAndSettle();
}

Future<void> _openWorkdaysDialog(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('directories_menu_button')));
  await tester.pumpAndSettle();
  await tester.tap(find.textContaining('Дни (').last);
  await tester.pumpAndSettle();
}

Future<void> _openProgramSettingsDialog(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('directories_menu_button')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Настройки').last);
  await tester.pumpAndSettle();
}

_TestContext _buildTestContext({
  bool enableFreeTime = false,
  List<Participant>? participants,
  List<Assistant>? assistants,
  List<ProcedureKind>? procedureKinds,
  List<Workday>? workdays,
  List<ProcedureSessionRaw>? procedureSessions,
  ProgramSettings? programSettings,
  PrintPresetParams? printPresetParams,
}) {
  final participantsRepository = _InMemoryParticipantsRepository(
    participants: participants,
  );
  final assistantsRepository = _InMemoryAssistantsRepository(
    assistants: assistants,
  );
  final procedureKindsRepository = _InMemoryProcedureKindsRepository(
    procedureKinds: procedureKinds,
  );
  final workdaysRepository = _InMemoryWorkdaysRepository(
    workdays: workdays,
  );
  final humansRepository = _InMemoryHumansRepository(
    participants: participantsRepository.participants,
    assistants: assistantsRepository.assistants,
  );
  final procedureSessionsRepository = _InMemoryProcedureSessionsRepository(
    sessions: procedureSessions,
  );
  final programSettingsRepository = _InMemoryProgramSettingsRepository(
    settings: programSettings ?? ProgramSettings.defaults,
  );
  final printPresetParamsRepository = _InMemoryPrintPresetParamsRepository(
    params: printPresetParams ?? PrintPresetParams.defaults,
  );
  final listProcedureSessionsUseCase = ListProcedureSessionsUseCase(
    procedureSessionsRepository,
  );
  final listRichProcedureSessionsUseCase = ListRichProcedureSessionsUseCase(
    listProcedureSessionsUseCase: listProcedureSessionsUseCase,
    listWorkdaysUseCase: ListWorkdaysUseCase(workdaysRepository),
    listHumansUseCase: ListHumansUseCase(humansRepository),
    listProcedureKindsUseCase:
        ListProcedureKindsUseCase(procedureKindsRepository),
    listAssistantsUseCase: ListAssistantsUseCase(assistantsRepository),
  );
  final appDataDirectory = Directory('/tmp/bochki_schedule_test');
  final printScheduleExporter = _FakePrintScheduleExporter();
  final documentOpener = _FakeDocumentOpener();
  final buildPrintScheduleDocumentUseCase = BuildPrintScheduleDocumentUseCase(
    listRichProcedureSessionsUseCase: listRichProcedureSessionsUseCase,
    listWorkdaysUseCase: ListWorkdaysUseCase(workdaysRepository),
  );
  final savePrintScheduleFileUseCase = SavePrintScheduleFileUseCase(
    updatePrintPresetParamsUseCase:
        UpdatePrintPresetParamsUseCase(printPresetParamsRepository),
    buildPrintScheduleDocumentUseCase: buildPrintScheduleDocumentUseCase,
    printScheduleExporter: printScheduleExporter,
    appDataDirectory: appDataDirectory,
  );
  final openPrintScheduleFileUseCase = OpenPrintScheduleFileUseCase(
    savePrintScheduleFileUseCase: savePrintScheduleFileUseCase,
    documentOpener: documentOpener,
  );

  return _TestContext(
    services: AppServices(
      appDataDirectory: appDataDirectory,
      uiSettingsRepository: UiSettingsRepository(
        file: File('${appDataDirectory.path}/ui_settings.json'),
        writer: const AtomicFileWriter(),
      ),
      logger: const _NoopLogger(),
      listHumansUseCase: ListHumansUseCase(humansRepository),
      listParticipantsUseCase: ListParticipantsUseCase(participantsRepository),
      createParticipantUseCase:
          CreateParticipantUseCase(participantsRepository),
      updateParticipantUseCase:
          UpdateParticipantUseCase(participantsRepository),
      deleteParticipantUseCase:
          DeleteParticipantUseCase(participantsRepository),
      listAssistantsUseCase: ListAssistantsUseCase(assistantsRepository),
      createAssistantUseCase: CreateAssistantUseCase(assistantsRepository),
      updateAssistantUseCase: UpdateAssistantUseCase(assistantsRepository),
      deleteAssistantUseCase: DeleteAssistantUseCase(assistantsRepository),
      listProcedureKindsUseCase:
          ListProcedureKindsUseCase(procedureKindsRepository),
      createProcedureKindUseCase:
          CreateProcedureKindUseCase(procedureKindsRepository),
      updateProcedureKindUseCase:
          UpdateProcedureKindUseCase(procedureKindsRepository),
      deleteProcedureKindUseCase: DeleteProcedureKindUseCase(
        procedureKindsRepository,
        procedureSessionsRepository: procedureSessionsRepository,
      ),
      listWorkdaysUseCase: ListWorkdaysUseCase(workdaysRepository),
      copyWorkdayUseCase: CreateWorkdayFromSourceUseCase(
          ListWorkdaysUseCase(workdaysRepository),
          ListProcedureSessionsWithConflictsUseCase(
              listRichProcedureSessionsUseCase:
                  listRichProcedureSessionsUseCase,
              getProgramSettingsUseCase:
                  GetProgramSettingsUseCase(programSettingsRepository)),
          _CopyRepository(workdaysRepository, procedureSessionsRepository)),
      createWorkdayUseCase: CreateWorkdayUseCase(workdaysRepository),
      updateWorkdayUseCase: UpdateWorkdayUseCase(workdaysRepository),
      deleteWorkdayUseCase: DeleteWorkdayUseCase(
        workdaysRepository,
        procedureSessionsRepository: procedureSessionsRepository,
      ),
      getPrintPresetParamsUseCase:
          GetPrintPresetParamsUseCase(printPresetParamsRepository),
      updatePrintPresetParamsUseCase:
          UpdatePrintPresetParamsUseCase(printPresetParamsRepository),
      savePrintScheduleFileUseCase: savePrintScheduleFileUseCase,
      openPrintScheduleFileUseCase: openPrintScheduleFileUseCase,
      getProgramSettingsUseCase:
          GetProgramSettingsUseCase(programSettingsRepository),
      updateProgramSettingsUseCase:
          UpdateProgramSettingsUseCase(programSettingsRepository),
      listProcedureSessionsUseCase: listProcedureSessionsUseCase,
      listRichProcedureSessionsUseCase: listRichProcedureSessionsUseCase,
      buildProcedureStatisticsTableUseCase:
          BuildProcedureStatisticsTableUseCase(
        listWorkdaysUseCase: ListWorkdaysUseCase(workdaysRepository),
        listHumansUseCase: ListHumansUseCase(humansRepository),
        listProcedureKindsUseCase:
            ListProcedureKindsUseCase(procedureKindsRepository),
        listRichProcedureSessionsUseCase: listRichProcedureSessionsUseCase,
      ),
      buildScheduleGapsUseCase: enableFreeTime
          ? BuildScheduleGapsUseCase(
              listWorkdaysUseCase: ListWorkdaysUseCase(workdaysRepository),
              listHumansUseCase: ListHumansUseCase(humansRepository),
              listProcedureKindsUseCase:
                  ListProcedureKindsUseCase(procedureKindsRepository),
              listProcedureSessionsUseCase: listProcedureSessionsUseCase,
              getProgramSettingsUseCase:
                  GetProgramSettingsUseCase(programSettingsRepository),
            )
          : null,
      listProcedureSessionsWithConflictsUseCase:
          ListProcedureSessionsWithConflictsUseCase(
        listRichProcedureSessionsUseCase: listRichProcedureSessionsUseCase,
        getProgramSettingsUseCase:
            GetProgramSettingsUseCase(programSettingsRepository),
      ),
      createProcedureSessionUseCase: CreateProcedureSessionUseCase(
        procedureSessionsRepository,
        workdaysRepository: workdaysRepository,
        humansRepository: humansRepository,
        procedureKindsRepository: procedureKindsRepository,
        assistantsRepository: assistantsRepository,
        programSettingsRepository: programSettingsRepository,
      ),
      updateProcedureSessionUseCase: UpdateProcedureSessionUseCase(
        procedureSessionsRepository,
        workdaysRepository: workdaysRepository,
        humansRepository: humansRepository,
        procedureKindsRepository: procedureKindsRepository,
        assistantsRepository: assistantsRepository,
        programSettingsRepository: programSettingsRepository,
      ),
      deleteProcedureSessionUseCase:
          DeleteProcedureSessionUseCase(procedureSessionsRepository),
      clearProcedureSessionsUseCase:
          ClearProcedureSessionsUseCase(procedureSessionsRepository),
      flushPending: _noopAsync,
      shutdown: _noopAsync,
    ),
    repository: participantsRepository,
    assistantsRepository: assistantsRepository,
    procedureKindsRepository: procedureKindsRepository,
    workdaysRepository: workdaysRepository,
    programSettingsRepository: programSettingsRepository,
    printPresetParamsRepository: printPresetParamsRepository,
    procedureSessionsRepository: procedureSessionsRepository,
    printScheduleExporter: printScheduleExporter,
    documentOpener: documentOpener,
  );
}

Future<void> _noopAsync() async {}

final class _TestContext {
  const _TestContext({
    required this.services,
    required this.repository,
    required this.assistantsRepository,
    required this.procedureKindsRepository,
    required this.workdaysRepository,
    required this.programSettingsRepository,
    required this.printPresetParamsRepository,
    required this.procedureSessionsRepository,
    required this.printScheduleExporter,
    required this.documentOpener,
  });

  final AppServices services;
  final _InMemoryParticipantsRepository repository;
  final _InMemoryAssistantsRepository assistantsRepository;
  final _InMemoryProcedureKindsRepository procedureKindsRepository;
  final _InMemoryWorkdaysRepository workdaysRepository;
  final _InMemoryProgramSettingsRepository programSettingsRepository;
  final _InMemoryPrintPresetParamsRepository printPresetParamsRepository;
  final _InMemoryProcedureSessionsRepository procedureSessionsRepository;
  final _FakePrintScheduleExporter printScheduleExporter;
  final _FakeDocumentOpener documentOpener;
}

final class _InMemoryProgramSettingsRepository
    implements ProgramSettingsRepository {
  _InMemoryProgramSettingsRepository({
    required ProgramSettings settings,
  }) : _settings = settings;

  ProgramSettings _settings;

  ProgramSettings get settings => _settings;

  @override
  Future<ProgramSettings> get() async => _settings;

  @override
  Future<ProgramSettings> update(ProgramSettings settings) async {
    _settings = settings;
    return _settings;
  }
}

final class _InMemoryPrintPresetParamsRepository
    implements PrintPresetParamsRepository {
  _InMemoryPrintPresetParamsRepository({
    required PrintPresetParams params,
  }) : _params = params;

  PrintPresetParams _params;

  PrintPresetParams get params => _params;

  @override
  Future<PrintPresetParams> get() async => _params;

  @override
  Future<PrintPresetParams> update(PrintPresetParams params) async {
    _params = params;
    return _params;
  }
}

final class _NoopLogger implements AppLogger {
  const _NoopLogger();

  @override
  Future<void> error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) async {}

  @override
  Future<void> info(String message) async {}
}

final class _FakePrintScheduleExporter implements PrintScheduleExporter {
  int callCount = 0;
  PrintScheduleDocument? lastDocument;
  Directory? lastOutputDirectory;

  @override
  Future<File> export({
    required PrintScheduleDocument document,
    required Directory outputDirectory,
  }) async {
    callCount += 1;
    lastDocument = document;
    lastOutputDirectory = outputDirectory;
    return File('${outputDirectory.path}/test.docx');
  }
}

final class _FakeDocumentOpener implements DocumentOpener {
  int callCount = 0;
  File? lastFile;

  @override
  Future<void> open(File file) async {
    callCount += 1;
    lastFile = file;
  }
}

final class _InMemoryHumansRepository implements HumansRepository {
  _InMemoryHumansRepository({
    required List<Participant> participants,
    required List<Assistant> assistants,
  }) : _humans = [
          for (final participant in participants)
            Human(
              id: participant.id,
              name: participant.name,
              isParticipant: true,
              isAssistant: assistants.any(
                (assistant) => assistant.id == participant.id,
              ),
            ),
          for (final assistant in assistants)
            if (!participants
                .any((participant) => participant.id == assistant.id))
              Human(
                id: assistant.id,
                name: assistant.name,
                isParticipant: false,
                isAssistant: true,
              ),
        ];

  final List<Human> _humans;

  @override
  Future<Human> create({
    required String name,
    required bool isParticipant,
    required bool isAssistant,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> delete(String humanId) async {}

  @override
  Future<List<Human>> list() async => [..._humans];

  @override
  Future<Human> update(Human human) async => human;
}

final class _InMemoryProcedureSessionsRepository
    implements ProcedureSessionsRepository {
  _InMemoryProcedureSessionsRepository({
    List<ProcedureSessionRaw>? sessions,
  }) : _sessions = [...?sessions] {
    if (_sessions.isNotEmpty) {
      final maxId = _sessions
          .map((entry) => int.parse(entry.id))
          .reduce((left, right) => left > right ? left : right);
      _nextId = maxId + 1;
    }
  }

  final List<ProcedureSessionRaw> _sessions;

  @override
  Future<int> clearAll() async {
    final sessions = await list();
    for (final session in sessions) {
      await delete(session.id);
    }
    return sessions.length;
  }

  @override
  Future<void> updateMany(List<ProcedureSessionRaw> sessions) async {
    for (final session in sessions) {
      await update(session);
    }
  }

  int _nextId = 1;

  List<ProcedureSessionRaw> get sessions => List.unmodifiable(_sessions);

  @override
  Future<ProcedureSessionRaw> create(
      ProcedureSessionRaw procedureSession) async {
    final created = procedureSession.copyWith(id: (_nextId++).toString());
    _sessions.add(created);
    return created;
  }

  @override
  Future<void> delete(String procedureSessionId) async {
    _sessions.removeWhere((entry) => entry.id == procedureSessionId);
  }

  @override
  Future<List<ProcedureSessionRaw>> list() async => [..._sessions];

  @override
  Future<ProcedureSessionRaw> update(
      ProcedureSessionRaw procedureSession) async {
    final index =
        _sessions.indexWhere((entry) => entry.id == procedureSession.id);
    if (index != -1) {
      _sessions[index] = procedureSession;
    }
    return procedureSession;
  }
}

final class _InMemoryParticipantsRepository implements ParticipantsRepository {
  _InMemoryParticipantsRepository({
    List<Participant>? participants,
  }) : _participants = [...?participants] {
    if (_participants.isNotEmpty) {
      final maxId = _participants
          .map((participant) => int.parse(participant.id))
          .reduce((left, right) => left > right ? left : right);
      _nextId = maxId + 1;
    }
  }

  final List<Participant> _participants;
  int _nextId = 1;

  @override
  Future<Participant> create({
    required String name,
  }) async {
    final participant = Participant(
      id: (_nextId++).toString(),
      name: name,
    );
    _participants.add(participant);
    return participant;
  }

  @override
  Future<void> delete(String participantId) async {
    _participants.removeWhere((participant) => participant.id == participantId);
  }

  List<Participant> get participants =>
      List<Participant>.unmodifiable(_participants);

  @override
  Future<List<Participant>> list() async {
    return [..._participants];
  }

  @override
  Future<Participant> update(Participant participant) async {
    final index = _participants.indexWhere(
      (candidate) => candidate.id == participant.id,
    );
    if (index != -1) {
      _participants[index] = participant;
    }
    return participant;
  }
}

final class _InMemoryAssistantsRepository implements AssistantsRepository {
  _InMemoryAssistantsRepository({
    List<Assistant>? assistants,
  }) : _assistants = [...?assistants] {
    if (_assistants.isNotEmpty) {
      final maxId = _assistants
          .map((assistant) => int.parse(assistant.id))
          .reduce((left, right) => left > right ? left : right);
      _nextId = maxId + 1;
    }
  }

  final List<Assistant> _assistants;
  int _nextId = 1;

  @override
  Future<Assistant> create({
    required String name,
  }) async {
    final assistant = Assistant(
      id: (_nextId++).toString(),
      name: name,
    );
    _assistants.add(assistant);
    return assistant;
  }

  @override
  Future<void> delete(String assistantId) async {
    _assistants.removeWhere((assistant) => assistant.id == assistantId);
  }

  @override
  Future<List<Assistant>> list() async {
    return [..._assistants];
  }

  List<Assistant> get assistants => List<Assistant>.unmodifiable(_assistants);

  @override
  Future<Assistant> update(Assistant assistant) async {
    final index = _assistants.indexWhere(
      (candidate) => candidate.id == assistant.id,
    );
    if (index != -1) {
      _assistants[index] = assistant;
    }
    return assistant;
  }
}

final class _InMemoryProcedureKindsRepository
    implements ProcedureKindsRepository {
  _InMemoryProcedureKindsRepository({
    List<ProcedureKind>? procedureKinds,
  }) : _procedureKinds = [...?procedureKinds] {
    if (_procedureKinds.isNotEmpty) {
      final maxId = _procedureKinds
          .map((procedureKind) => int.parse(procedureKind.id))
          .reduce((left, right) => left > right ? left : right);
      _nextId = maxId + 1;
    }
  }

  final List<ProcedureKind> _procedureKinds;
  int _nextId = 1;

  List<ProcedureKind> get procedureKinds =>
      List<ProcedureKind>.unmodifiable(_procedureKinds);

  @override
  Future<ProcedureKind> create(ProcedureKind procedureKind) async {
    final createdProcedureKind = procedureKind
        .copyWith(
          id: (_nextId++).toString(),
        )
        .sanitizedForPersistence();
    _procedureKinds.add(createdProcedureKind);
    return createdProcedureKind;
  }

  @override
  Future<void> delete(String procedureKindId) async {
    _procedureKinds.removeWhere(
      (procedureKind) => procedureKind.id == procedureKindId,
    );
  }

  @override
  Future<List<ProcedureKind>> list() async {
    return [..._procedureKinds];
  }

  @override
  Future<ProcedureKind> update(ProcedureKind procedureKind) async {
    final index = _procedureKinds.indexWhere(
      (candidate) => candidate.id == procedureKind.id,
    );
    if (index != -1) {
      _procedureKinds[index] = procedureKind.sanitizedForPersistence();
    }
    return procedureKind.sanitizedForPersistence();
  }
}

final class _CopyRepository implements WorkdayCopyRepository {
  _CopyRepository(this.days, this.sessions);
  final _InMemoryWorkdaysRepository days;
  final _InMemoryProcedureSessionsRepository sessions;
  @override
  Workday createWithSessions(Workday day, List<ProcedureSessionRaw> rows) {
    final created = day.copyWith(id: (days._nextId++).toString());
    days._workdays.add(created);
    for (final row in rows) {
      sessions._sessions.add(
          row.copyWith(id: (sessions._nextId++).toString(), dayId: created.id));
    }
    return created;
  }
}

final class _InMemoryWorkdaysRepository implements WorkdaysRepository {
  _InMemoryWorkdaysRepository({
    List<Workday>? workdays,
  }) : _workdays = [...?workdays] {
    if (_workdays.isNotEmpty) {
      final maxId = _workdays
          .map((workday) => int.parse(workday.id))
          .reduce((left, right) => left > right ? left : right);
      _nextId = maxId + 1;
    }
  }

  final List<Workday> _workdays;
  int _nextId = 1;

  List<Workday> get workdays => List<Workday>.unmodifiable(_workdays);

  @override
  Future<Workday> create(Workday workday) async {
    final createdWorkday = workday.copyWith(
      id: (_nextId++).toString(),
    );
    _workdays.add(createdWorkday);
    return createdWorkday;
  }

  @override
  Future<void> delete(String workdayId) async {
    _workdays.removeWhere((workday) => workday.id == workdayId);
  }

  @override
  Future<List<Workday>> list() async {
    return [..._workdays];
  }

  @override
  Future<Workday> update(Workday workday) async {
    final index = _workdays.indexWhere(
      (candidate) => candidate.id == workday.id,
    );
    if (index != -1) {
      _workdays[index] = workday;
    }
    return workday;
  }
}
