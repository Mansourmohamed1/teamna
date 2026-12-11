import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';

abstract class HomeRepositoryInterface {
  Stream<HomeSummaryEntity> watchHomeData();
  Stream<HomeApplicationItem?> watchApplication(String applicationId);
  Future<ApplicationWorkspaceResolution> resolveApplicationWorkspace(
    String projectId,
  );
  Future<void> publishDraft(String projectId);
}
