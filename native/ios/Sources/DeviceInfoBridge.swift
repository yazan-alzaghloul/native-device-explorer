// Swift implementation of include/ndx_bridge.h.
//
// Compiled by hook/build.dart with `swiftc -import-objc-header ndx_bridge.h`,
// so the C structs declared in the header are the same types used here.
// Each public function is exported with an unmangled C symbol via @_cdecl;
// FFIgen generates the matching Dart @Native declarations from the header.
//
// All functions are synchronous. UIKit-backed reads (UIDevice, UIScreen) are
// main-thread only: they check Thread.isMainThread and return
// NDX_ERROR_NOT_MAIN_THREAD instead of crashing. Foundation APIs used here
// (ProcessInfo, FileManager, Bundle, Locale, TimeZone) are thread-safe.

import Darwin
import Foundation
import UIKit
import os

// MARK: - Device

@_cdecl("ndx_get_device_info")
public func ndxGetDeviceInfo(_ out: UnsafeMutablePointer<NdxDeviceInfo>?) -> Int32 {
    guard let out else { return fail(Int32(NDX_ERROR_NULL_ARGUMENT), "out is NULL") }
    guard Thread.isMainThread else { return notMainThread("UIDevice") }

    return MainActor.assumeIsolated {
        let device = UIDevice.current
        write(device.model, to: &out.pointee.model)
        write(device.localizedModel, to: &out.pointee.localizedModel)
        write(device.name, to: &out.pointee.name)
        write(device.systemName, to: &out.pointee.systemName)
        write(device.systemVersion, to: &out.pointee.systemVersion)
        write(unameField(\.machine), to: &out.pointee.machine)
        write(ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] ?? "",
              to: &out.pointee.simulatorModelIdentifier)
        out.pointee.userInterfaceIdiom = Int32(device.userInterfaceIdiom.rawValue)
        out.pointee.isSimulator = isSimulator
        return Int32(NDX_OK)
    }
}

// MARK: - Hardware

@_cdecl("ndx_get_hardware_info")
public func ndxGetHardwareInfo(_ out: UnsafeMutablePointer<NdxHardwareInfo>?) -> Int32 {
    guard let out else { return fail(Int32(NDX_ERROR_NULL_ARGUMENT), "out is NULL") }
    guard Thread.isMainThread else { return notMainThread("UIScreen") }

    let info = ProcessInfo.processInfo
    write(cpuArchitecture, to: &out.pointee.cpuArchitecture)
    write(sysctlString("machdep.cpu.brand_string") ?? "", to: &out.pointee.cpuBrand)
    out.pointee.processorCount = Int32(info.processorCount)
    out.pointee.activeProcessorCount = Int32(info.activeProcessorCount)
    out.pointee.performanceCores = sysctlInt32("hw.perflevel0.physicalcpu") ?? -1
    out.pointee.efficiencyCores = sysctlInt32("hw.perflevel1.physicalcpu") ?? -1
    out.pointee.physicalMemoryBytes = Int64(clamping: info.physicalMemory)
    // os_proc_available_memory() reports the app's remaining headroom before
    // jetsam, not device-wide free RAM. It returns 0 on the simulator.
    let headroom = os_proc_available_memory()
    out.pointee.appAvailableMemoryBytes = headroom > 0 ? Int64(headroom) : -1
    out.pointee.thermalState = Int32(info.thermalState.rawValue)

    return MainActor.assumeIsolated {
        // UIScreen.main is deprecated; resolve the screen through the active scene.
        let screen = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.screen
        if let screen {
            out.pointee.screenWidthPoints = Double(screen.bounds.width)
            out.pointee.screenHeightPoints = Double(screen.bounds.height)
            out.pointee.screenScale = Double(screen.scale)
            out.pointee.screenNativeScale = Double(screen.nativeScale)
            out.pointee.screenNativeWidthPx = Int32(screen.nativeBounds.width)
            out.pointee.screenNativeHeightPx = Int32(screen.nativeBounds.height)
            out.pointee.maximumFramesPerSecond = Int32(screen.maximumFramesPerSecond)
        } else {
            out.pointee.screenWidthPoints = -1
            out.pointee.screenHeightPoints = -1
            out.pointee.screenScale = -1
            out.pointee.screenNativeScale = -1
            out.pointee.screenNativeWidthPx = -1
            out.pointee.screenNativeHeightPx = -1
            out.pointee.maximumFramesPerSecond = -1
        }
        return Int32(NDX_OK)
    }
}

