import 'local_database_service.dart';

export 'local_database_service.dart';

/// Alias kompatibilitas ke [LocalDatabaseService] agar pemanggil atau test
/// lama yang masih mengimpor `database_helper.dart` tetap berjalan tanpa duplikasi.
typedef DatabaseHelper = LocalDatabaseService;
