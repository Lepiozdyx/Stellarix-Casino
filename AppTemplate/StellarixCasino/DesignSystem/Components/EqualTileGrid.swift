import SwiftUI

/// Две колонки с высотой по самой высокой карточке при текущей ширине.
struct EqualTileGrid: Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard !subviews.isEmpty else { return .zero }

        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil }
            ?? ((subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0) * 2 + spacing)
        let tile = tileSize(for: width, subviews: subviews)
        let rows = CGFloat((subviews.count + 1) / 2)
        return CGSize(width: width, height: rows * tile.height + (rows - 1) * spacing)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let tile = tileSize(for: bounds.width, subviews: subviews)
        for (index, subview) in subviews.enumerated() {
            subview.place(
                at: CGPoint(x: bounds.minX + CGFloat(index % 2) * (tile.width + spacing),
                            y: bounds.minY + CGFloat(index / 2) * (tile.height + spacing)),
                anchor: .topLeading,
                proposal: ProposedViewSize(tile)
            )
        }
    }

    private func tileSize(for width: CGFloat, subviews: Subviews) -> CGSize {
        let columnWidth = max(0, (width - spacing) / 2)
        let proposal = ProposedViewSize(width: columnWidth, height: nil)
        let height = subviews.map { $0.sizeThatFits(proposal).height }.max() ?? 0
        return CGSize(width: columnWidth, height: height)
    }
}
