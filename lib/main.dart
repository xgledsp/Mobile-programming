import 'package:flutter/material.dart';
import 'me_models.dart'; // [저장 기능 추가]
import 'services/connectivity_service.dart';
// 캘린더에 추가한 일정 정보 집합인 eventStore를 쓰기 위해
import 'onboarding.dart';
import 'profile/profile_store.dart';

// [수정] main()을 async로 바꿨어요.
// 앱 화면을 띄우기 전에, 기기에 저장해 둔 캘린더 일정을 먼저 불러와요.
// 그래서 Me 탭을 열면 지난번에 저장한 일정이 바로 보여요.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize the app-wide connectivity monitor.
  ConnectivityService.instance.initialize();

  // Load identity first because account-scoped stores use the profile email.
  await ProfileStore.instance.load();

  // Load local calendar data.
  await eventStore.load();

  // Load this profile's saved journey archive.
  await loadSavedJourneys();

  runApp(const SouthKoreaApp());
}
