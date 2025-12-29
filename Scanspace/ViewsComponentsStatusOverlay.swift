//
//  StatusOverlay.swift
//  Scanspace
//
//  Created by Shahram Najam Syed on 12/29/25.
//

import SwiftUI
import ARKit

/// Status overlay showing capture information
struct StatusOverlay: View {
    let isRecording: Bool
    let frameCount: Int
    let duration: TimeInterval
    let trackingState: ARCamera.TrackingState
    let diskUsage: Int64
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Recording indicator
            if isRecording {
                HStack(spacing: 8) {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 12, height: 12)
                        .opacity(pulseOpacity)
                    
                    Text("Recording")
                        .font(.headline)
                        .foregroundColor(.white)
                }
            }
            
            // Duration
            HStack {
                Image(systemName: "timer")
                    .foregroundColor(.white)
                Text(duration.formattedDuration())
                    .font(.system(.body, design: .monospaced))
                    .foregroundColor(.white)
            }
            
            // Frame count
            HStack {
                Image(systemName: "camera.metering.multispot")
                    .foregroundColor(.white)
                Text("\(frameCount) frames")
                    .font(.system(.body, design: .monospaced))
                    .foregroundColor(.white)
            }
            
            // Tracking state
            HStack {
                Image(systemName: trackingStateIcon)
                    .foregroundColor(trackingStateColor)
                Text(trackingState.displayString)
                    .font(.body)
                    .foregroundColor(trackingStateColor)
            }
            
            // Disk usage
            if isRecording {
                HStack {
                    Image(systemName: "internaldrive")
                        .foregroundColor(.white)
                    Text(diskUsage.formattedBytes())
                        .font(.system(.body, design: .monospaced))
                        .foregroundColor(.white)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.black.opacity(0.6))
        )
    }
    
    // MARK: - Computed Properties
    
    private var pulseOpacity: Double {
        isRecording ? 1.0 : 0.3
    }
    
    private var trackingStateIcon: String {
        switch trackingState {
        case .normal:
            return "checkmark.circle.fill"
        case .limited:
            return "exclamationmark.triangle.fill"
        case .notAvailable:
            return "xmark.circle.fill"
        }
    }
    
    private var trackingStateColor: Color {
        switch trackingState {
        case .normal:
            return .green
        case .limited:
            return .yellow
        case .notAvailable:
            return .red
        }
    }
}

#Preview {
    ZStack {
        Color.black
        StatusOverlay(
            isRecording: true,
            frameCount: 150,
            duration: 5.0,
            trackingState: .normal,
            diskUsage: 1_234_567_890
        )
    }
}
