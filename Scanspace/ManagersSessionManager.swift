//
//  SessionManager.swift
//  Scanspace
//
//  Created by Shahram Najam Syed on 12/29/25.
//

import Foundation
import ARKit

/// Manages capture session lifecycle, file system operations, and metadata
final class SessionManager {
    
    private(set) var currentSession: CaptureSession?
    private let fileManager = FileManager.default
    
    // MARK: - Session Creation
    
    /// Creates a new capture session with timestamped directory
    func createSession() throws -> CaptureSession {
        let sessionName = "session_\(Date().sessionString())"
        let session = CaptureSession(sessionName: sessionName)
        
        // Create session directory structure
        let sessionURL = session.directoryURL
        try fileManager.createDirectory(at: sessionURL, withIntermediateDirectories: true)
        
        // Create subdirectories
        let depthURL = sessionURL.appendingPathComponent(Constants.depthDirectory)
        let confidenceURL = sessionURL.appendingPathComponent(Constants.confidenceDirectory)
        
        try fileManager.createDirectory(at: depthURL, withIntermediateDirectories: true)
        try fileManager.createDirectory(at: confidenceURL, withIntermediateDirectories: true)
        
        currentSession = session
        return session
    }
    
    // MARK: - Intrinsics
    
    /// Writes camera intrinsics to intrinsics.json
    func writeIntrinsics(_ intrinsics: CameraIntrinsics, to sessionURL: URL) throws {
        let intrinsicsURL = sessionURL.appendingPathComponent(Constants.intrinsicsFileName)
        
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        
        let data = try encoder.encode(intrinsics)
        try data.write(to: intrinsicsURL)
    }
    
    // MARK: - Session Finalization
    
    /// Finalizes session and writes metadata
    func finalizeSession(
        frameCount: Int,
        duration: TimeInterval,
        to sessionURL: URL
    ) throws {
        guard var session = currentSession else {
            throw WriterError.notReady
        }
        
        // Update session info
        session.endDate = Date()
        session.frameCount = frameCount
        session.duration = duration
        
        // Create metadata
        let metadata = SessionMetadata(
            sessionId: session.id.uuidString,
            device: session.deviceModel,
            osVersion: session.osVersion,
            startDate: session.startDate.iso8601String(),
            endDate: (session.endDate ?? Date()).iso8601String(),
            duration: duration,
            frameCount: frameCount,
            settings: CaptureSettings()
        )
        
        // Write metadata.json
        let metadataURL = sessionURL.appendingPathComponent(Constants.metadataFileName)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        
        let data = try encoder.encode(metadata)
        try data.write(to: metadataURL)
        
        currentSession = nil
    }
    
    // MARK: - World Map Export
    
    /// Exports ARWorldMap to session directory
    func exportWorldMap(
        from arSession: ARSession,
        to sessionURL: URL,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        arSession.getCurrentWorldMap { worldMap, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let worldMap = worldMap else {
                completion(.failure(WriterError.invalidData))
                return
            }
            
            do {
                let worldMapURL = sessionURL.appendingPathComponent(Constants.worldMapFileName)
                let data = try NSKeyedArchiver.archivedData(
                    withRootObject: worldMap,
                    requiringSecureCoding: true
                )
                try data.write(to: worldMapURL)
                completion(.success(()))
            } catch {
                completion(.failure(error))
            }
        }
    }
    
    // MARK: - Session Retrieval
    
    /// Lists all captured sessions
    func listSessions() throws -> [CaptureSession] {
        let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let sessionsURL = documentsURL.appendingPathComponent(Constants.sessionsDirectory)
        
        // Ensure sessions directory exists
        if !fileManager.fileExists(atPath: sessionsURL.path) {
            try fileManager.createDirectory(at: sessionsURL, withIntermediateDirectories: true)
            return []
        }
        
        let sessionURLs = try fileManager.contentsOfDirectory(
            at: sessionsURL,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        )
        
        var sessions: [CaptureSession] = []
        
        for sessionURL in sessionURLs {
            // Try to read metadata.json
            let metadataURL = sessionURL.appendingPathComponent(Constants.metadataFileName)
            
            guard fileManager.fileExists(atPath: metadataURL.path) else {
                print("⚠️ Skipped session without metadata: \(sessionURL.lastPathComponent)")
                continue
            }
            
            do {
                let data = try Data(contentsOf: metadataURL)
                let metadata = try JSONDecoder().decode(SessionMetadata.self, from: data)
                
                // Calculate directory size (cached per session)
                let diskUsage = sessionURL.directorySize
                
                let session = CaptureSession(
                    id: UUID(uuidString: metadata.sessionId) ?? UUID(),
                    sessionName: sessionURL.lastPathComponent,
                    startDate: ISO8601DateFormatter().date(from: metadata.startDate) ?? Date(),
                    endDate: ISO8601DateFormatter().date(from: metadata.endDate),
                    frameCount: metadata.frameCount,
                    duration: metadata.duration,
                    deviceModel: metadata.device,
                    osVersion: metadata.osVersion,
                    cachedDiskUsage: diskUsage
                )
                
                sessions.append(session)
            } catch let decodingError as DecodingError {
                print("⚠️ Skipped corrupted session \(sessionURL.lastPathComponent): Invalid metadata format - \(decodingError.localizedDescription)")
            } catch {
                print("⚠️ Skipped corrupted session \(sessionURL.lastPathComponent): \(error.localizedDescription)")
            }
        }
        
        // Sort by date, newest first
        return sessions.sorted { $0.startDate > $1.startDate }
    }
    
    /// Deletes a session from disk
    func deleteSession(_ session: CaptureSession) throws {
        try fileManager.removeItem(at: session.directoryURL)
    }
    
    /// Gets the total disk usage of all sessions
    func getTotalDiskUsage() -> Int64 {
        let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let sessionsURL = documentsURL.appendingPathComponent(Constants.sessionsDirectory)
        
        return sessionsURL.directorySize ?? 0
    }
}

// Extension to support custom initializer
extension CaptureSession {
    init(
        id: UUID,
        sessionName: String,
        startDate: Date,
        endDate: Date?,
        frameCount: Int,
        duration: TimeInterval,
        deviceModel: String,
        osVersion: String,
        cachedDiskUsage: Int64? = nil
    ) {
        self.id = id
        self.sessionName = sessionName
        self.startDate = startDate
        self.endDate = endDate
        self.frameCount = frameCount
        self.duration = duration
        self.deviceModel = deviceModel
        self.osVersion = osVersion
        self.cachedDiskUsage = cachedDiskUsage
    }
}
