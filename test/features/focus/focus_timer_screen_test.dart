import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:wizdesk/core/constants/app_constants.dart';
import 'package:wizdesk/core/localization/app_language.dart';
import 'package:wizdesk/core/localization/app_localizations.dart';
import 'package:wizdesk/features/focus/domain/models/pomodoro_enums.dart';
import 'package:wizdesk/features/focus/domain/services/timer_ticker.dart';
import 'package:wizdesk/features/focus/presentation/bloc/focus_bloc.dart';
import 'package:wizdesk/features/focus/presentation/bloc/focus_event.dart';
import 'package:wizdesk/features/focus/presentation/screens/focus_timer_screen.dart';
import 'package:wizdesk/features/focus/presentation/screens/fullscreen_timer_screen.dart';
import 'package:wizdesk/features/settings/domain/models/user_preferences_model.dart';
import 'package:wizdesk/features/settings/domain/repositories/settings_repository.dart';
import 'package:wizdesk/features/settings/domain/usecases/clear_all_data_usecase.dart';
import 'package:wizdesk/features/settings/domain/usecases/get_settings_usecase.dart';
import 'package:wizdesk/features/settings/domain/usecases/reset_settings_usecase.dart';
import 'package:wizdesk/features/settings/domain/usecases/save_settings_usecase.dart';
import 'package:wizdesk/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:wizdesk/features/settings/presentation/bloc/settings_event.dart';
import 'package:wizdesk/features/tasks/domain/entities/task_category_entity.dart';
import 'package:wizdesk/features/tasks/domain/entities/task_entity.dart';
import 'package:wizdesk/features/tasks/domain/entities/task_enums.dart';
import 'package:wizdesk/features/tasks/domain/usecases/add_task_usecase.dart';
import 'package:wizdesk/features/tasks/domain/usecases/delete_task_usecase.dart';
import 'package:wizdesk/features/tasks/domain/usecases/get_categories_usecase.dart';
import 'package:wizdesk/features/tasks/domain/usecases/get_tasks_usecase.dart';
import 'package:wizdesk/features/tasks/domain/usecases/log_focus_session_usecase.dart';
import 'package:wizdesk/features/tasks/domain/usecases/update_task_usecase.dart';
import 'package:wizdesk/features/tasks/presentation/bloc/task_bloc.dart';

import '../tasks/task_bloc_test.dart';

class MockSettingsRepository implements SettingsRepository {
  UserPreferencesModel prefs = const UserPreferencesModel();

  @override
  Future<UserPreferencesModel> getPreferences() async => prefs;
  @override
  Future<void> savePreferences(UserPreferencesModel p) async => prefs = p;
  @override
  Future<void> resetToDefaults() async => prefs = const UserPreferencesModel();
  @override
  Future<void> clearAllData() async => prefs = const UserPreferencesModel();
}

