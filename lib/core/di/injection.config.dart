// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;
import 'package:t2mna/features/create_team/data/datasources/create_team_remote_datasource.dart'
    as _i925;
import 'package:t2mna/features/create_team/data/repositories/create_team_repository_impl.dart'
    as _i118;
import 'package:t2mna/features/create_team/domain/repositories/create_team_repository.dart'
    as _i825;
import 'package:t2mna/features/create_team/domain/usecases/get_team_options_usecase.dart'
    as _i808;
import 'package:t2mna/features/create_team/domain/usecases/save_project_usecase.dart'
    as _i763;
import 'package:t2mna/features/create_team/presentation/cubit/create_team_cubit.dart'
    as _i822;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    gh.factory<_i925.CreateTeamRemoteDataSource>(
      () => _i925.CreateTeamRemoteDataSourceImpl(),
    );
    gh.factory<_i825.CreateTeamRepositoryInterface>(
      () => _i118.CreateTeamRepositoryImpl(
        gh<_i925.CreateTeamRemoteDataSource>(),
      ),
    );
    gh.factory<_i808.GetTeamOptionsUseCase>(
      () => _i808.GetTeamOptionsUseCase(
        gh<_i825.CreateTeamRepositoryInterface>(),
      ),
    );
    gh.factory<_i763.SaveProjectUseCase>(
      () => _i763.SaveProjectUseCase(gh<_i825.CreateTeamRepositoryInterface>()),
    );
    gh.factory<_i822.CreateTeamCubit>(
      () => _i822.CreateTeamCubit(
        getTeamOptionsUseCase: gh<_i808.GetTeamOptionsUseCase>(),
        saveProjectUseCase: gh<_i763.SaveProjectUseCase>(),
      ),
    );
    return this;
  }
}
