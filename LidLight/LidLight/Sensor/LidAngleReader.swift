// LidAngleReader.swift
// LidLight
//
// Based on LidAngleSensor by Sam Henri Gold
// Licensed under the Apache License, Version 2.0
// See: https://github.com/samhenrigold/LidAngleSensor
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import Foundation
import IOKit
import IOKit.hid

final class LidAngleReader: ObservableObject {
    @Published var angle: Double = 0
    @Published var isAvailable: Bool = false

    private var manager: IOHIDManager?
    private var device: IOHIDDevice?

    func start() {
        let mgr = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))

        let matching: [String: Any] = [
            kIOHIDVendorIDKey as String: 0x05AC
        ]
        IOHIDManagerSetDeviceMatching(mgr, matching as CFDictionary)

        // Schedule on run loop BEFORE opening — required for HID device access
        IOHIDManagerScheduleWithRunLoop(mgr, CFRunLoopGetCurrent(), CFRunLoopMode.defaultMode.rawValue)

        let openResult = IOHIDManagerOpen(mgr, IOOptionBits(kIOHIDOptionsTypeNone))
        guard openResult == kIOReturnSuccess else {
            print("[LidAngle] Failed to open HID manager: \(String(format: "0x%08X", openResult))")
            isAvailable = false
            return
        }

        self.manager = mgr

        guard let devices = IOHIDManagerCopyDevices(mgr) as? Set<IOHIDDevice> else {
            print("[LidAngle] No Apple HID devices found")
            isAvailable = false
            return
        }

        print("[LidAngle] Found \(devices.count) Apple HID device(s), scanning...")

        for dev in devices {
            let productID = IOHIDDeviceGetProperty(dev, kIOHIDProductIDKey as CFString) as? Int
            let usagePage = IOHIDDeviceGetProperty(dev, kIOHIDPrimaryUsagePageKey as CFString) as? Int
            let usage = IOHIDDeviceGetProperty(dev, kIOHIDPrimaryUsageKey as CFString) as? Int
            let product = IOHIDDeviceGetProperty(dev, kIOHIDProductKey as CFString) as? String ?? "unknown"

            print("[LidAngle]   productID=\(productID.map { String(format: "0x%04X", $0) } ?? "nil"), usagePage=\(usagePage.map { String(format: "0x%04X", $0) } ?? "nil"), usage=\(usage.map { String(format: "0x%04X", $0) } ?? "nil"), name=\(product)")

            if usagePage == 0x0020 && usage == 0x008A {
                // Device is already opened via the manager
                device = dev
                isAvailable = true
                print("[LidAngle] Lid angle sensor found!")

                // Test read immediately
                if let angle = readAngle() {
                    print("[LidAngle] Initial read: \(angle)°")
                } else {
                    print("[LidAngle] Initial read failed, trying alternate report sizes...")
                    // Try larger report buffer
                    tryAlternateRead(dev)
                }
                return
            }
        }

        print("[LidAngle] No device matched usage page 0x0020 / usage 0x008A")
        isAvailable = false
    }

    private func tryAlternateRead(_ dev: IOHIDDevice) {
        // Some models may need different report sizes or IDs
        for reportSize in [3, 4, 8, 16, 64] {
            for reportID in [0, 1, 2] as [CFIndex] {
                var report = [UInt8](repeating: 0, count: reportSize)
                if reportID > 0 { report[0] = UInt8(reportID) }
                var length = report.count

                let result = IOHIDDeviceGetReport(
                    dev,
                    kIOHIDReportTypeFeature,
                    reportID,
                    &report,
                    &length
                )

                if result == kIOReturnSuccess {
                    print("[LidAngle] Success with reportID=\(reportID), size=\(reportSize), returned \(length) bytes: \(report.prefix(length).map { String(format: "%02X", $0) }.joined(separator: " "))")
                }
            }
        }
    }

    func stop() {
        if let mgr = manager {
            IOHIDManagerClose(mgr, IOOptionBits(kIOHIDOptionsTypeNone))
            IOHIDManagerUnscheduleFromRunLoop(mgr, CFRunLoopGetCurrent(), CFRunLoopMode.defaultMode.rawValue)
        }
        manager = nil
        device = nil
        isAvailable = false
    }

    func readAngle() -> Double? {
        guard let device = device else { return nil }

        var report = [UInt8](repeating: 0, count: 3)
        report[0] = 1 // Report ID
        var reportLength = report.count

        let result = IOHIDDeviceGetReport(
            device,
            kIOHIDReportTypeFeature,
            1, // Report ID
            &report,
            &reportLength
        )

        guard result == kIOReturnSuccess, reportLength >= 3 else {
            print("[LidAngle] GetReport failed: \(String(format: "0x%08X", result)), length=\(reportLength)")
            return nil
        }

        // uint16 little-endian from bytes 1 and 2
        let raw = UInt16(report[1]) | (UInt16(report[2]) << 8)
        let degrees = Double(raw)

        DispatchQueue.main.async {
            self.angle = degrees
        }

        return degrees
    }
}
