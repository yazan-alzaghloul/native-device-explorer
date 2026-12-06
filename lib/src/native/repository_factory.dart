import 'dart:io';

import '../domain/device_info_repository.dart';
import 'android/android_device_info_repository.dart';
import 'android/android_native_api.dart';
import 'ios/ios_device_info_repository.dart';
import 'ios/ios_native_api.dart';
import 'unsupported_device_info_repository.dart';

/// Picks the repository for the running platform. This is the only place
/// that branches on the platform; the UI only sees [DeviceInfoRepository].
DeviceInfoRepository createPlatformRepository() {
  if (Platform.isAndroid) return AndroidDeviceInfoRepository(api: JniAndroidNativeApi());
  if (Platform.isIOS) return IOSDeviceInfoRepository(api: const FfiIosNativeApi());
  return UnsupportedDeviceInfoRepository();
}
