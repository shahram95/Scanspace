//
//  CompressionTests.swift
//  ScanspaceTests
//
//  Created by Shahram Najam Syed on 12/29/25.
//

// TODO: Re-enable these tests when Testing framework is available
// Note: These tests require either XCTest or the Swift Testing framework

/*
import Testing
@testable import Scanspace

// MARK: - Basic Compression Tests

@Suite("Basic Compression Tests")
struct BasicCompressionTests {
    
    @Test("LZFSE compression roundtrip")
    func testLZFSECompression() throws {
        let originalData = Data(repeating: 42, count: 1024)
        
        // Compress
        let compressed = try #require(originalData.compressed(using: .lzfse))
        
        // Should be smaller
        #expect(compressed.count < originalData.count)
        
        // Decompress
        let decompressed = try #require(
            compressed.decompressed(using: .lzfse, originalSize: originalData.count)
        )
        
        // Should match original
        #expect(decompressed == originalData)
    }
    
    @Test("LZ4 compression roundtrip")
    func testLZ4Compression() throws {
        let originalData = Data(repeating: 123, count: 2048)
        
        let compressed = try #require(originalData.compressed(using: .lz4))
        #expect(compressed.count < originalData.count)
        
        let decompressed = try #require(
            compressed.decompressed(using: .lz4, originalSize: originalData.count)
        )
        
        #expect(decompressed == originalData)
    }
    
    @Test("ZLIB compression roundtrip")
    func testZLIBCompression() throws {
        let originalData = Data(repeating: 99, count: 4096)
        
        let compressed = try #require(originalData.compressed(using: .zlib))
        #expect(compressed.count < originalData.count)
        
        let decompressed = try #require(
            compressed.decompressed(using: .zlib, originalSize: originalData.count)
        )
        
        #expect(decompressed == originalData)
    }
}

// MARK: - Realistic Depth Data Tests

@Suite("Realistic Depth Data Tests")
struct DepthDataCompressionTests {
    
    @Test("Compress realistic depth data")
    func testDepthDataCompression() throws {
        // Simulate realistic depth data (256x192 Float32)
        let width = 256
        let height = 192
        let pixelCount = width * height
        var floatData = [Float](repeating: 0.0, count: pixelCount)
        
        // Fill with realistic depth values (0.5m to 5.0m)
        for i in 0..<pixelCount {
            let row = i / width
            let col = i % width
            // Simulate distance varying with position
            floatData[i] = 0.5 + Float(row + col) / 100.0
        }
        
        let originalData = Data(bytes: floatData, count: pixelCount * MemoryLayout<Float>.size)
        
        // Compress
        let compressed = try #require(originalData.compressed(using: .lzfse))
        
        // Calculate compression ratio
        let ratio = CompressionUtility.compressionRatio(
            original: originalData.count,
            compressed: compressed.count
        )
        
        // Expect at least 30% compression on realistic data
        #expect(ratio < 0.7, "Expected compression ratio < 70%, got \(ratio * 100)%")
        
        // Verify data integrity
        let decompressed = try #require(
            compressed.decompressed(using: .lzfse, originalSize: originalData.count)
        )
        #expect(decompressed == originalData)
    }
    
    // MARK: - Edge Cases
    
    @Test("Handle empty data")
    func testEmptyData() {
        let emptyData = Data()
        let compressed = emptyData.compressed(using: .lzfse)
        
        // Empty data might not compress
        #expect(compressed == nil || compressed?.count == 0)
    }
    
    @Test("Handle already compressed data")
    func testAlreadyCompressedData() throws {
        // Random data doesn't compress well
        var randomData = Data(count: 1024)
        randomData.withUnsafeMutableBytes { ptr in
            guard let bytes = ptr.baseAddress?.assumingMemoryBound(to: UInt8.self) else { return }
            for i in 0..<1024 {
                bytes[i] = UInt8.random(in: 0...255)
            }
        }
        
        let compressed = randomData.compressed(using: .lzfse)
        
        // Random data typically doesn't compress or grows
        if let compressed = compressed {
            // If it did compress, it should still decompress correctly
            let decompressed = try #require(
                compressed.decompressed(using: .lzfse, originalSize: randomData.count)
            )
            #expect(decompressed == randomData)
        }
    }
    
    @Test("Handle large data sets")
    func testLargeDataCompression() throws {
        // Simulate 10 frames of depth data
        let frameSize = 256 * 192 * MemoryLayout<Float>.size
        let totalSize = frameSize * 10
        
        let largeData = Data(repeating: 42, count: totalSize)
        
        let compressed = try #require(largeData.compressed(using: .lzfse))
        
        // Should compress extremely well (repeated data)
        let ratio = CompressionUtility.compressionRatio(
            original: largeData.count,
            compressed: compressed.count
        )
        
        #expect(ratio < 0.05, "Expected very high compression on repeated data")
        
        // Verify integrity
        let decompressed = try #require(
            compressed.decompressed(using: .lzfse, originalSize: largeData.count)
        )
        #expect(decompressed == largeData)
    }
    
    // MARK: - Compression Ratio Tests
    
    @Test("Calculate compression ratio correctly")
    func testCompressionRatio() {
        let ratio1 = CompressionUtility.compressionRatio(original: 1000, compressed: 500)
        #expect(ratio1 == 0.5)
        
        let ratio2 = CompressionUtility.compressionRatio(original: 1000, compressed: 250)
        #expect(ratio2 == 0.25)
        
        let ratio3 = CompressionUtility.compressionRatio(original: 1000, compressed: 1000)
        #expect(ratio3 == 1.0)
    }
    
    @Test("Format compression ratio as percentage")
    func testFormatCompressionRatio() {
        let formatted1 = CompressionUtility.formatCompressionRatio(0.5)
        #expect(formatted1 == "50.0%")
        
        let formatted2 = CompressionUtility.formatCompressionRatio(0.75)
        #expect(formatted2 == "25.0%")
        
        let formatted3 = CompressionUtility.formatCompressionRatio(0.3)
        #expect(formatted3 == "70.0%")
    }
    
    // MARK: - Performance Tests
    
    @Test("Compression performance is acceptable", .timeLimit(.seconds(5)))
    func testCompressionPerformance() async throws {
        // Simulate one second of depth data at 60fps
        let frameSize = 256 * 192 * MemoryLayout<Float>.size
        let framesPerSecond = 60
        let totalSize = frameSize * framesPerSecond
        
        let data = Data(repeating: 42, count: totalSize)
        
        let startTime = Date()
        
        // Compress all frames
        var compressed: [Data] = []
        for _ in 0..<framesPerSecond {
            if let compressedFrame = data.compressed(using: .lzfse) {
                compressed.append(compressedFrame)
            }
        }
        
        let duration = Date().timeIntervalSince(startTime)
        
        // Should complete in under 5 seconds
        #expect(duration < 5.0, "Compression took \(duration)s, expected < 5s")
        #expect(compressed.count == framesPerSecond)
    }
}

// MARK: - Writer Integration Tests

@Suite("Writer Integration Tests")
struct WriterIntegrationTests {
    
    @Test("Frame sync metrics track correctly")
    func testFrameSyncMetrics() {
        var metrics = FrameSyncMetrics()
        
        // Simulate 1000 frames with some skips
        metrics.totalFrames = 1000
        metrics.skippedRGBFrames = 10
        metrics.skippedDepthFrames = 5
        metrics.skippedConfidenceFrames = 3
        
        // Calculate expected health
        // Total possible frame writes: 1000 * 3 = 3000
        // Total skipped: 10 + 5 + 3 = 18
        // Health: (3000 - 18) / 3000 = 99.4%
        
        let expectedHealth = (3000.0 - 18.0) / 3000.0 * 100.0
        
        #expect(abs(metrics.syncHealthPercentage - expectedHealth) < 0.1)
        #expect(!metrics.hasSignificantDrift) // Above 95%
    }
    
    @Test("Significant drift detection")
    func testSignificantDriftDetection() {
        var metrics = FrameSyncMetrics()
        
        // Simulate high skip rate
        metrics.totalFrames = 100
        metrics.skippedRGBFrames = 20 // 20% RGB skip rate
        
        // Total writes: 300, skipped: 20
        // Health: 280/300 = 93.3%
        
        #expect(metrics.hasSignificantDrift) // Below 95%
    }
    
    @Test("Perfect sync scenario")
    func testPerfectSync() {
        var metrics = FrameSyncMetrics()
        metrics.totalFrames = 500
        // No skipped frames
        
        #expect(metrics.syncHealthPercentage == 100.0)
        #expect(!metrics.hasSignificantDrift)
    }
    
    @Test("Zero frames handled gracefully")
    func testZeroFrames() {
        let metrics = FrameSyncMetrics()
        
        #expect(metrics.syncHealthPercentage == 100.0)
        #expect(!metrics.hasSignificantDrift)
    }
}
*/
