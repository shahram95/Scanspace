//
//  CompressionUtility.swift
//  Scanspace
//
//  Created by Shahram Najam Syed on 12/29/25.
//

import Foundation
import Compression

/// Utilities for compressing depth and confidence data
enum CompressionUtility {
    
    /// Compression algorithm to use
    enum Algorithm {
        case lz4
        case lzfse
        case zlib
        
        var compressionAlgorithm: compression_algorithm {
            switch self {
            case .lz4: return COMPRESSION_LZ4
            case .lzfse: return COMPRESSION_LZFSE
            case .zlib: return COMPRESSION_ZLIB
            }
        }
    }
    
    /// Compress data using the specified algorithm
    /// - Parameters:
    ///   - data: Input data to compress
    ///   - algorithm: Compression algorithm to use (default: LZFSE for best compression)
    /// - Returns: Compressed data, or nil if compression fails
    static func compress(_ data: Data, using algorithm: Algorithm = .lzfse) -> Data? {
        return data.withUnsafeBytes { (sourcePtr: UnsafeRawBufferPointer) -> Data? in
            guard let sourceAddress = sourcePtr.baseAddress else { return nil }
            
            let sourceSize = data.count
            let destBufferSize = sourceSize // Start with same size
            var destBuffer = [UInt8](repeating: 0, count: destBufferSize)
            
            let compressedSize = compression_encode_buffer(
                &destBuffer,
                destBufferSize,
                sourceAddress.assumingMemoryBound(to: UInt8.self),
                sourceSize,
                nil,
                algorithm.compressionAlgorithm
            )
            
            guard compressedSize > 0, compressedSize < sourceSize else {
                // Compression failed or didn't reduce size
                return nil
            }
            
            return Data(bytes: destBuffer, count: compressedSize)
        }
    }
    
    /// Decompress data using the specified algorithm
    /// - Parameters:
    ///   - data: Compressed data
    ///   - algorithm: Compression algorithm used
    ///   - originalSize: Original uncompressed size
    /// - Returns: Decompressed data, or nil if decompression fails
    static func decompress(_ data: Data, using algorithm: Algorithm = .lzfse, originalSize: Int) -> Data? {
        return data.withUnsafeBytes { (sourcePtr: UnsafeRawBufferPointer) -> Data? in
            guard let sourceAddress = sourcePtr.baseAddress else { return nil }
            
            let sourceSize = data.count
            var destBuffer = [UInt8](repeating: 0, count: originalSize)
            
            let decompressedSize = compression_decode_buffer(
                &destBuffer,
                originalSize,
                sourceAddress.assumingMemoryBound(to: UInt8.self),
                sourceSize,
                nil,
                algorithm.compressionAlgorithm
            )
            
            guard decompressedSize == originalSize else {
                return nil
            }
            
            return Data(bytes: destBuffer, count: decompressedSize)
        }
    }
    
    /// Calculate compression ratio
    static func compressionRatio(original: Int, compressed: Int) -> Double {
        guard original > 0 else { return 0.0 }
        return Double(compressed) / Double(original)
    }
    
    /// Format compression ratio as percentage
    static func formatCompressionRatio(_ ratio: Double) -> String {
        let percentage = (1.0 - ratio) * 100.0
        return String(format: "%.1f%%", percentage)
    }
}

// MARK: - Data Extension for Compression

extension Data {
    /// Compress this data using the specified algorithm
    func compressed(using algorithm: CompressionUtility.Algorithm = .lzfse) -> Data? {
        CompressionUtility.compress(self, using: algorithm)
    }
    
    /// Decompress this data
    func decompressed(using algorithm: CompressionUtility.Algorithm = .lzfse, originalSize: Int) -> Data? {
        CompressionUtility.decompress(self, using: algorithm, originalSize: originalSize)
    }
}
