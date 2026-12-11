import 'package:equatable/equatable.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';

enum HomeApplicationFilter { all, pending, accepted, rejected }

abstract class HomeState extends Equatable {
  const HomeState();

  @override
  List<Object?> get props => [];
}

class HomeInitial extends HomeState {
  const HomeInitial();
}

class HomeLoading extends HomeState {
  const HomeLoading();
}

class HomeLoaded extends HomeState {
  const HomeLoaded(
    this.summary, {
    this.isRefreshing = false,
    this.applicationFilter = HomeApplicationFilter.all,
    this.activityLimit = 5,
  });

  final HomeSummaryEntity summary;
  final bool isRefreshing;
  final HomeApplicationFilter applicationFilter;
  final int activityLimit;

  List<HomeApplicationItem> get filteredApplications {
    switch (applicationFilter) {
      case HomeApplicationFilter.all:
        return summary.applications;
      case HomeApplicationFilter.pending:
        return summary.applications
            .where((a) => a.status == HomeApplicationStatus.pending)
            .toList();
      case HomeApplicationFilter.accepted:
        return summary.applications
            .where((a) => a.status == HomeApplicationStatus.accepted)
            .toList();
      case HomeApplicationFilter.rejected:
        return summary.applications
            .where((a) => a.status == HomeApplicationStatus.rejected)
            .toList();
    }
  }

  HomeLoaded copyWith({
    HomeSummaryEntity? summary,
    bool? isRefreshing,
    HomeApplicationFilter? applicationFilter,
    int? activityLimit,
  }) {
    return HomeLoaded(
      summary ?? this.summary,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      applicationFilter: applicationFilter ?? this.applicationFilter,
      activityLimit: activityLimit ?? this.activityLimit,
    );
  }

  @override
  List<Object?> get props => [
    summary,
    isRefreshing,
    applicationFilter,
    activityLimit,
  ];
}

class HomeError extends HomeState {
  const HomeError(this.message, {this.previousSummary});

  final String message;
  final HomeSummaryEntity? previousSummary;

  @override
  List<Object?> get props => [message, previousSummary];
}
