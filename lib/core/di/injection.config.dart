// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:get_it/get_it.dart' as _i174;
import 'package:t2mna/core/network/connectivity_service.dart' as _iConnectivity;
import 'package:t2mna/features/notifications/data/datasources/notification_remote_datasource.dart'
    as _i901;
import 'package:t2mna/features/notifications/data/repositories/notification_repository_impl.dart'
    as _i902;
import 'package:t2mna/features/notifications/data/services/notification_outbox_service.dart'
    as _i908;
import 'package:t2mna/features/notifications/data/services/push_notification_service.dart'
    as _i903;
import 'package:t2mna/features/notifications/domain/repositories/notification_repository.dart'
    as _i905;
import 'package:t2mna/features/notifications/domain/usecases/notification_usecases.dart'
    as _i906;
import 'package:t2mna/features/notifications/presentation/cubit/notification_cubit.dart'
    as _i907;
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
import 'package:t2mna/features/Explore/data/datasources/explore_remote_datasource.dart'
    as _i147;
import 'package:t2mna/features/Explore/data/repositories/explore_repository_impl.dart'
    as _i1001;
import 'package:t2mna/features/Explore/domain/repositories/explore_repository.dart'
    as _i281;
import 'package:t2mna/features/Explore/domain/usecases/get_explore_projects_usecase.dart'
    as _i861;
import 'package:t2mna/features/Explore/domain/usecases/resolve_explore_workspace_usecase.dart'
    as _i862;
import 'package:t2mna/features/Explore/domain/usecases/submit_application_usecase.dart'
    as _i352;
import 'package:t2mna/features/Explore/domain/usecases/watch_project_details_usecase.dart'
    as _i863;
import 'package:t2mna/features/Explore/presentation/cubit/explore_cubit.dart'
    as _i141;
import 'package:t2mna/features/home/data/datasources/home_remote_datasource.dart'
    as _i499;
import 'package:t2mna/features/home/data/repositories/home_repository_impl.dart'
    as _i586;
import 'package:t2mna/features/home/domain/repositories/home_repository_interface.dart'
    as _i647;
import 'package:t2mna/features/home/domain/usecases/get_home_data_usecase.dart'
    as _i521;
import 'package:t2mna/features/home/domain/usecases/publish_draft_usecase.dart'
    as _i633;
import 'package:t2mna/features/home/domain/usecases/resolve_application_workspace_usecase.dart'
    as _i701;
import 'package:t2mna/features/home/domain/usecases/watch_application_detail_usecase.dart'
    as _i702;
import 'package:t2mna/features/home/presentation/cubit/application_detail_cubit.dart'
    as _i703;
