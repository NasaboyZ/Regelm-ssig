import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';

import '../dependencies.dart';
import '../models/cycle_summary.dart';
import '../repositories/tracking_repository.dart';
import '../services/appointment_reminders.dart';
import '../theme/tracking_design.dart';
import '../viewmodels/record_view_model.dart';
import 'cycle/recorded_cycles_view.dart';
import 'record/record_saved_view.dart';
import 'record/record_view.dart';
import '../services/cycle_calculation_service.dart';
import '../widgets/cycle/forecast_settings.dart';
import '../viewmodels/home_view_model.dart';
import '../widgets/bottom_navigation_bar.dart';
import '../viewmodels/cycle_history_view_model.dart';
import 'cycle/cycle_history_view.dart';
import '../widgets/cycle/cycle_summary_card.dart';
import 'home/home_view.dart';
import 'transfer/transfer_flow_view.dart';
import 'settings/settings_view.dart';

class MainView extends StatefulWidget {
  const MainView({
    super.key,
    this.trackingRepository,
    this.reminders,
    this.animateRecording = false,
  });
  final bool animateRecording;
  final TrackingRepository? trackingRepository;
  final AppointmentReminders? reminders;
  @override
  State<MainView> createState() => _MainViewState();
}

class _MainViewState extends State<MainView> with WidgetsBindingObserver {
  TrackingTab _selectedTab = TrackingTab.today;
  final _history = <Object>[];
  late final HomeViewModel _homeViewModel;
  late final CycleHistoryViewModel _cycleHistoryViewModel;
  Timer? _dayTimer;
  late final TrackingRepository _tracking;
  late final AppointmentReminders _reminders;
  @override
  void initState() {
    super.initState();
    configureDependencies();
    _tracking =
        widget.trackingRepository ?? GetIt.instance<TrackingRepository>();
    _reminders = widget.reminders ?? GetIt.instance<AppointmentReminders>();
    final calculator = GetIt.instance<CycleCalculationService>();
    _homeViewModel = HomeViewModel(
      repository: _tracking,
      calculator: calculator,
    );
    _cycleHistoryViewModel = CycleHistoryViewModel(
      repository: _tracking,
      calculator: calculator,
    );
    _homeViewModel.load();
    _cycleHistoryViewModel.load();
    WidgetsBinding.instance.addObserver(this);
    _scheduleDayRefresh();
  }

  void _scheduleDayRefresh() {
    _dayTimer?.cancel();
    final now = DateTime.now();
    _dayTimer = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      () {
        _homeViewModel.refresh();
        _cycleHistoryViewModel.refresh();
        _scheduleDayRefresh();
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _homeViewModel.refresh();
      _cycleHistoryViewModel.refresh();
      _scheduleDayRefresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dayTimer?.cancel();
    _homeViewModel.dispose();
    _cycleHistoryViewModel.dispose();
    super.dispose();
  }

  Future<void> _record([DateTime? date]) async {
    final viewModel = RecordViewModel(
      repository: _tracking,
      reminders: _reminders,
      date: date,
    );
    final route = MaterialPageRoute<void>(
      builder: (context) => RecordView(
        viewModel: viewModel,
        animate: widget.animateRecording,
        onFinished: (day) {
          final navigator = Navigator.of(context);
          if (day == null) {
            navigator.pop();
            return;
          }
          _selectTab(TrackingTab.today);
          navigator.pushReplacement<void, void>(
            MaterialPageRoute(builder: (_) => RecordSavedView(date: day)),
          );
        },
      ),
    );
    await Navigator.of(context).push(route);
    await route.completed;
    viewModel.dispose();
  }

  void _details() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: TrackingColors.paper,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ListenableBuilder(
            listenable: _homeViewModel,
            builder: (context, _) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CycleSummaryCard(
                  cycle: _homeViewModel.summary,
                  showCalculationDetails: true,
                ),
                const SizedBox(height: 16),
                ForecastSettings(viewModel: _homeViewModel),
                const SizedBox(height: 16),
                const Text(
                  'Kalenderprognosen bestätigen keinen Eisprung und sind nicht zur Verhütung geeignet.',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _selectTab(TrackingTab tab) => setState(() {
    _selectedTab = tab;
    if (tab == TrackingTab.history) _history.clear();
  });

  void _showHistory(Object destination) => setState(() {
    if (_selectedTab != TrackingTab.history) _history.clear();
    _selectedTab = TrackingTab.history;
    _history.add(destination);
  });

  void _backInHistory() => setState(_history.removeLast);

  void _showCalendar(DateTime date) {
    _cycleHistoryViewModel.selectMonth(date);
    _selectTab(TrackingTab.calendar);
  }

  void _showForecastCalendar() => _showCalendar(
    _homeViewModel.summary.predictedNextStart ?? _homeViewModel.summary.today,
  );

  Future<void> _transfer() async {
    final imported = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => TransferFlowView(repository: _tracking),
      ),
    );
    if (!mounted) return;
    _selectTab(TrackingTab.today);
    if (imported == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Übertragung abgeschlossen')),
      );
    }
  }

  void _settings() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(),
          body: SettingsView(
            trackingRepository: _tracking,
            reminders: _reminders,
          ),
        ),
      ),
    );
  }

  Widget _historyView() => ListenableBuilder(
    listenable: _cycleHistoryViewModel,
    builder: (context, _) {
      final summary = _cycleHistoryViewModel.summary;
      return switch (_history.lastOrNull) {
        CycleMetric metric => CycleAverageView(
          key: ValueKey(metric),
          summary: summary,
          metric: metric,
          onBack: _backInHistory,
          onCycle: _showHistory,
        ),
        RecordedCycle cycle => RecordedCycleView(
          key: ValueKey(cycle.start),
          cycle: cycle,
          summary: summary,
          onBack: _backInHistory,
          onCalendar: () => _showCalendar(cycle.start),
        ),
        _ => RecordedCyclesView(
          summary: summary,
          onCycle: _showHistory,
          onMetric: _showHistory,
          onSettings: _settings,
        ),
      };
    },
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _selectedTab != TrackingTab.history || _history.isEmpty,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop &&
          _selectedTab == TrackingTab.history &&
          _history.isNotEmpty) {
        _backInHistory();
      }
    },
    child: Scaffold(
      backgroundColor: TrackingColors.paper,
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _selectedTab.index,
          children: [
            HomeView(
              viewModel: _homeViewModel,
              onOpenCalendar: _showForecastCalendar,
              onRecord: _record,
              onRecordDay: _record,
              onDetails: _details,
              onOpenHistory: () => _selectTab(TrackingTab.history),
              onOpenCycle: _showHistory,
              onOpenAverage: _showHistory,
            ),
            CycleHistoryView(
              viewModel: _cycleHistoryViewModel,
              onRecordDay: _record,
            ),
            _historyView(),
          ],
        ),
      ),
      bottomNavigationBar: AppBottomNavigationBar(
        selectedTab: _selectedTab,
        onItemSelected: _selectTab,
        onTransfer: _transfer,
      ),
    ),
  );
}
