/// The name of the app as shown to the user.
///
/// Forks set it in `fork.json`, which is passed to the build with `--dart-define-from-file=fork.json`.
/// `android/app/build.gradle` reads the launcher label and the application ID from the same file.
const appDisplayName = String.fromEnvironment('APP_NAME', defaultValue: 'LocalSend');

/// The ASCII name of the app, used for files and registry values.
/// It keeps the data of a fork separate from an installed LocalSend.
const appLatinName = String.fromEnvironment('APP_NAME_LATIN', defaultValue: 'LocalSend');

/// Whether this build is a fork, which must not take over data of LocalSend.
const isFork = appLatinName != 'LocalSend';
