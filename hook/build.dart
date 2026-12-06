// Native-assets build hook. Flutter runs it automatically on every build.
//
// iOS: compiles native/ios/Sources/*.swift into a dynamic library exposing the
// C ABI declared in native/ios/include/ndx_bridge.h, and registers it as the
// code asset that the FFIgen-generated @Native bindings resolve against.
// Flutter wraps the dylib in a framework and embeds and signs it.
//
// package:native_toolchain_c compiles C, C++ and Objective-C but not Swift,
// so this hook invokes swiftc directly through xcrun.
//
// Android: nothing to build. Android interop goes through JNIgen, and the
// Kotlin sources are compiled by Gradle.
import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';

/// Must match the `assetId` in tool/ffigen.dart.
const iosBridgeAssetName = 'src/native/ios/generated/ios_bindings.g.dart';

void main(List<String> args) async {
  await build(args, (input, output) async {
    if (!input.config.buildCodeAssets) return;
    final code = input.config.code;
    if (code.targetOS != OS.iOS) return;

    final root = input.packageRoot;
    final header = root.resolve('native/ios/include/ndx_bridge.h');
    final sources = Directory.fromUri(root.resolve('native/ios/Sources/'))
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.swift'))
        .map((f) => f.uri)
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

    final isSimulator = code.iOS.targetSdk == IOSSdk.iPhoneSimulator;
    final arch = switch (code.targetArchitecture) {
      Architecture.arm64 => 'arm64',
      Architecture.x64 => 'x86_64',
      final other => throw UnsupportedError('Unsupported iOS architecture: $other'),
    };
    final version = code.iOS.deploymentVersion;
    final target = '$arch-apple-ios${version.major}.${version.minor}'
        '${isSimulator ? '-simulator' : ''}';

    const libName = 'libndx_ios_bridge.dylib';
    final dylib = input.outputDirectory.resolve(libName);

    final result = await Process.run('xcrun', [
      '--sdk',
      isSimulator ? 'iphonesimulator' : 'iphoneos',
      'swiftc',
      '-emit-library',
      '-parse-as-library',
      '-module-name',
      'NdxIosBridge',
      '-swift-version',
      '5',
      '-O',
      '-target',
      target,
      '-import-objc-header',
      header.toFilePath(),
      '-Xlinker',
      '-install_name',
      '-Xlinker',
      '@rpath/$libName',
      '-o',
      dylib.toFilePath(),
      ...sources.map((s) => s.toFilePath()),
    ]);
    if (result.exitCode != 0) {
      throw Exception(
        'swiftc failed (exit ${result.exitCode}) for $target:\n'
        '${result.stdout}\n${result.stderr}',
      );
    }

    output.assets.code.add(
      CodeAsset(
        package: input.packageName,
        name: iosBridgeAssetName,
        linkMode: DynamicLoadingBundled(),
        file: dylib,
      ),
    );
    output.dependencies.addAll([header, ...sources]);
  });
}
