// Generates Dart bindings for the Android native layer.
//
//   1. Compile the Kotlin sources once:   flutter build apk --debug
//   2. Generate bindings:                 dart run tool/jnigen.dart
//
// JNIgen reads *compiled* Kotlin classes (plus their Kotlin metadata for
// nullability); it does not parse .kt sources. That is why step 1 is needed
// and why `classPath` points at the Kotlin compiler output.
import 'dart:io';

import 'package:jnigen/jnigen.dart';

Future<void> main() async {
  final root = Platform.script.resolve('../');
  final kotlinClasses = root.resolve('build/app/tmp/kotlin-classes/debug/');
  if (!Directory.fromUri(kotlinClasses).existsSync()) {
    stderr.writeln(
      'Kotlin classes not found at ${kotlinClasses.toFilePath()}.\n'
      'Run `flutter build apk --debug` first.',
    );
    exit(1);
  }

  final generator = JniGenerator(
    input: Input(
      classes: [
        // Our Kotlin facade and its typed snapshot classes.
        'dev.ndx.native_device_explorer.bridge',
        // A framework class bound directly from android.jar, with no Kotlin
        // in between, to show that mode in the Interop Inspector.
        'android.os.Build',
      ],
      classPath: [kotlinClasses],
      // Adds android.jar and the Gradle compile classpath.
      androidSdk: AndroidSdk(addGradleDeps: true, androidExample: root),
    ),
    output: Output(
      dart: DartOutput(
        path: root.resolve('lib/src/native/android/generated/android_bindings.g.dart'),
        structure: OutputStructure.singleFile,
      ),
    ),
  );
  await generator.generate();
}
