import SwiftUI
import YumouseCore

/// A single animation frame: its image and how long to show it.
struct PreviewFrame: Identifiable {
    let id = UUID()
    let image: NSImage
    let duration: TimeInterval
}

/// Plays a cursor's frames on a loop using each frame's own duration. A static
/// (single-frame) cursor simply shows that frame.
struct AnimatedCursorView: View {
    let frames: [PreviewFrame]
    var pixelSize: CGFloat = 44

    var body: some View {
        TimelineView(.animation) { context in
            Image(nsImage: currentFrame(at: context.date).image)
                .resizable()
                .interpolation(.none)
                .scaledToFit()
                .frame(width: pixelSize, height: pixelSize)
        }
    }

    private func currentFrame(at date: Date) -> PreviewFrame {
        guard frames.count > 1 else {
            return frames.first ?? PreviewFrame(image: NSImage(), duration: 1)
        }
        let total = frames.reduce(0) { $0 + max($1.duration, 0.0001) }
        guard total > 0 else { return frames[0] }
        // Deterministic phase from wall-clock time so all previews stay in sync.
        var t = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: total)
        for frame in frames {
            t -= max(frame.duration, 0.0001)
            if t < 0 { return frame }
        }
        return frames[frames.count - 1]
    }
}
