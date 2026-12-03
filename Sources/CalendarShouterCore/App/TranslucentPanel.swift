import AppKit
import SwiftUI

/// Builds the translucent panels the app floats above other windows, so every such panel
/// shares the same material, shape and reveal.
@MainActor
enum TranslucentPanel {
	/// Configures `panel` to show `content` on a rounded material spanning `width`.
	///
	/// `panel` must be created with a `.titled` + `.fullSizeContentView` style mask. The window
	/// has to be a real titled window to get the frame's rim highlight, and it has to be opaque:
	/// a non-opaque window loses that highlight. The title bar itself is hidden below, so the
	/// panel still reads as a floating card.
	///
	/// The panel is sized to the content's height.
	static func configure<Content: View>(_ panel: NSPanel, content: Content, width: CGFloat) {
		panel.isFloatingPanel = true
		// Stay above ordinary windows so the panel is not lost behind them.
		panel.level = .floating
		panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
		panel.titlebarAppearsTransparent = true
		panel.titleVisibility = .hidden
		for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
			panel.standardWindowButton(button)?.isHidden = true
		}
		panel.isOpaque = true
		panel.backgroundColor = .windowBackgroundColor
		panel.hasShadow = true
		panel.isMovableByWindowBackground = true
		panel.hidesOnDeactivate = false
		panel.isReleasedWhenClosed = false
		panel.animationBehavior = .utilityWindow

		let hostingView = NSHostingView(rootView: content)
		// `fullSizeContentView` makes AppKit report the hidden title bar as a safe-area inset,
		// which SwiftUI honours by leaving its top empty.
		hostingView.safeAreaRegions = []
		hostingView.frame = NSRect(x: 0, y: 0, width: width, height: 200)
		hostingView.layoutSubtreeIfNeeded()
		// Sized to the content, with no minimum: a taller panel would centre the
		// content and inflate the apparent top and bottom padding.
		let height = hostingView.fittingSize.height

		// The material behind the content is what gives the panel its
		// Quick Look-like translucency. A `behindWindow` material is composited by the window
		// server in the *window's* shape, so a titled window's own rounded corners clip it —
		// no mask image is needed, and one would fight the window's radius with a visible
		// second edge.
		let effectView = NSVisualEffectView(
			frame: NSRect(x: 0, y: 0, width: width, height: height)
		)
		effectView.material = .hudWindow
		effectView.blendingMode = .behindWindow
		effectView.state = .active

		// `hudWindow` alone lets a dark window behind it pull the panel down to mid grey
		// (measured: 136 over black, 245 over white), where the black label sits poorly.
		// A wash of white in light and black in dark evens the tone out.
		let tintView = MaterialTintView(frame: effectView.bounds)
		tintView.autoresizingMask = [.width, .height]
		effectView.addSubview(tintView)

		hostingView.frame = effectView.bounds
		hostingView.autoresizingMask = [.width, .height]
		effectView.addSubview(hostingView)

		panel.contentView = effectView
		panel.setContentSize(NSSize(width: width, height: height))
	}

	/// Centres `panel` on the main screen.
	static func center(_ panel: NSPanel) {
		guard let screen = NSScreen.main else {
			panel.center()
			return
		}
		let visibleFrame = screen.visibleFrame
		let size = panel.frame.size
		panel.setFrameOrigin(
			NSPoint(
				x: visibleFrame.midX - size.width / 2,
				y: visibleFrame.midY - size.height / 2
			)
		)
	}

	/// Shows `panel` without activating the app, so the user's current app keeps focus.
	static func fadeIn(_ panel: NSPanel) {
		panel.alphaValue = 0
		panel.orderFrontRegardless()
		NSAnimationContext.runAnimationGroup { context in
			context.duration = 0.15
			panel.animator().alphaValue = 1
		}
		clearInitialFocus(in: panel)
	}

	/// Leaves the panel, rather than its first control, as the first responder once it appears.
	///
	/// SwiftUI hands first responder to the content's first control as the panel is shown, which
	/// draws that control's focus ring before the user has touched the keyboard. AppKit itself
	/// reserves the ring for keyboard navigation, so the ring comes back on the first Tab — this
	/// only removes the ring nothing asked for. Cleared on the next run loop turn, since SwiftUI
	/// sets the responder after the panel is ordered front.
	private static func clearInitialFocus(in panel: NSPanel) {
		DispatchQueue.main.async { [weak panel] in
			MainActor.assumeIsolated {
				guard let panel, panel.isVisible else { return }
				_ = panel.makeFirstResponder(nil)
			}
		}
	}

}

/// Lays a flat wash over the panel's material so its tone stops following the window behind it.
///
/// `NSVisualEffectView` composites the material in the window server, so this cannot be a layer
/// on the content: it has to be a view above the effect view and below the content.
private final class MaterialTintView: NSView {
	private static let opacity: CGFloat = 0.25

	override init(frame: NSRect) {
		super.init(frame: frame)
		wantsLayer = true
		refresh()
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) { fatalError() }

	override func viewDidChangeEffectiveAppearance() {
		super.viewDidChangeEffectiveAppearance()
		refresh()
	}

	private func refresh() {
		effectiveAppearance.performAsCurrentDrawingAppearance {
			// White in light appearance deepens the wash; in dark it has to be black, or the
			// panel goes grey under the white label the dark appearance uses.
			let isDark = effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
			let baseTint = isDark ? NSColor.black : NSColor.white
			layer?.backgroundColor = baseTint.withAlphaComponent(Self.opacity).cgColor
		}
	}
}
