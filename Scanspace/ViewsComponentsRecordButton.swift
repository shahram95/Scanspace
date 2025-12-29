//
//  RecordButton.swift
//  Scanspace
//
//  Created by Shahram Najam Syed on 12/29/25.
//

import SwiftUI

/// Custom record button with animated recording state
struct RecordButton: View {
    let isRecording: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            ZStack {
                // Outer ring
                Circle()
                    .strokeBorder(Color.white, lineWidth: 4)
                    .frame(width: 80, height: 80)
                
                // Inner shape
                if isRecording {
                    // Square when recording
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.red)
                        .frame(width: 32, height: 32)
                } else {
                    // Circle when not recording
                    Circle()
                        .fill(Color.red)
                        .frame(width: 64, height: 64)
                }
            }
        }
        .animation(.spring(response: 0.3), value: isRecording)
    }
}

#Preview {
    VStack(spacing: 40) {
        RecordButton(isRecording: false, action: {})
        RecordButton(isRecording: true, action: {})
    }
    .padding()
    .background(Color.black)
}
