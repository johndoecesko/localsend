/// The name of the app as shown to the user.
///
/// Forks set it in `fork.json`, which is passed to the build with `--dart-define-from-file=fork.json`.
/// `android/app/build.gradle` reads the launcher label and the application ID from the same file.
const appDisplayName = String.fromEnvironment('APP_NAME', defaultValue: 'LocalSend');
