# Native performance V4 — measurement incomplete

Environment: API 37 x86_64 Android emulator, Flutter 3.47.7 profile mode. The integration harness uses a separate in-memory 1,000-transaction ledger, not the persisted emulator or user database.

Attempts:
1. Initial `flutter drive --profile` built/installed, but `watchPerformance` failed to connect to the Dart VM service.
2. Retry with `--no-dds` could not find the emulator, which had disconnected.
3. Emulator restarted; retry with `--no-dds --device-vmservice-port=8181 --host-vmservice-port=8181` built the profile APK (479.3 seconds), installed it (13 seconds), but did not complete within the 900-second command timeout.

No successful `docs/native-performance-v4.json` is available from these attempts. Build/install duration is not a frame-time measurement. No 60 FPS, jank percentile, glass-versus-opaque frame-cost or physical-device performance claim is made.

`integration_test/performance_test.dart` and `test_driver/performance_driver.dart` remain available to rerun on a stable device/VM-service connection. Run profile and release builds serially: concurrent builds previously raced generated integration-test plugin registration and broke a release compilation.

`performance.json` is a separate repeatable warm SQLite-query benchmark on Windows; it does not substitute for native scrolling evidence. The opaque-navigation setting provides a user-controlled alternative, but automatic detection of poor frame performance has not been implemented or verified.
