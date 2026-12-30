//
//  CameraIssueView.swift
//  HardCopy
//

import AVFoundation
import SwiftUI

/// A reason the camera can't be used.
enum CameraIssue {
    case accessDenied
    case unavailable

    /// The issue that is known before the camera starts, if any.
    static var current: CameraIssue? {
        if TestMode.cameraDenied { return .accessDenied }
        if TestMode.isActive { return nil }

        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .denied, .restricted:
            return .accessDenied
        default:
            return nil
        }
    }
}

/// Takes the place of the camera preview when the camera can't be used.
struct CameraIssueView: View {
    let issue: CameraIssue
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "camera.fill")
                .font(.largeTitle)
                .foregroundColor(Theme.mutedText)
                .accessibilityHidden(true)

            Text(title)
                .font(.headline)
                .foregroundColor(.primary)

            Text(message)
                .font(.subheadline)
                .foregroundColor(Theme.mutedText)
                .multilineTextAlignment(.center)

            if issue == .accessDenied {
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        openURL(url)
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(Color(red: 37/255, green: 99/255, blue: 235/255))
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, minHeight: 300)
        .background(Theme.card)
    }

    private var title: String {
        switch issue {
        case .accessDenied: return "Camera access is off"
        case .unavailable: return "Camera unavailable"
        }
    }

    private var message: String {
        switch issue {
        case .accessDenied: return "ClikCopy needs the camera to scan text. Turn on Camera for ClikCopy in Settings."
        case .unavailable: return "ClikCopy couldn't start the camera on this device."
        }
    }
}
