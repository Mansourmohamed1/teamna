part of 'workspace_management_cubit.dart';

class WorkspaceManagementState extends Equatable {
  const WorkspaceManagementState({
    this.loading = true,
    this.submitting = false,
    this.members = const [],
    this.applications = const [],
    this.handoffs = const [],
    this.error,
    this.successMessage,
  });
  final bool loading;
  final bool submitting;
  final List<ProjectMemberProfile> members;
  final List<ProjectApplicationModel> applications;
  final List<WorkspaceHandoff> handoffs;
  final String? error;
  final String? successMessage;
  WorkspaceManagementState copyWith({
    bool? loading,
    bool? submitting,
    List<ProjectMemberProfile>? members,
    List<ProjectApplicationModel>? applications,
    List<WorkspaceHandoff>? handoffs,
    String? error,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) => WorkspaceManagementState(
    loading: loading ?? this.loading,
    submitting: submitting ?? this.submitting,
    members: members ?? this.members,
    applications: applications ?? this.applications,
    handoffs: handoffs ?? this.handoffs,
    error: clearError ? null : error ?? this.error,
    successMessage: clearSuccess ? null : successMessage ?? this.successMessage,
  );
  @override
  List<Object?> get props => [
    loading,
    submitting,
    members,
    applications,
    handoffs,
    error,
    successMessage,
  ];
}