import 'package:t2mna/features/home/presentation/cubit/home_cubit.dart'
    as _i904;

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
    gh.lazySingleton<_i147.ExploreRemoteDataSource>(
      () => _i147.ExploreRemoteDataSourceImpl(),
    );
    gh.factory<_i499.HomeRemoteDataSource>(
      () => _i499.HomeRemoteDataSourceImpl(
        connectivity: gh<_iConnectivity.ConnectivityService>(),
      ),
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
    gh.lazySingleton<_i281.ExploreRepositoryInterface>(
      () => _i1001.ExploreRepositoryImpl(gh<_i147.ExploreRemoteDataSource>()),
    );
    gh.factory<_i647.HomeRepositoryInterface>(
      () => _i586.HomeRepositoryImpl(gh<_i499.HomeRemoteDataSource>()),
    );
    gh.factory<_i521.GetHomeDataUseCase>(
      () => _i521.GetHomeDataUseCase(gh<_i647.HomeRepositoryInterface>()),
    );
    gh.factory<_i633.PublishDraftUseCase>(
      () => _i633.PublishDraftUseCase(gh<_i647.HomeRepositoryInterface>()),
    );
    gh.factory<_i701.ResolveApplicationWorkspaceUseCase>(
      () => _i701.ResolveApplicationWorkspaceUseCase(
        gh<_i647.HomeRepositoryInterface>(),
      ),
    );
    gh.factory<_i702.WatchApplicationDetailUseCase>(
      () => _i702.WatchApplicationDetailUseCase(
        gh<_i647.HomeRepositoryInterface>(),
      ),
    );
    gh.factory<_i703.ApplicationDetailCubit>(
      () => _i703.ApplicationDetailCubit(
        gh<_i702.WatchApplicationDetailUseCase>(),
        gh<_i701.ResolveApplicationWorkspaceUseCase>(),
      ),
    );
    gh.factory<_i904.HomeCubit>(
      () => _i904.HomeCubit(
        gh<_i521.GetHomeDataUseCase>(),
        gh<_i633.PublishDraftUseCase>(),
      ),
    );
    gh.lazySingleton<_i861.GetExploreProjectsUseCase>(
      () => _i861.GetExploreProjectsUseCase(
        gh<_i281.ExploreRepositoryInterface>(),
      ),
    );
    gh.lazySingleton<_i352.SubmitApplicationUseCase>(
      () => _i352.SubmitApplicationUseCase(
        gh<_i281.ExploreRepositoryInterface>(),
      ),
    );
    gh.lazySingleton<_i863.WatchProjectDetailsUseCase>(
      () => _i863.WatchProjectDetailsUseCase(
        gh<_i281.ExploreRepositoryInterface>(),
      ),
    );
    gh.lazySingleton<_i862.ResolveExploreWorkspaceUseCase>(
      () => _i862.ResolveExploreWorkspaceUseCase(
        gh<_i281.ExploreRepositoryInterface>(),
      ),
    );
    gh.factory<_i141.ExploreCubit>(
      () => _i141.ExploreCubit(
        getExploreProjectsUseCase: gh<_i861.GetExploreProjectsUseCase>(),
        submitApplicationUseCase: gh<_i352.SubmitApplicationUseCase>(),
        watchProjectDetailsUseCase: gh<_i863.WatchProjectDetailsUseCase>(),
        resolveExploreWorkspaceUseCase:
            gh<_i862.ResolveExploreWorkspaceUseCase>(),
      ),
    );
    gh.lazySingleton<_i901.NotificationRemoteDataSource>(
      () => _i901.NotificationRemoteDataSourceImpl(),
    );
    gh.lazySingleton<_i905.NotificationRepositoryInterface>(
      () => _i902.NotificationRepositoryImpl(
        gh<_i901.NotificationRemoteDataSource>(),
      ),
    );
    gh.factory<_i906.WatchNotificationsUseCase>(
      () => _i906.WatchNotificationsUseCase(
        gh<_i905.NotificationRepositoryInterface>(),
      ),
    );
    gh.factory<_i906.WatchUnreadNotificationCountUseCase>(
      () => _i906.WatchUnreadNotificationCountUseCase(
        gh<_i905.NotificationRepositoryInterface>(),
      ),
    );
    gh.factory<_i906.MarkNotificationReadUseCase>(
      () => _i906.MarkNotificationReadUseCase(
        gh<_i905.NotificationRepositoryInterface>(),
      ),
    );
    gh.factory<_i906.MarkAllNotificationsReadUseCase>(
      () => _i906.MarkAllNotificationsReadUseCase(
        gh<_i905.NotificationRepositoryInterface>(),
      ),
    );
    gh.factory<_i906.RegisterDeviceTokenUseCase>(
      () => _i906.RegisterDeviceTokenUseCase(
        gh<_i905.NotificationRepositoryInterface>(),
      ),
    );
    gh.factory<_i906.RemoveDeviceTokenUseCase>(
      () => _i906.RemoveDeviceTokenUseCase(
        gh<_i905.NotificationRepositoryInterface>(),
      ),
    );
    gh.lazySingleton<_i908.NotificationOutboxService>(
      () => _i908.NotificationOutboxService(),
    );
    gh.lazySingleton<_i903.PushNotificationService>(
      () => _i903.PushNotificationService(
        gh<_i906.RegisterDeviceTokenUseCase>(),
        gh<_i906.RemoveDeviceTokenUseCase>(),
      ),
    );
    gh.factory<_i907.NotificationCubit>(
      () => _i907.NotificationCubit(
        watchNotifications: gh<_i906.WatchNotificationsUseCase>(),
        watchUnreadCount: gh<_i906.WatchUnreadNotificationCountUseCase>(),
        markNotificationRead: gh<_i906.MarkNotificationReadUseCase>(),
        markAllNotificationsRead: gh<_i906.MarkAllNotificationsReadUseCase>(),
      ),
    );

    return this;
  }
}
