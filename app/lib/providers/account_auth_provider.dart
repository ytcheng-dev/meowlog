import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/google/google_account_auth.dart';
import '../api/google/google_oauth_config.dart';
import '../interfaces/account_auth.dart';

final accountAuthProvider = Provider<AccountAuth>((ref) {
  return GoogleAccountAuth(serverClientId: googleServerClientId);
});