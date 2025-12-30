//
//  PermissionSetupView.swift
//  Scanspace
//
//  Created by Shahram Najam Syed on 12/29/25.
//

import SwiftUI

/// View displayed when camera permissions are needed
struct PermissionSetupView: View {
    let onRetry: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 30) {
                // Icon
                Image(systemName: "camera.fill")
                    .font(.system(size: 80))
                    .foregroundColor(.white)
                
                // Title
                Text("Camera Access Required")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                // Description
                VStack(spacing: 15) {
                    Text("Scanspace needs camera access to:")
                        .font(.headline)
                        .foregroundColor(.white.opacity(0.9))
                    
                    VStack(alignment: .leading, spacing: 10) {
                        PermissionReasonRow(
                            icon: "video.fill",
                            text: "Capture 4K RGB video"
                        )
                        PermissionReasonRow(
                            icon: "point.3.filled.connected.trianglepath.dotted",
                            text: "Record LiDAR depth maps"
                        )
                        PermissionReasonRow(
                            icon: "arrow.trianglehead.turn.up.right.diamond.fill",
                            text: "Track camera poses in 3D space"
                        )
                    }
                }
                .padding(.horizontal)
                
                // Instructions
                VStack(spacing: 12) {
                    Text("To enable camera access:")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.7))
                    
                    VStack(alignment: .leading, spacing: 8) {
                        InstructionStep(number: 1, text: "Open Settings app")
                        InstructionStep(number: 2, text: "Go to Privacy & Security > Camera")
                        InstructionStep(number: 3, text: "Enable access for Scanspace")
                    }
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.white.opacity(0.1))
                )
                .padding(.horizontal)
                
                // Buttons
                VStack(spacing: 15) {
                    Button {
                        if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(settingsURL)
                        }
                    } label: {
                        HStack {
                            Image(systemName: "gear")
                            Text("Open Settings")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.blue)
                        )
                    }
                    
                    Button {
                        onRetry()
                    } label: {
                        HStack {
                            Image(systemName: "arrow.clockwise")
                            Text("Try Again")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.white.opacity(0.2))
                        )
                    }
                }
                .padding(.horizontal, 40)
            }
            .padding()
        }
    }
}

// MARK: - Supporting Views

struct PermissionReasonRow: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(.blue)
                .frame(width: 30)
            
            Text(text)
                .font(.body)
                .foregroundColor(.white.opacity(0.9))
            
            Spacer()
        }
    }
}

struct InstructionStep: View {
    let number: Int
    let text: String
    
    var body: some View {
        HStack(spacing: 12) {
            Text("\(number)")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(.white)
                .frame(width: 24, height: 24)
                .background(
                    Circle()
                        .fill(Color.blue)
                )
            
            Text(text)
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.9))
            
            Spacer()
        }
    }
}

#Preview {
    PermissionSetupView(onRetry: {})
}
