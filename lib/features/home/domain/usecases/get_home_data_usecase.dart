import 'package:injectable/injectable.dart';
import 'package:t2mna/features/home/domain/repositories/home_repository_interface.dart';

import '../entities/home_summary_entity.dart';

@injectable
class GetHomeDataUseCase {
  final HomeRepositoryInterface repository;

  GetHomeDataUseCase(this.repository);

  Stream<HomeSummaryEntity> call() => repository.watchHomeData();
}