// MARK: - Battery

@_cdecl("ndx_get_battery_info")
public func ndxGetBatteryInfo(_ out: UnsafeMutablePointer<NdxBatteryInfo>?) -> Int32 {
    guard let out else { return fail(Int32(NDX_ERROR_NULL_ARGUMENT), "out is NULL") }
    guard Thread.isMainThread else { return notMainThread("UIDevice battery") }

    return MainActor.assumeIsolated {
        let device = UIDevice.current
        // Battery values read as unknown until monitoring is enabled.
        device.isBatteryMonitoringEnabled = true
        out.pointee.level = device.batteryLevel
        out.pointee.state = Int32(device.batteryState.rawValue)
        out.pointee.isLowPowerModeEnabled = ProcessInfo.processInfo.isLowPowerModeEnabled
        return Int32(NDX_OK)
    }
}

// MARK: - Storage

@_cdecl("ndx_get_storage_info")
public func ndxGetStorageInfo(_ out: UnsafeMutablePointer<NdxStorageInfo>?) -> Int32 {
    guard let out else { return fail(Int32(NDX_ERROR_NULL_ARGUMENT), "out is NULL") }

    let home = NSHomeDirectory()
    write(home, to: &out.pointee.homePath)
    do {
        let values = try URL(fileURLWithPath: home).resourceValues(forKeys: [
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey,
            .volumeAvailableCapacityForOpportunisticUsageKey,
        ])
        out.pointee.volumeTotalBytes = Int64(values.volumeTotalCapacity ?? -1)
        out.pointee.volumeAvailableBytes = Int64(values.volumeAvailableCapacity ?? -1)
        out.pointee.volumeAvailableForImportantBytes = values.volumeAvailableCapacityForImportantUsage ?? -1
        out.pointee.volumeAvailableForOpportunisticBytes = values.volumeAvailableCapacityForOpportunisticUsage ?? -1

        let attributes = try FileManager.default.attributesOfFileSystem(forPath: home)
        out.pointee.fileSystemSizeBytes = (attributes[.systemSize] as? NSNumber)?.int64Value ?? -1
        out.pointee.fileSystemFreeBytes = (attributes[.systemFreeSize] as? NSNumber)?.int64Value ?? -1
        return Int32(NDX_OK)
    } catch {
        return fail(Int32(NDX_ERROR_INTERNAL), "Storage query failed: \(error.localizedDescription)")
    }
}

// MARK: - System

@_cdecl("ndx_get_system_info")
public func ndxGetSystemInfo(_ out: UnsafeMutablePointer<NdxSystemInfo>?) -> Int32 {
    guard let out else { return fail(Int32(NDX_ERROR_NULL_ARGUMENT), "out is NULL") }

    let info = ProcessInfo.processInfo
    let version = info.operatingSystemVersion
    let bundle = Bundle.main
    write(isSimulator ? "iOS Simulator" : "iOS", to: &out.pointee.systemName)
    write("\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)",
          to: &out.pointee.systemVersion)
    write(info.operatingSystemVersionString, to: &out.pointee.osVersionString)
    write(unameField(\.release), to: &out.pointee.kernelRelease)
    write(unameField(\.version), to: &out.pointee.kernelVersion)
    write(unameField(\.machine), to: &out.pointee.machine)
    write(Locale.current.identifier, to: &out.pointee.locale)
    write(TimeZone.current.identifier, to: &out.pointee.timeZone)
    write(bundle.bundleIdentifier ?? "", to: &out.pointee.bundleIdentifier)
    write(bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "",
          to: &out.pointee.appVersion)
    write(bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "",
          to: &out.pointee.appBuild)
    out.pointee.osMajor = Int32(version.majorVersion)
    out.pointee.osMinor = Int32(version.minorVersion)
    out.pointee.osPatch = Int32(version.patchVersion)
    out.pointee.systemUptimeSeconds = info.systemUptime
    return Int32(NDX_OK)
}

