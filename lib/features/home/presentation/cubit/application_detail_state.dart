import 'package:equatable/equatable.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';

abstract class ApplicationDetailState extends Equatable {
  const ApplicationDetailState();

  @override
  List<Object?> get props => [];
}

class ApplicationDetailInitial extends ApplicationDetailState {
  const ApplicationDetailInitial();
}

class ApplicationDetailLoading extends ApplicationDetailState {
  const ApplicationDetailLoading();
}

class ApplicationDetailLoaded extends ApplicationDetailState {
  const ApplicationDetailLoaded({
    required this.application,
    this.isCheckingWorkspace = false,
    this.workspaceResolution,
    this.workspaceMessage,
  });

  final HomeApplicationItem application;
  final bool isCheckingWorkspace;
  final ApplicationWorkspaceResolution? workspaceResolution;
  final String? workspaceMessage;

  ApplicationDetailLoaded copyWith({
    HomeApplicationItem? application,
    bool? isCheckingWorkspace,
    ApplicationWorkspaceResolution? workspaceResolution,
    bool clearWorkspaceResolution = false,
    String? workspaceMessage,
    bool clearWorkspaceMessage = false,
  }) {
    return ApplicationDetailLoaded(
      application: application ?? this.application,
      isCheckingWorkspace: isCheckingWorkspace ?? this.isCheckingWorkspace,
      workspaceResolution: clearWorkspaceResolution
          ? null
          : (workspaceResolution ?? this.workspaceResolution),
      workspaceMessage: clearWorkspaceMessage
          ? null
          : (workspaceMessage ?? this.workspaceMessage),
    );
  }

  @override
  List<Object?> get props => [
    application,
    isCheckingWorkspace,
    workspaceResolution,
    workspaceMessage,
  ];
}

class ApplicationDetailNotFound extends ApplicationDetailState {
  const ApplicationDetailNotFound();
}

class ApplicationDetailError extends ApplicationDetailState {
  const ApplicationDetailError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
