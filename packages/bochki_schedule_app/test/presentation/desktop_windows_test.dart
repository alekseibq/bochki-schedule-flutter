import 'dart:async';

import 'package:bochki_schedule_app/src/presentation/desktop_windows.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screen_retriever/screen_retriever.dart';

void main() {
  test('directory notifications target only windows that handle them', () {
    expect(
        receivesDirectoryChanges(DesktopWindowKind.dayPermutations), isFalse);
    expect(receivesDirectoryChanges(DesktopWindowKind.statisticsTotalSettings),
        isFalse);
    expect(
        receivesDirectoryChanges(DesktopWindowKind.accompanimentReportSettings),
        isFalse);
    expect(receivesDirectoryChanges(DesktopWindowKind.workdays), isTrue);
    expect(receivesDirectoryChanges(DesktopWindowKind.workdayEditor), isTrue);
  });

  testWidgets('child windows apply the persisted scale to their dialogs',
      (tester) async {
    await tester.pumpWidget(
      DesktopWindowUiScale(
        uiScale: 1.5,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Text(
              '${MediaQuery.textScalerOf(context).scale(10)}',
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('15.0'), findsOneWidget);
  });

  group('windowKindFromArguments', () {
    test('reads a statistics window argument', () {
      expect(
        windowKindFromArguments('{"kind":"procedureStatistics"}'),
        DesktopWindowKind.procedureStatistics,
      );
    });

    test('reads directory and editor window arguments', () {
      expect(
        windowKindFromArguments('{"kind":"participants"}'),
        DesktopWindowKind.participants,
      );
      expect(
        windowKindFromArguments('{"kind":"procedureKindEditor"}'),
        DesktopWindowKind.procedureKindEditor,
      );
    });

    test('treats invalid arguments as the main window', () {
      expect(windowKindFromArguments('invalid'), DesktopWindowKind.main);
    });

    test('reads a parent window ID when it is present', () {
      final descriptor = windowDescriptorFromArguments(
        '{"kind":"procedureKindEditor","parentWindowId":"directory",'
        '"ancestorWindowIds":["directory","main"]}',
      );

      expect(descriptor.kind, DesktopWindowKind.procedureKindEditor);
      expect(descriptor.parentWindowId, 'directory');
      expect(descriptor.ancestorWindowIds, ['directory', 'main']);
    });

    test('keeps ancestor window kinds for cycle prevention', () {
      final descriptor = windowDescriptorFromArguments(
        '{"kind":"procedureSession","ancestorWindowKinds":'
        '["procedureStatistics","main"]}',
      );

      expect(
        hasWindowAncestor(descriptor, DesktopWindowKind.procedureStatistics),
        isTrue,
      );
    });

    test('reads the startup UI scale for a child window', () {
      final descriptor = windowDescriptorFromArguments(
        '{"kind":"participants","uiScale":1.5}',
      );

      expect(descriptor.uiScale, 1.5);
    });
  });

  group('isBlockingChildWindow', () {
    test('does not let a hidden procedure form block its parent', () {
      expect(
        isBlockingChildWindow(
          kind: DesktopWindowKind.procedureSession,
          isProcedureSessionVisible: false,
        ),
        isFalse,
      );
    });

    test('blocks its parent again when the procedure form is shown', () {
      expect(
        isBlockingChildWindow(
          kind: DesktopWindowKind.procedureSession,
          isProcedureSessionVisible: true,
        ),
        isTrue,
      );
    });

    test('keeps other visible child windows modal', () {
      expect(
        isBlockingChildWindow(
          kind: DesktopWindowKind.procedureStatistics,
          isProcedureSessionVisible: false,
        ),
        isTrue,
      );
    });
  });

  group('shouldHideOnOrdinaryClose', () {
    test('hides every reusable child kind on an ordinary close', () {
      for (final kind in DesktopWindowKind.values
          .where((kind) => kind != DesktopWindowKind.main)) {
        expect(
          shouldHideOnOrdinaryClose(kind: kind, cascade: false),
          isTrue,
          reason: kind.name,
        );
      }
    });

    test('destroys a procedure-session window during a cascade close', () {
      expect(
        shouldHideOnOrdinaryClose(
          kind: DesktopWindowKind.procedureSession,
          cascade: true,
        ),
        isFalse,
      );
    });

    test('never hides the main window', () {
      expect(
        shouldHideOnOrdinaryClose(
          kind: DesktopWindowKind.main,
          cascade: false,
        ),
        isFalse,
      );
    });
  });

  group('DesktopChildWindowStateStore', () {
    test('blocks while a child is opening or visible', () {
      final store = DesktopChildWindowStateStore();

      store.update(
        DesktopWindowKind.procedureKinds,
        DesktopChildWindowState.opening,
      );
      expect(store.hasBlockingWindow, isTrue);

      store.update(
        DesktopWindowKind.procedureKinds,
        DesktopChildWindowState.visible,
      );
      expect(store.hasBlockingWindow, isTrue);
    });

    test('hidden children do not block but a visible descendant still does',
        () {
      final store = DesktopChildWindowStateStore();
      store.update(
        DesktopWindowKind.procedureKinds,
        DesktopChildWindowState.hidden,
      );
      store.update(
        DesktopWindowKind.procedureKindEditor,
        DesktopChildWindowState.visible,
      );

      expect(store.hasBlockingWindow, isTrue);

      store.update(
        DesktopWindowKind.procedureKindEditor,
        DesktopChildWindowState.hidden,
      );
      expect(store.hasBlockingWindow, isFalse);
    });

    test('closing children no longer keep the main UI modal', () {
      final store = DesktopChildWindowStateStore();
      store.update(
        DesktopWindowKind.workdays,
        DesktopChildWindowState.visible,
      );

      store.markAllClosing();

      expect(
          store[DesktopWindowKind.workdays], DesktopChildWindowState.closing);
      expect(store.hasBlockingWindow, isFalse);
    });
  });

  group('DesktopWindowOpenGate', () {
    test('shares one create operation between repeated opens', () async {
      final gate = DesktopWindowOpenGate<String>();
      final createResult = Completer<String>();
      var createCount = 0;

      Future<String> create() {
        createCount += 1;
        return createResult.future;
      }

      final first = gate.run(DesktopWindowKind.workdays, create);
      final second = gate.run(DesktopWindowKind.workdays, create);

      expect(identical(first, second), isTrue);
      expect(createCount, 1);
      expect(gate.isOpening(DesktopWindowKind.workdays), isTrue);

      createResult.complete('workdays-window');
      expect(await first, 'workdays-window');
      expect(await second, 'workdays-window');
      await Future<void>.delayed(Duration.zero);
      expect(gate.isOpening(DesktopWindowKind.workdays), isFalse);
    });

    test('releases a kind after create fails', () async {
      final gate = DesktopWindowOpenGate<String>();

      await expectLater(
        gate.run(
          DesktopWindowKind.participants,
          () async => throw StateError('create failed'),
        ),
        throwsStateError,
      );
      await Future<void>.delayed(Duration.zero);

      expect(
        await gate.run(
          DesktopWindowKind.participants,
          () async => 'retry-window',
        ),
        'retry-window',
      );
    });
  });

  group('DesktopWindowFeatureMethodDispatcher', () {
    test('routes a feature method through its scoped registration', () async {
      final dispatcher = DesktopWindowFeatureMethodDispatcher();
      expect(dispatcher.hasHandler, isFalse);
      final registration = dispatcher.register((call) async => call.arguments);

      expect(dispatcher.hasHandler, isTrue);

      expect(
        await dispatcher
            .dispatch(const MethodCall('directory_changed', 'days')),
        'days',
      );

      registration.dispose();

      expect(dispatcher.hasHandler, isFalse);
    });

    test('rejects a second feature handler for the same window', () {
      final dispatcher = DesktopWindowFeatureMethodDispatcher();
      dispatcher.register((_) async {});

      expect(
        () => dispatcher.register((_) async {}),
        throwsStateError,
      );
    });

    test('removes a handler when its registration is disposed', () async {
      final dispatcher = DesktopWindowFeatureMethodDispatcher();
      final registration = dispatcher.register((_) async => 'handled');

      registration.dispose();

      expect(
        () => dispatcher.dispatch(const MethodCall('directory_changed')),
        throwsA(isA<MissingPluginException>()),
      );
    });
  });

  group('focusFirstVisibleDirectChildWindow', () {
    test('shows and focuses the first available visible child', () async {
      final operations = <String>[];

      await focusFirstVisibleDirectChildWindow(
        visibleChildWindowIds: const ['missing', 'editor', 'other'],
        availableWindowIds: const ['main', 'editor', 'other'],
        show: (id) async => operations.add('show:$id'),
        focus: (id) async => operations.add('focus:$id'),
      );

      expect(operations, ['show:editor', 'focus:editor']);
    });

    test('keeps focus on the current window when no child is available',
        () async {
      final operations = <String>[];

      await focusFirstVisibleDirectChildWindow(
        visibleChildWindowIds: const ['stale-child'],
        availableWindowIds: const ['main'],
        show: (id) async => operations.add('show:$id'),
        focus: (id) async => operations.add('focus:$id'),
      );

      expect(operations, isEmpty);
    });

    test('does not select another child when activation fails', () async {
      final operations = <String>[];

      await focusFirstVisibleDirectChildWindow(
        visibleChildWindowIds: const ['editor', 'other'],
        availableWindowIds: const ['editor', 'other'],
        show: (id) async {
          operations.add('show:$id');
          throw StateError('editor disappeared');
        },
        focus: (id) async => operations.add('focus:$id'),
      );

      expect(operations, ['show:editor']);
    });
  });

  group('hideNativeWindowAfterReportingHidden', () {
    test('clears visibility before hiding the native window', () async {
      final operations = <String>[];

      await hideNativeWindowAfterReportingHidden(
        notifyVisibility: (visible) async => operations.add('visible:$visible'),
        hideNativeWindow: () async => operations.add('hide'),
      );

      expect(operations, ['visible:false', 'hide']);
    });

    test('does not re-show the child when parent receives focus during hide',
        () async {
      var visible = true;
      final operations = <String>[];
      await hideNativeWindowAfterReportingHidden(
        notifyVisibility: (value) async {
          visible = value;
          operations.add('visible:$value');
        },
        hideNativeWindow: () async {
          operations.add('hide');
          await focusFirstVisibleDirectChildWindow(
            visibleChildWindowIds: visible ? ['child'] : [],
            availableWindowIds: ['child'],
            show: (id) async => operations.add('show:$id'),
            focus: (id) async => operations.add('focus:$id'),
          );
        },
        activateParent: () async => operations.add('activate-parent'),
      );
      expect(operations, ['visible:false', 'hide', 'activate-parent']);
    });

    test('can leave an external document in focus after hiding', () async {
      final operations = <String>[];
      await hideNativeWindowAfterReportingHidden(
        notifyVisibility: (value) async => operations.add('visible:$value'),
        hideNativeWindow: () async => operations.add('hide'),
      );
      expect(operations, ['visible:false', 'hide']);
    });

    test('restores visibility when native hide fails', () async {
      final operations = <String>[];

      await expectLater(
        hideNativeWindowAfterReportingHidden(
          notifyVisibility: (visible) async =>
              operations.add('visible:$visible'),
          hideNativeWindow: () async {
            operations.add('hide');
            throw StateError('native hide failed');
          },
          activateParent: () async => operations.add('activate-parent'),
        ),
        throwsStateError,
      );

      expect(operations, ['visible:false', 'hide', 'visible:true']);
    });
  });

  group('mutateProcedureKindDirectory', () {
    test('deletes by ID without decoding a missing form entry', () async {
      final deletedIds = <String>[];

      await mutateProcedureKindDirectory(
        action: 'delete',
        id: 'procedure-1',
        entry: const {},
        create: (_) async {},
        update: (_) async {},
        delete: (id) async => deletedIds.add(id),
      );

      expect(deletedIds, ['procedure-1']);
    });

    test('passes curated times through a create command', () async {
      dynamic created;

      await mutateProcedureKindDirectory(
        action: 'create',
        id: null,
        entry: const {
          'patternId': 'curated',
          'name': 'Бочка',
          'shortName': 'Бочка',
          'capacity': 2,
          'participantBusyTime': 30,
          'assistantBusyTime': 10,
          'resourceBusyTime': 15,
        },
        create: (kind) async => created = kind,
        update: (_) async {},
        delete: (_) async {},
      );

      expect(created.id, 'new');
      expect(created.assistantBusyTime, 10);
      expect(created.resourceBusyTime, 15);
    });
  });

  group('descendantWindowIdsInCloseOrder', () {
    test('closes deepest descendants before their parents', () {
      expect(
        descendantWindowIdsInCloseOrder(
          parentWindowId: 'main',
          parentWindowIds: const {
            'directory': 'main',
            'editor': 'directory',
            'statistics': 'main',
          },
        ),
        ['editor', 'directory', 'statistics'],
      );
    });

    test('ignores windows outside the current window subtree', () {
      expect(
        descendantWindowIdsInCloseOrder(
          parentWindowId: 'main',
          parentWindowIds: const {'other-child': 'other-parent'},
        ),
        isEmpty,
      );
    });
  });

  group('requestDescendantWindowCloses', () {
    test('requests every descendant in close order', () async {
      final requestedIds = <String>[];

      requestDescendantWindowCloses(
        windowIds: const ['editor', 'directory'],
        requestClose: (id) async => requestedIds.add(id),
        onError: (_, __, ___) {},
      );

      expect(requestedIds, ['editor', 'directory']);
    });

    test('continues when a descendant has already disappeared', () async {
      final requestedIds = <String>[];
      final errors = <Object>[];

      requestDescendantWindowCloses(
        windowIds: const ['editor', 'directory'],
        requestClose: (id) async {
          requestedIds.add(id);
          if (id == 'editor') throw StateError('window not found');
        },
        onError: (_, error, __) => errors.add(error),
      );
      await Future<void>.delayed(Duration.zero);

      expect(requestedIds, ['editor', 'directory']);
      expect(errors, hasLength(1));
    });

    test('does not wait for an unresponsive descendant', () async {
      final requestedIds = <String>[];
      final neverCompletes = Completer<void>();

      requestDescendantWindowCloses(
        windowIds: const ['editor', 'directory'],
        requestClose: (id) {
          requestedIds.add(id);
          return id == 'editor' ? neverCompletes.future : Future<void>.value();
        },
        onError: (_, __, ___) {},
      );

      expect(requestedIds, ['editor', 'directory']);
    });
  });

  group('waitForDescendantWindowsToClose', () {
    test('waits for the complete cascade rather than one child at a time',
        () async {
      var poll = 0;

      final closed = await waitForDescendantWindowsToClose(
        descendantWindowIds: const {'directory', 'editor'},
        listWindowIds: () async {
          poll += 1;
          return poll == 1
              ? const ['main', 'directory', 'editor']
              : const ['main'];
        },
        timeout: const Duration(seconds: 1),
        pollInterval: Duration.zero,
      );

      expect(closed, isTrue);
      expect(poll, 2);
    });

    test('bounds a hung Windows window-list request', () async {
      final neverCompletes = Completer<Iterable<String>>();

      final closed = await waitForDescendantWindowsToClose(
        descendantWindowIds: const {'child'},
        listWindowIds: () => neverCompletes.future,
        timeout: const Duration(milliseconds: 20),
        pollInterval: const Duration(milliseconds: 1),
      );

      expect(closed, isFalse);
    });
  });

  group('closeWindowAfterSchedulingCleanup', () {
    test('closes natively without waiting for descendant or parent IPC',
        () async {
      final descendantClose = Completer<void>();
      final parentActivation = Completer<void>();
      var nativeCloseRequests = 0;

      await closeWindowAfterSchedulingCleanup(
        requestDescendantCloses: () => descendantClose.future,
        activateParent: () => parentActivation.future,
        closeNativeWindow: () async => nativeCloseRequests += 1,
        onCleanupError: (_, __) {},
      );

      expect(nativeCloseRequests, 1);
    });

    test('reports a cleanup failure without cancelling native close', () async {
      final cleanupErrors = <Object>[];
      var nativeCloseRequests = 0;

      await closeWindowAfterSchedulingCleanup(
        requestDescendantCloses: () async => throw StateError('stale child'),
        closeNativeWindow: () async => nativeCloseRequests += 1,
        onCleanupError: (error, _) => cleanupErrors.add(error),
      );
      await Future<void>.delayed(Duration.zero);

      expect(nativeCloseRequests, 1);
      expect(cleanupErrors, hasLength(1));
    });
  });

  group('child window placement', () {
    const primary = Display(
      id: 'primary',
      size: Size(1920, 1080),
      visiblePosition: Offset.zero,
      visibleSize: Size(1920, 1040),
    );
    const secondary = Display(
      id: 'secondary',
      size: Size(1600, 900),
      visiblePosition: Offset(1920, 0),
      visibleSize: Size(1600, 860),
    );

    test('selects the display containing the parent window center', () {
      expect(
        displayForParentBounds(
          primaryDisplay: primary,
          displays: const [primary, secondary],
          parentBounds: const Rect.fromLTWH(2100, 100, 800, 600),
        ),
        secondary,
      );
    });

    test('centers the child in the display work area', () {
      expect(
        centeredWindowPosition(
          workArea: displayWorkArea(secondary),
          windowSize: const Size(920, 640),
        ),
        const Offset(2260, 110),
      );
    });

    test('uses the primary display when parent bounds are unavailable', () {
      expect(
        displayForParentBounds(
          primaryDisplay: primary,
          displays: const [primary, secondary],
          parentBounds: null,
        ),
        primary,
      );
    });

    test('accepts restored bounds fully contained by a display work area', () {
      expect(
        windowBoundsFitAnyDisplay(
          bounds: const Rect.fromLTWH(2000, 100, 920, 640),
          displays: const [primary, secondary],
        ),
        isTrue,
      );
    });

    test('rejects restored bounds outside the available displays', () {
      expect(
        windowBoundsFitAnyDisplay(
          bounds: const Rect.fromLTWH(3500, 100, 920, 640),
          displays: const [primary, secondary],
        ),
        isFalse,
      );
    });
  });

  group('ChildWindowGeometryStore', () {
    test('keeps separate geometry for each child window kind', () {
      final store = ChildWindowGeometryStore();
      const sessionBounds = Rect.fromLTWH(10, 20, 900, 680);
      const statisticsBounds = Rect.fromLTWH(30, 40, 1080, 514);

      store.update(DesktopWindowKind.procedureSession, sessionBounds);
      store.update(DesktopWindowKind.procedureStatistics, statisticsBounds);

      expect(store[DesktopWindowKind.procedureSession], sessionBounds);
      expect(store[DesktopWindowKind.procedureStatistics], statisticsBounds);
      expect(store[DesktopWindowKind.freeTime], isNull);
    });
  });

  test('creates child windows hidden until their final bounds are ready', () {
    expect(
      childWindowConfiguration('{"kind":"participants"}').hiddenAtLaunch,
      isTrue,
    );
  });

  testWidgets('directory child content opens a localized date picker',
      (tester) async {
    await tester.pumpWidget(
      DirectoryChildWindowScaffold(
        title: 'Дни',
        absorbing: false,
        builder: (contentContext) => Center(
          child: FilledButton(
            onPressed: () => showDatePicker(
              context: contentContext,
              initialDate: DateTime(2026, 8, 25),
              firstDate: DateTime(1900),
              lastDate: DateTime(2100),
            ),
            child: const Text('Выбрать дату'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Выбрать дату'));
    await tester.pumpAndSettle();

    expect(find.byType(DatePickerDialog), findsOneWidget);
  });
}
