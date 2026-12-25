import '../../data/local/app_database.dart';
import '../../features/sync/sync_service.dart';
import '../network/connectivity_service.dart';
import '../network/server_probe_service.dart';
import '../../data/remote/auth_api.dart';
import '../../data/remote/checklist_types_api.dart';
import '../../data/remote/inbox_api.dart';
import '../../data/remote/inspections_api.dart';
import '../../data/remote/media_api.dart';
import '../../data/remote/mobile_api.dart';
import '../../data/remote/organizations_api.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/inspections_repository.dart';
import '../../data/repositories/media_repository.dart';
import '../../data/repositories/organizations_repository.dart';
import '../../features/photos/photo_cache_service.dart';
import '../auth/token_storage.dart';
import '../network/api_client.dart';
import '../notifications/notifications_controller.dart';
import '../notifications/push_service.dart';
import '../update/update_service.dart';

/// Простой контейнер сервисов (ручная инициализация зависимостей).
///
/// Единый экземпляр создаётся в `main()` и передаётся в дерево через Provider.
class AppServices {
  AppServices._();

  static final AppServices instance = AppServices._();

  late final TokenStorage tokenStorage = TokenStorage();
  late final ApiClient apiClient = ApiClient(tokenStorage: tokenStorage);
  late final PushService pushService = PushService(apiClient);
  late final AppUpdateService updateService = AppUpdateService();
  late final ConnectivityService connectivity = ConnectivityService();
  late final ServerProbeService serverProbe =
      ServerProbeService(connectivity: connectivity);

  late final AuthApi authApi = AuthApi(apiClient);
  late final OrganizationsApi organizationsApi = OrganizationsApi(apiClient);
  late final ChecklistTypesApi checklistTypesApi = ChecklistTypesApi(apiClient);
  late final InspectionsApi inspectionsApi = InspectionsApi(apiClient);
  late final MediaApi mediaApi = MediaApi(apiClient);
  late final MobileApi mobileApi = MobileApi(apiClient);
  late final InboxApi inboxApi = InboxApi(apiClient);
  late final NotificationsController notificationsController =
      NotificationsController(api: inboxApi, pushService: pushService);

  late final AppDatabase database = AppDatabase();

  late final AuthRepository authRepository = AuthRepository(
    client: apiClient,
    storage: tokenStorage,
    api: authApi,
    db: database,
    serverProbe: serverProbe,
  );

  late final OrganizationsRepository organizationsRepository =
      OrganizationsRepository(
    api: organizationsApi,
    checklistTypesApi: checklistTypesApi,
    db: database,
  );

  late final InspectionsRepository inspectionsRepository = InspectionsRepository(
    api: inspectionsApi,
    db: database,
  );

  late final MediaRepository mediaRepository = MediaRepository(api: mediaApi);

  late final PhotoCacheService photoCacheService = PhotoCacheService(
    media: mediaRepository,
    db: database,
  );

  late final SyncService syncService = SyncService(
    db: database,
    inspections: inspectionsRepository,
    media: mediaRepository,
    organizations: organizationsRepository,
    connectivity: connectivity,
    mobileApi: mobileApi,
    photoCache: photoCacheService,
  );
}
