import 'package:infoeco_client/features/perfil/data/datasources/user_profile_datasource.dart';
import '../entities/cooperative_option.dart';

abstract class MenuRepository {
  Future<UserProfileInfo> loadUserProfile();

  Future<List<CooperativeOption>> loadCooperatives(String prefeituraUid);

  Future<void> signOut();
}
