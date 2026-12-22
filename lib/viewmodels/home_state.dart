import '../models/cycle_summary.dart';

sealed class HomeState {
  const HomeState();
}

class HomeLoading extends HomeState {
  const HomeLoading();
}

class HomeSuccess extends HomeState {
  const HomeSuccess(this.cycle);
  final CycleSummary cycle;
}

class HomeError extends HomeState {
  const HomeError(this.message);
  final String message;
}
