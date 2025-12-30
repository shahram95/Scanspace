//
//  ExtensionsTests.swift
//  ScanspaceTests
//
//  Created by Shahram Najam Syed on 12/29/25.
//

// TODO: Re-enable these tests when Testing framework is available
// Note: These tests require either XCTest or the Swift Testing framework

/*
import Testing
import Foundation
@testable import Scanspace

@Suite("UtilitiesExtensions Tests")
struct ExtensionsTests {
    
    // MARK: - Date Extensions Tests
    
    @Test("Date sessionString formatting")
    func testDateSessionString() {
        let date = Date(timeIntervalSince1970: 1735516800) // 2024-12-30 00:00:00 UTC
        let sessionString = date.sessionString()
        
        // Should match format: yyyyMMdd_HHmmss
        #expect(sessionString.count == 15)
        #expect(sessionString.contains("_"))
    }
    
    @Test("Date ISO8601 formatting")
    func testDateISO8601() {
        let date = Date(timeIntervalSince1970: 0)
        let iso8601String = date.iso8601String()
        
        #expect(iso8601String.contains("1970"))
        #expect(iso8601String.contains("T"))
    }
    
    // MARK: - TimeInterval Extensions Tests
    
    @Test("TimeInterval formatted duration - under 1 minute")
    func testFormattedDurationUnderMinute() {
        let duration: TimeInterval = 45.0
        #expect(duration.formattedDuration() == "00:45")
    }
    
    @Test("TimeInterval formatted duration - over 1 minute")
    func testFormattedDurationOverMinute() {
        let duration: TimeInterval = 125.0
        #expect(duration.formattedDuration() == "02:05")
    }
    
    @Test("TimeInterval formatted duration - exact minute")
    func testFormattedDurationExactMinute() {
        let duration: TimeInterval = 60.0
        #expect(duration.formattedDuration() == "01:00")
    }
    
    // MARK: - Int64 Extensions Tests
    
    @Test("Int64 formatted bytes - bytes")
    func testFormattedBytesSmall() {
        let bytes: Int64 = 512
        #expect(bytes.formattedBytes() == "512 B")
    }
    
    @Test("Int64 formatted bytes - kilobytes")
    func testFormattedBytesKB() {
        let bytes: Int64 = 1024
        #expect(bytes.formattedBytes() == "1.0 KB")
    }
    
    @Test("Int64 formatted bytes - megabytes")
    func testFormattedBytesMB() {
        let bytes: Int64 = 1_048_576 // 1 MB
        #expect(bytes.formattedBytes() == "1.0 MB")
    }
    
    @Test("Int64 formatted bytes - gigabytes")
    func testFormattedBytesGB() {
        let bytes: Int64 = 1_073_741_824 // 1 GB
        #expect(bytes.formattedBytes() == "1.0 GB")
    }
    
    @Test("Int64 formatted bytes - decimal precision")
    func testFormattedBytesDecimal() {
        let bytes: Int64 = 1_572_864 // ~1.5 MB
        let formatted = bytes.formattedBytes()
        #expect(formatted.contains("1.5"))
        #expect(formatted.contains("MB"))
    }
    
    // MARK: - URL Extensions Tests
    
    @Test("URL file size for non-existent file")
    func testFileSizeNonExistent() {
        let url = URL(fileURLWithPath: "/tmp/nonexistent.txt")
        #expect(url.fileSize == nil)
    }
    
    @Test("URL directory size calculation", .timeLimit(.minutes(1)))
    func testDirectorySize() async throws {
        // Create temporary directory
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        
        // Create test files
        let file1 = tempDir.appendingPathComponent("test1.txt")
        let file2 = tempDir.appendingPathComponent("test2.txt")
        
        try "Hello".write(to: file1, atomically: true, encoding: .utf8)
        try "World!".write(to: file2, atomically: true, encoding: .utf8)
        
        // Get directory size
        let size = tempDir.directorySize
        
        // Clean up
        try? FileManager.default.removeItem(at: tempDir)
        
        // Verify size is greater than 0
        #expect(size ?? 0 > 0)
    }
    
    // MARK: - FrameSyncMetrics Tests
    
    @Test("FrameSyncMetrics sync health calculation")
    func testFrameSyncHealth() {
        var metrics = FrameSyncMetrics()
        metrics.totalFrames = 100
        metrics.skippedRGBFrames = 5
        
        let health = metrics.syncHealthPercentage
        #expect(health > 95.0)
        #expect(health < 100.0)
    }
    
    @Test("FrameSyncMetrics perfect sync")
    func testFrameSyncPerfect() {
        var metrics = FrameSyncMetrics()
        metrics.totalFrames = 100
        
        #expect(metrics.syncHealthPercentage == 100.0)
        #expect(!metrics.hasSignificantDrift)
    }
    
    @Test("FrameSyncMetrics significant drift detection")
    func testFrameSyncDrift() {
        var metrics = FrameSyncMetrics()
        metrics.totalFrames = 100
        metrics.skippedRGBFrames = 10
        metrics.skippedDepthFrames = 5
        
        #expect(metrics.hasSignificantDrift)
    }
    
    // MARK: - ARCamera TrackingState Tests
    
    @Test("ARCamera.TrackingState display strings")
    func testTrackingStateDisplayStrings() {
        // Test various tracking states (can't instantiate directly, but we can test the logic)
        // This would require mocking ARFrame/ARCamera in a real test
        // For now, verify the extension exists and compiles
    }
}
*/