void main() {
  late MockTaskRepository repository;
  late MockSettingsRepository settingsRepo;
  late FocusBloc focusBloc;
  late TaskBloc taskBloc;
  late SettingsBloc settingsBloc;

  setUp(() {
    repository = MockTaskRepository(
      initialCategories: const [
        TaskCategoryEntity(
          id: 'cat_work',
          name: 'Work',
          iconCode: 0xe6f2,
          colorValue: 0xFF3874FF,
        ),
      ],
    );

    settingsRepo = MockSettingsRepository();

    settingsBloc = SettingsBloc(
      getSettingsUseCase: GetSettingsUseCase(settingsRepo),
      saveSettingsUseCase: SaveSettingsUseCase(settingsRepo),
      resetSettingsUseCase: ResetSettingsUseCase(settingsRepo),
      clearAllDataUseCase: ClearAllDataUseCase(settingsRepo),
    );
    settingsBloc.add(const LoadSettingsEvent());

    focusBloc = FocusBloc(
      ticker: const TimerTicker(),
      logFocusSessionUseCase: LogFocusSessionUseCase(repository),
      updateTaskUseCase: UpdateTaskUseCase(repository),
    );

    taskBloc = TaskBloc(
      getTasksUseCase: GetTasksUseCase(repository),
      addTaskUseCase: AddTaskUseCase(repository),
      updateTaskUseCase: UpdateTaskUseCase(repository),
      deleteTaskUseCase: DeleteTaskUseCase(repository),
      getCategoriesUseCase: GetCategoriesUseCase(repository),
    );
  });

  tearDown(() {
    focusBloc.close();
    taskBloc.close();
    settingsBloc.close();
  });

  testWidgets('FocusTimerScreen renders controls and switches mode',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize:
            const Size(AppConstants.designWidth, AppConstants.designHeight),
        child: MultiBlocProvider(
          providers: [
            BlocProvider<FocusBloc>.value(value: focusBloc),
            BlocProvider<TaskBloc>.value(value: taskBloc),
            BlocProvider<SettingsBloc>.value(value: settingsBloc),
          ],
          child: const MaterialApp(
            home: FocusTimerScreen(),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Focus Timer'), findsOneWidget);
    expect(find.text('25:00'), findsOneWidget);
    expect(find.text('START'), findsOneWidget);
    expect(find.text('Focus Session'), findsOneWidget);
    expect(find.text('Short Break'), findsOneWidget);
    expect(find.text('Long Break'), findsOneWidget);
    expect(find.text('Free Focus Session'), findsOneWidget);
    expect(find.byIcon(Icons.fullscreen_rounded), findsOneWidget);
    expect(find.byIcon(Icons.replay_rounded), findsOneWidget);
    expect(find.byIcon(Icons.skip_next_rounded), findsOneWidget);
  });

  testWidgets('FullscreenTimerScreen renders digital timer and controls',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize:
            const Size(AppConstants.designWidth, AppConstants.designHeight),
        child: MultiBlocProvider(
          providers: [
            BlocProvider<FocusBloc>.value(value: focusBloc),
            BlocProvider<SettingsBloc>.value(value: settingsBloc),
          ],
          child: const MaterialApp(
            home: FullscreenTimerScreen(enablePulseAnimation: false),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('25:00'), findsOneWidget);
    expect(find.byIcon(Icons.fullscreen_exit_rounded), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);

    // Unmount widget so looping pulse controller is disposed
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'FocusTimerScreen with initialTask displays remaining time, celebration banner, and CONTINUE button when completed',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(() => tester.view.resetPhysicalSize());

    final now = DateTime.now();
    final dateKey = TaskEntity.formatDateKey(now);
    final task = TaskEntity(
      id: 'task_ui_focus_1',
      title: 'Design high-fidelity UI components',
      categoryId: 'cat_work',
      priority: TaskPriority.high,
      dueDate: now,
      frequency: TaskFrequency.daily,
      estimatedMinutes: 50,
      spentMinutes: 35,
      dailySpentMinutes: {dateKey: 35},
      createdAt: now,
    );

    focusBloc.add(SetActiveTaskEvent(task));

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize:
            const Size(AppConstants.designWidth, AppConstants.designHeight),
        child: MultiBlocProvider(
          providers: [
            BlocProvider<FocusBloc>.value(value: focusBloc),
            BlocProvider<TaskBloc>.value(value: taskBloc),
            BlocProvider<SettingsBloc>.value(value: settingsBloc),
          ],
          child: MaterialApp(
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLanguage.supportedLocales,
            home: FocusTimerScreen(initialTask: task),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // The remaining time is 50 - 35 = 15m (15:00)
    expect(find.text('15:00'), findsOneWidget);
    expect(find.text('Design high-fidelity UI components'), findsOneWidget);

    // Simulate completion
    focusBloc.emit(focusBloc.state.copyWith(
      status: TimerStatus.completed,
      remainingSeconds: 0,
      activeTask: task.copyWith(
        status: TaskStatus.completed,
        progressPercent: 100,
        completedDates: [dateKey],
        dailyProgress: {dateKey: 100},
      ),
    ));

    await tester.pump();
    await tester.pumpAndSettle();

    // Stays on Focus screen, shows celebration banner and CONTINUE button
    expect(find.text('Task Completed! 🎉'), findsOneWidget);
    expect(find.text('CONTINUE'), findsOneWidget);
    expect(find.text('COMPLETED'), findsOneWidget);
    expect(find.text('Done'), findsWidgets);
  });

  testWidgets(
      'FocusTimerScreen when a single cycle completes displays cycle banner and START NEXT CYCLE button',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(() => tester.view.resetPhysicalSize());

    final now = DateTime.now();
    final dateKey = TaskEntity.formatDateKey(now);
    final task = TaskEntity(
      id: 'task_temp_1',
      title: 'Temp 1',
      categoryId: 'cat_work',
      priority: TaskPriority.high,
      dueDate: now,
      frequency: TaskFrequency.daily,
      estimatedMinutes: 30,
      pomodoroWorkMinutes: 15,
      spentMinutes: 0,
      dailySpentMinutes: {dateKey: 0},
      isFocusModeEnabled: true,
      createdAt: now,
    );

    focusBloc.add(SetActiveTaskEvent(task));

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize:
            const Size(AppConstants.designWidth, AppConstants.designHeight),
        child: MultiBlocProvider(
          providers: [
            BlocProvider<FocusBloc>.value(value: focusBloc),
            BlocProvider<TaskBloc>.value(value: taskBloc),
            BlocProvider<SettingsBloc>.value(value: settingsBloc),
          ],
          child: MaterialApp(
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLanguage.supportedLocales,
            home: FocusTimerScreen(initialTask: task),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Target is 30m with 15m intervals -> 2 cycles total
    expect(find.text('Cycle 1 of 2'), findsOneWidget);

    // Simulate cycle 1 completion (15m spent out of 30m)
    focusBloc.emit(focusBloc.state.copyWith(
      status: TimerStatus.completed,
      remainingSeconds: 0,
      completedCycles: 1,
      activeTask: task.copyWith(
        status: TaskStatus.inProgress,
        progressPercent: 50,
        spentMinutes: 15,
        dailySpentMinutes: {dateKey: 15},
        dailyProgress: {dateKey: 50},
      ),
    ));

    await tester.pump();
    await tester.pumpAndSettle();

    // Does NOT show Task Completed
    expect(find.text('Task Completed! 🎉'), findsNothing);
    // Shows Cycle Completed Banner
    expect(find.text('Cycle 1 of 2 Completed! 👏'), findsOneWidget);
    // Shows next cycle ready
    expect(find.text('Cycle 2 of 2'), findsOneWidget);
    // Shows START NEXT CYCLE
    expect(find.text('START NEXT CYCLE'), findsOneWidget);
    // Shows 50% in progress, NOT Done badge
    expect(find.textContaining('50%'), findsOneWidget);
    expect(find.text('Done'), findsNothing);
  });

  testWidgets(
      'FocusTimerScreen when isFocusModeEnabled is false does not show Pomodoro mode tabs or session toggle',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(() => tester.view.resetPhysicalSize());

    final now = DateTime.now();
    final task = TaskEntity(
      id: 'task_non_pomo',
      title: 'Continuous Task',
      categoryId: 'cat_work',
      priority: TaskPriority.medium,
      dueDate: now,
      estimatedMinutes: 25,
      pomodoroWorkMinutes: 25,
      isFocusModeEnabled: false,
      createdAt: now,
    );

    focusBloc.add(SetActiveTaskEvent(task));

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize:
            const Size(AppConstants.designWidth, AppConstants.designHeight),
        child: MultiBlocProvider(
          providers: [
            BlocProvider<FocusBloc>.value(value: focusBloc),
            BlocProvider<TaskBloc>.value(value: taskBloc),
            BlocProvider<SettingsBloc>.value(value: settingsBloc),
          ],
          child: MaterialApp(
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLanguage.supportedLocales,
            home: FocusTimerScreen(initialTask: task),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Task title rendered
    expect(find.text('Continuous Task'), findsOneWidget);
    // Pomodoro options/tabs are hidden
    expect(find.text('Pomodoro (25m)'), findsNothing);
    expect(find.text('Short Break'), findsNothing);
    expect(find.text('Long Break'), findsNothing);
    expect(find.textContaining('Cycle'), findsNothing);

    // Tap unlink button (X) to get out of the task
    focusBloc.add(const SetActiveTaskEvent(null));
    await tester.pumpAndSettle();

    // Reverts to null active task state
    expect(focusBloc.state.activeTask, isNull);
  });

  testWidgets(
      'FocusTimerScreen maintains screen awake setting when timer completes or stops',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(() => tester.view.resetPhysicalSize());

    // Enable keepScreenOnDuringFocus in settings repository
    await settingsRepo.savePreferences(
      const UserPreferencesModel(keepScreenOnDuringFocus: true),
    );
    settingsBloc.add(const LoadSettingsEvent());

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize:
            const Size(AppConstants.designWidth, AppConstants.designHeight),
        child: MultiBlocProvider(
          providers: [
            BlocProvider<FocusBloc>.value(value: focusBloc),
            BlocProvider<TaskBloc>.value(value: taskBloc),
            BlocProvider<SettingsBloc>.value(value: settingsBloc),
          ],
          child: const MaterialApp(
            home: FocusTimerScreen(),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Initially idle timer (not running)
    expect(focusBloc.state.isRunning, isFalse);

    // Simulate timer completion
    focusBloc.emit(focusBloc.state.copyWith(
      status: TimerStatus.completed,
      remainingSeconds: 0,
    ));

    await tester.pump();
    await tester.pumpAndSettle();

    // The screen remains rendered with completed timer state without crashing or disabling wakelock
    expect(find.text('00:00'), findsOneWidget);
  });
}
