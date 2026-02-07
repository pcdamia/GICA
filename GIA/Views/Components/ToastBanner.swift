import SwiftUI

/// Small banner that auto-dismisses. Use with .overlay and optional binding.
struct ToastBanner: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Capsule().fill(Color.primary.opacity(0.85)))
            .padding(.top, 8)
    }
}

/// View modifier to show a toast that clears after delay.
struct ToastModifier: ViewModifier {
    @Binding var message: String?
    var duration: TimeInterval = 2.5

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if let msg = message {
                    ToastBanner(text: msg)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
                                withAnimation { message = nil }
                            }
                        }
                }
            }
            .animation(.easeInOut(duration: 0.2), value: message)
    }
}

extension View {
    func toast(message: Binding<String?>, duration: TimeInterval = 2.5) -> some View {
        modifier(ToastModifier(message: message, duration: duration))
    }
}
