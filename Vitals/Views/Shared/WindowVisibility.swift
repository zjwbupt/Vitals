import AppKit
import SwiftUI

extension View {
    /// Reports whether the hosting window is really on screen. A menu bar panel is only ordered out
    /// when it closes, so `onAppear` and `onDisappear` are not a dependable signal for it.
    func onWindowVisibilityChange(_ action: @escaping (Bool) -> Void) -> some View {
        background(WindowVisibilityReader(action: action))
    }
}

private struct WindowVisibilityReader: NSViewRepresentable {
    let action: (Bool) -> Void

    func makeNSView(context: Context) -> ObserverView { ObserverView(action: action) }
    func updateNSView(_ view: ObserverView, context: Context) { view.action = action }

    final class ObserverView: NSView {
        var action: (Bool) -> Void

        init(action: @escaping (Bool) -> Void) {
            self.action = action
            super.init(frame: .zero)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

        override func viewWillMove(toWindow newWindow: NSWindow?) {
            super.viewWillMove(toWindow: newWindow)
            NotificationCenter.default.removeObserver(self, name: NSWindow.didChangeOcclusionStateNotification, object: nil)
            if let newWindow {
                NotificationCenter.default.addObserver(self, selector: #selector(report),
                                                       name: NSWindow.didChangeOcclusionStateNotification,
                                                       object: newWindow)
            }
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            // Deferred: SwiftUI state must not change while the view tree is being built.
            Task { [weak self] in self?.report() }
        }

        @objc private func report() {
            action(window?.occlusionState.contains(.visible) ?? false)
        }
    }
}
