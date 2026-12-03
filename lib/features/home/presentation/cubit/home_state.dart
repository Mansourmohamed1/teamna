
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';

abstract class HomeState {}

class HomeInitial extends HomeState {}

class HomeLoading extends HomeState {}

class HomeLoaded extends HomeState {
  final HomeSummaryEntity summary;

  HomeLoaded(this.summary);
}

class HomeError extends HomeState {
  final String message;

  HomeError(this.message);
}
