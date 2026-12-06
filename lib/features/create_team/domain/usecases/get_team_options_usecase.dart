import 'package:injectable/injectable.dart';
import 'package:t2mna/features/create_team/domain/entities/team_option_data_entity.dart';
import 'package:t2mna/features/create_team/domain/repositories/create_team_repository.dart';

@injectable
class GetTeamOptionsUseCase {
  final CreateTeamRepositoryInterface repository;
  GetTeamOptionsUseCase(this.repository);

  Future<TeamOptionsDataEntity> call() => repository.getTeamOptions();
}