// MARK: - Errors

@_cdecl("ndx_copy_last_error")
public func ndxCopyLastError(_ buffer: UnsafeMutablePointer<CChar>?, _ capacity: Int32) -> Int32 {
    let message = Thread.current.threadDictionary[lastErrorKey] as? String ?? ""
    guard let buffer, capacity > 0 else { return Int32(message.utf8.count) }
    let bytes = truncatedUTF8(message, maxBytes: Int(capacity) - 1)
    bytes.withUnsafeBufferPointer { src in
        buffer.withMemoryRebound(to: UInt8.self, capacity: Int(capacity)) { dst in
            dst.update(from: src.baseAddress!, count: bytes.count)
            dst[bytes.count] = 0
        }
    }
    return Int32(bytes.count)
}

// MARK: - Benchmark helpers

@_cdecl("ndx_ping")
public func ndxPing(_ value: Int32) -> Int32 { value &+ 1 }

@_cdecl("ndx_battery_level")
public func ndxBatteryLevel() -> Float {
    guard Thread.isMainThread else { return -1 }
    return MainActor.assumeIsolated {
        UIDevice.current.isBatteryMonitoringEnabled = true
        return UIDevice.current.batteryLevel
    }
}

@_cdecl("ndx_battery_level_self_timed_ns")
public func ndxBatteryLevelSelfTimedNs() -> Int64 {
    let start = DispatchTime.now().uptimeNanoseconds
    _ = ndxBatteryLevel()
    return Int64(DispatchTime.now().uptimeNanoseconds - start)
}

// MARK: - Helpers

private let lastErrorKey = "dev.ndx.lastError"

#if targetEnvironment(simulator)
private let isSimulator = true
#else
private let isSimulator = false
#endif

#if arch(arm64)
private let cpuArchitecture = "arm64"
#elseif arch(x86_64)
private let cpuArchitecture = "x86_64"
#else
private let cpuArchitecture = "unknown"
#endif

private func fail(_ status: Int32, _ message: String) -> Int32 {
    Thread.current.threadDictionary[lastErrorKey] = message
    return status
}

private func notMainThread(_ api: String) -> Int32 {
    fail(Int32(NDX_ERROR_NOT_MAIN_THREAD), "\(api) must be read on the main thread (call from the root isolate)")
}

/// UTF-8 bytes of [string], cut on a character boundary to fit [maxBytes].
private func truncatedUTF8(_ string: String, maxBytes: Int) -> [UInt8] {
    var bytes: [UInt8] = []
    for character in string {
        let encoded = Array(String(character).utf8)
        if bytes.count + encoded.count > maxBytes { break }
        bytes.append(contentsOf: encoded)
    }
    return bytes
}

/// Writes [value] as a NUL-terminated string into a fixed-size C char array,
/// which Swift imports as a homogeneous tuple.
private func write<T>(_ value: String, to field: UnsafeMutablePointer<T>) {
    let capacity = MemoryLayout<T>.size
    let bytes = truncatedUTF8(value, maxBytes: capacity - 1)
    UnsafeMutableRawPointer(field).withMemoryRebound(to: UInt8.self, capacity: capacity) { dst in
        for (index, byte) in bytes.enumerated() { dst[index] = byte }
        dst[bytes.count] = 0
    }
}

private func unameField<T>(_ keyPath: KeyPath<utsname, T>) -> String {
    var name = utsname()
    uname(&name)
    return withUnsafeBytes(of: name[keyPath: keyPath]) { raw in
        String(decoding: raw.prefix(while: { $0 != 0 }), as: UTF8.self)
    }
}

private func sysctlString(_ name: String) -> String? {
    var size = 0
    guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
    var buffer = [CChar](repeating: 0, count: size)
    guard sysctlbyname(name, &buffer, &size, nil, 0) == 0 else { return nil }
    return String(decoding: buffer.prefix(while: { $0 != 0 }).map(UInt8.init(bitPattern:)), as: UTF8.self)
}

private func sysctlInt32(_ name: String) -> Int32? {
    var value: Int32 = 0
    var size = MemoryLayout<Int32>.size
    guard sysctlbyname(name, &value, &size, nil, 0) == 0 else { return nil }
    return value
}
