import SwiftUI
import AppKit

// MARK: - Native macOS Window Chrome Configuration

/// Configures the hosting NSWindow for seamless full-size content view with a completely transparent,
/// borderless titlebar so SwiftUI top-bar buttons sit cleanly beside the traffic lights and remain 100% clickable.
struct NativeWindowConfigurator: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        WindowConfigNSView()
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        (nsView as? WindowConfigNSView)?.configureWindowIfNeeded()
    }

    private final class WindowConfigNSView: NSView {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            configureWindowIfNeeded()
        }

        func configureWindowIfNeeded() {
            guard let window = self.window else { return }
            if !window.styleMask.contains(.fullSizeContentView) {
                window.styleMask.insert(.fullSizeContentView)
            }
            window.titleVisibility = .hidden
            window.titlebarAppearsTransparent = true
            window.titlebarSeparatorStyle = .none
            window.isMovableByWindowBackground = true
            window.standardWindowButton(.closeButton)?.isHidden = false
            window.standardWindowButton(.miniaturizeButton)?.isHidden = false
            window.standardWindowButton(.zoomButton)?.isHidden = false
        }
    }
}
