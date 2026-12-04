import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';

abstract class HomeRepositoryInterface {
  Stream<HomeSummaryEntity> watchHomeData();
  Future<void> publishDraft(String projectId);
}
