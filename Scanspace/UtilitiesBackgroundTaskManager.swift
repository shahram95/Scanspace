//
//  BackgroundTaskManager.swift
//  Scanspace
//
//  Created by Shahram Najam Syed on 12/29/25.
//

import UIKit

/// Manages background task protection for critical operations
@MainActor
final class BackgroundTaskManager {
    
    private var backgroundTaskID: UIBackgroundTaskIdentifier = .invalid
    private var isTaskActive = false
    
    /// Begin a background task to protect critical work
    func beginBackgroundTask(named name: String = "Scanspace Recording") {
        guard !isTaskActive else { return }
        
        backgroundTaskID = UIApplication.shared.beginBackgroundTask(withName: name) { [weak self] in
            // Background time expired, clean up
            self?.endBackgroundTask()
        }
        
        isTaskActive = backgroundTaskID != .invalid
        
        if isTaskActive {
            print("🔄 Background task started: \(name)")
        } else {
            print("⚠️ Failed to start background task")
        }
    }
    
    /// End the current background task
    func endBackgroundTask() {
        guard isTaskActive, backgroundTaskID != .invalid else { return }
        
        UIApplication.shared.endBackgroundTask(backgroundTaskID)
        backgroundTaskID = .invalid
        isTaskActive = false
        
        print("✅ Background task ended")
    }
    
    /// Get remaining background time
    var remainingBackgroundTime: TimeInterval {
        UIApplication.shared.backgroundTimeRemaining
    }
    
    /// Check if we have significant background time remaining
    var hasSignificantBackgroundTime: Bool {
        remainingBackgroundTime > 30.0 // At least 30 seconds
    }
}
