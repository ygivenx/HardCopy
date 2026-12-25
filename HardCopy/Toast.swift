import SwiftUI

struct Toast: Identifiable {
    let id = UUID()
    let message: String
    var undo: (() -> Void)?
}

extension View {
    /// Shows a short message at the bottom, which goes away by itself.
    func toast(_ toast: Binding<Toast?>) -> some View {
        overlay(alignment: .bottom) {
            if let current = toast.wrappedValue {
                ToastView(toast: current) { toast.wrappedValue = nil }
                    .id(current.id)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.2), value: toast.wrappedValue?.id)
    }
}

private struct ToastView: View {
    let toast: Toast
    let dismiss: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Text(toast.message)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let undo = toast.undo {
                Button {
                    dismiss()
                    undo()
                } label: {
                    Text("Undo")
                        .underline()
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 18)
        .frame(minHeight: 54)
        .background(Theme.yellow, in: RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal, 20)
        .padding(.bottom, 14)
        .task {
            UIAccessibility.post(notification: .announcement, argument: toast.message)
            try? await Task.sleep(for: .seconds(toast.undo == nil ? 2 : 5))
            if !Task.isCancelled { dismiss() }
        }
    }
}
