import SwiftUI

struct MasonryLayout: Layout {
    var minimumColumnWidth: CGFloat = 360
    var spacing: CGFloat = 18

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? minimumColumnWidth
        let placement = place(subviews, in: width)
        return CGSize(width: width, height: placement.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let placement = place(subviews, in: bounds.width)
        for (subview, frame) in zip(subviews, placement.frames) {
            subview.place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(width: frame.width, height: frame.height))
        }
    }

    func columnCount(for width: CGFloat) -> Int {
        max(1, Int((width + spacing) / (minimumColumnWidth + spacing)))
    }

    private func place(_ subviews: Subviews, in width: CGFloat) -> (frames: [CGRect], height: CGFloat) {
        let columns = columnCount(for: width)
        let columnWidth = (width - spacing * CGFloat(columns - 1)) / CGFloat(columns)
        var heights = Array(repeating: CGFloat(0), count: columns)
        var frames: [CGRect] = []
        for subview in subviews {
            let column = heights.indices.min { heights[$0] < heights[$1] } ?? 0
            let height = subview.sizeThatFits(ProposedViewSize(width: columnWidth, height: nil)).height
            let top = heights[column] == 0 ? 0 : heights[column] + spacing
            frames.append(
                CGRect(x: CGFloat(column) * (columnWidth + spacing), y: top, width: columnWidth, height: height))
            heights[column] = top + height
        }
        return (frames, heights.max() ?? 0)
    }
}
