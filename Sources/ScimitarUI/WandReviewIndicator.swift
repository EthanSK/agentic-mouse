import AppKit
import SwiftUI

/// What the wand's bottom-centre reminder shows. Review selections are
/// "changes" or "files"; the create-chat status and the repeat-keys exit hint
/// temporarily take the slot.
enum WandIndicatorContent: Equatable {
    case review(String)
    case creatingChat
    case repeatKeysHint

    /// The pill's one title line.
    var title:String {
        switch self {
        case .review(let mode): return mode == "changes" ? "Review changes" : "Stage files"
        // Progress, not a promise: Agent Flow owns the actual chat.
        case .creatingChat: return "Creating chat…"
        // Ethan: "double click to exit so you don't get stuck".
        case .repeatKeysHint: return "Double-click to exit"
        }
    }
    var systemImage:String {
        switch self {
        case .review(let mode): return mode == "changes" ? "eye" : "doc.on.doc"
        case .creatingChat: return "square.and.pencil"
        case .repeatKeysHint: return "cursorarrow.click.2"
        }
    }
    /// Keep related instructions together. Only hints sharing a row need a dot.
    /// Ethan (2026-10-30): "Just say hold to stage selection, do the actual
    /// action" (it stages the selection; it is not a Git commit), and
    /// "double click for stage files mode. ... Use the word mode for things
    /// like that toggle". The double click toggles review ⇄ stage files.
    /// Ethan (2026-12-11): "Single click to exit" and explain the circles.
    /// Either direction can build a selection; reversing removes from that
    /// pending selection, without staging it. — GPT-6.1 Sol
    func hintRows(compact: Bool) -> [[String]] {
        guard case .review(let mode) = self else { return [] }
        let directions = "Circle clockwise or anticlockwise"
        let selection = "to add; reverse to remove"
        let hold = "Hold to stage selection"
        let exit = "Single click to exit"
        let toggle = "Double-click for \(WandReviewIndicatorView.toggleDestination(for: mode)) mode"
        if compact { return [[directions], [selection], [hold], [exit], [toggle]] }
        return [[directions + " " + selection], [hold, exit], [toggle]]
    }
}

/// A non-activating reminder of the wand's selected VS Code review mode, and
/// the same slot for the brief Creating chat… status and the Keys repeat
/// hint. Precedence: Creating chat…, then the hint, then the review mode. The
/// controller owns its lifetime; hiding the main HUD does not clear it. Since
/// 2026-10-30 the app no longer sends the repeat hint: it only applied while
/// the Keys HUD was open, whose centre now says "Double click to close", and
/// this capsule sat over that HUD's footer.
public final class WandReviewIndicator {
    private var panel:NSPanel?
    private var hosting:NSHostingView<WandReviewIndicatorView>?
    private var shown:WandIndicatorContent?
    /// The selected review mode is kept while an overlay covers it.
    private var reviewMode:String?
    private var creatingChat=false
    private var hudAnimations=true
    private var repeatKeysHint=false
    private var placementAnchor: WandHUDPlacement.Anchor?
    private var screenProvider:()->NSScreen? = {NSScreen.main}
    private var present:(NSPanel)->Void = {$0.orderFrontRegardless()}
    public init() {}
    init(screenProvider:@escaping ()->NSScreen?,present:@escaping (NSPanel)->Void) {
        self.screenProvider=screenProvider;self.present=present
    }
    public func setWandAnimations(_ enabled: Bool) {
        guard hudAnimations != enabled else { return }
        hudAnimations = enabled
        // Change an existing reminder in place without showing or moving a panel.
        guard let hosting else { return }
        let prior = hosting.rootView
        hosting.rootView = WandReviewIndicatorView(content: prior.content, maximumWidth: prior.maximumWidth, live: enabled)
    }
    public func update(mode:String?) {
        reviewMode = mode.flatMap { ["changes","files"].contains($0) ? $0 : nil }
        render()
    }
    /// Shows Creating chat… in the review slot. False restores the current
    /// review selection, or hides the reminder when there is none.
    public func setCreatingChat(_ active:Bool) {
        creatingChat=active
        render()
    }
    /// Shows Double-click to exit while the wand's Keys HUD is repeating keys.
    /// False restores whatever lower-priority content remains, or hides.
    public func setRepeatKeysHint(_ active:Bool) {
        guard repeatKeysHint != active else { return }
        repeatKeysHint=active
        render()
    }
    var isVisible:Bool { panel != nil }
    var currentContent:WandIndicatorContent? { shown }
    private var desired:WandIndicatorContent? {
        if creatingChat { return .creatingChat }
        if repeatKeysHint { return .repeatKeysHint }
        return reviewMode.map(WandIndicatorContent.review)
    }
    private func render() {
        guard let content=desired, let screen=screenProvider() else {
            shown=nil;hosting=nil;panel?.orderOut(nil);panel=nil;placementAnchor=nil;return
        }
        // Never wider than the visible screen, so placement can keep it on it.
        let maximumWidth=max(1,screen.visibleFrame.width-24)
        let frame=indicatorFrame(on:screen,size:WandReviewIndicatorView.size(for:content,maximumWidth:maximumWidth))
        let rootView=WandReviewIndicatorView(content:content,maximumWidth:maximumWidth,live:hudAnimations)
        if let panel {
            // Same panel and anchor: swapping content keeps the pill's
            // centre; only the review reminder needs extra height.
            if panel.frame.size != frame.size { panel.setFrame(frame,display:true) }
            else { panel.setFrameOrigin(frame.origin) }
            if shown != content || hosting?.rootView.maximumWidth != maximumWidth {shown=content;hosting?.rootView=rootView}
            return
        }
        shown=content
        let p=NSPanel(contentRect:frame,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        p.isOpaque=false;p.backgroundColor = .clear;p.hasShadow=true;p.level = NSWindow.Level(rawValue:NSWindow.Level.floating.rawValue+2)
        p.hidesOnDeactivate=false;p.ignoresMouseEvents=true;p.collectionBehavior=[.canJoinAllSpaces,.fullScreenAuxiliary]
        let view=NSHostingView(rootView:rootView)
        p.contentView=view;hosting=view
        panel=p;present(p)
    }
    private func indicatorFrame(on screen:NSScreen,size:NSSize)->NSRect {
        if placementAnchor == nil { placementAnchor = .init() }
        return placementAnchor!.frame(size:size,on:screen)
    }

}
/// Ethan (2026-12-13): put the instructions over “two or three lines”
/// instead of one very wide strip. Keep the status-only pills unchanged.
struct WandReviewIndicatorView:View {
    let content:WandIndicatorContent
    /// The visible screen's limit; nil measures the natural width.
    let maximumWidth:CGFloat?
    /// The real panel animates its background. Anything drawn offscreen keeps
    /// the finished picture, because ImageRenderer cannot draw AppKit layers.
    let live:Bool
    init(mode:String) { content = .review(mode);maximumWidth=nil;live=false }
    init(content:WandIndicatorContent,maximumWidth:CGFloat?=nil,live:Bool=false) {
        self.content=content;self.maximumWidth=maximumWidth;self.live=live
    }
    var mode:String? {
        if case .review(let mode)=content { return mode }
        return nil
    }
    /// Ethan reads these from a lounging distance (2026-10-30): a large title
    /// and, as he asked, a smaller subtitle (was 17 pt on two extra lines).
    static let titleSize:CGFloat = 22
    static let detailSize:CGFloat = 15
    static let iconSize:CGFloat = 20
    static let iconGap:CGFloat = 8
    static let lineSpacing:CGFloat = 2
    static let verticalPadding:CGFloat = 12
    /// Clear room between each line's ends and the capsule's curve.
    static let sidePadding:CGFloat = 24
    static let singleLineHeight:CGFloat = 60
    static let singleLineMinimumWidth:CGFloat = 280
    /// The separator: a small dot with an equal visible gap on both sides.
    static let dotDiameter:CGFloat = (detailSize*0.3).rounded(.toNearestOrEven)
    static let dotGap:CGFloat = 9

    static func font(size:CGFloat,weight:NSFont.Weight)->NSFont {
        let base=NSFont.systemFont(ofSize:size,weight:weight)
        return base.fontDescriptor.withDesign(.rounded).flatMap{NSFont(descriptor:$0,size:size)} ?? base
    }
    static let titleFont=font(size:titleSize,weight:.semibold)
    static let detailFont=font(size:detailSize,weight:.medium)
    /// AppKit's measurement plus a little slack: SwiftUI's drawing of the
    /// same rounded font can be a point wider, which truncated a fitted line.
    static func textWidth(_ text:String,size:CGFloat,weight:NSFont.Weight)->CGFloat {
        ceil((text as NSString).size(withAttributes:[.font:font(size:size,weight:weight)]).width)+2
    }
    static func lineHeight(_ font:NSFont)->CGFloat { ceil(font.ascender-font.descender+font.leading) }
    /// SwiftUI centres the dot on the subtitle's line box; lift it to the
    /// visual centre of mixed-case text, half way between the x-height and
    /// cap-height centres, so it reads as vertically centred.
    static var dotLift:CGFloat {
        let font=detailFont
        return (font.xHeight+font.capHeight)/4-(font.ascender+font.descender)/2
    }
    static func hintLineWidth(_ hints:[String],scale:CGFloat=1)->CGFloat {
        guard !hints.isEmpty else { return 0 }
        return hints.map{textWidth($0,size:detailSize*scale,weight:.medium)}.reduce(0,+)
            + CGFloat(hints.count-1)*(dotDiameter+2*dotGap)*scale
    }
    static func titleLineWidth(_ title:String,scale:CGFloat=1)->CGFloat {
        (iconSize+iconGap)*scale+textWidth(title,size:titleSize*scale,weight:.semibold)
    }
    private static func contentHeight(lines:Int)->CGFloat {
        lineHeight(titleFont) + CGFloat(lines - 1) * (lineSpacing + lineHeight(detailFont))
    }
    /// Horizontal inset for a pill `height` tall: the side padding plus how far
    /// the capsule's round ends cut into the outermost rows.
    static func contentInset(height:CGFloat,lines:Int)->CGFloat {
        let radius=height/2,reach=min(radius,contentHeight(lines:lines)/2)
        return ceil(sidePadding+radius-sqrt(radius*radius-reach*reach))
    }
    struct Layout {
        let size: NSSize
        let rows: [[String]]
        let inset: CGFloat
        let titleScale: CGFloat
        let hintScale: CGFloat
    }

    /// The panel and SwiftUI use the same rows, including the separator widths
    /// and clearance at the capsule ends. Reflow before shrinking below 12 pt.
    static func layout(for content: WandIndicatorContent, maximumWidth: CGFloat? = nil) -> Layout {
        func fit(compact: Bool) -> Layout {
            let rows = content.hintRows(compact: compact)
            let lines = 1 + rows.count
            let height = rows.isEmpty ? singleLineHeight : ceil(contentHeight(lines: lines) + 2 * verticalPadding)
            let curveInset = contentInset(height: height, lines: lines)
            // The single-line motifs have an illustration at each end. Keep
            // the label between them when space allows.
            let fullInset = rows.isEmpty ? height : curveInset
            func widestHint(_ scale: CGFloat) -> CGFloat {
                rows.map { hintLineWidth($0, scale: scale) }.max() ?? 0
            }
            let textWidth = max(titleLineWidth(content.title), widestHint(1))
            let natural = max(singleLineMinimumWidth, ceil(textWidth + 2 * fullInset))
            let width = min(maximumWidth ?? natural, natural)
            // Spend optional side padding before reducing the font. Keep
            // clearance for the full capsule curve even in a 300 pt window.
            let minimumInset = curveInset - sidePadding + 2
            let availableInset = floor((width - textWidth) / 2)
            let inset = min(fullInset, max(minimumInset, availableInset))
            let room = width - 2 * inset
            // Remeasure at the actual size: small type is relatively wider.
            func scale(_ measure: (CGFloat) -> CGFloat) -> CGFloat {
                if measure(1) <= room { return 1 }
                var low: CGFloat = 0.1
                var high: CGFloat = 1
                for _ in 0..<10 {
                    let mid = (low + high) / 2
                    if measure(mid) <= room { low = mid } else { high = mid }
                }
                return low
            }
            return Layout(size: NSSize(width: width, height: height), rows: rows, inset: inset,
                          titleScale: scale { titleLineWidth(content.title, scale: $0) },
                          hintScale: scale(widestHint))
        }
        let regular = fit(compact: false)
        return regular.hintScale * detailSize < 12 ? fit(compact: true) : regular
    }

    static func size(for content: WandIndicatorContent, maximumWidth: CGFloat? = nil) -> NSSize {
        layout(for: content, maximumWidth: maximumWidth).size
    }
    /// The mode a double click switches to from `mode`.
    static func toggleDestination(for mode:String)->String {
        mode == "changes" ? "Stage files" : "Review changes"
    }
    func titleLine(scale: CGFloat) -> some View {
        HStack(spacing: Self.iconGap * scale) {
            // Match titleLineWidth. A 20 pt symbol can otherwise be wider
            // than its point size, clipping “Double-click to exit”.
            Image(systemName: content.systemImage)
                .resizable()
                .scaledToFit()
                .fontWeight(.semibold)
                .frame(width: Self.iconSize * scale, height: Self.iconSize * scale)
            Text(content.title)
                .font(.system(size: Self.titleSize * scale, weight: .semibold, design: .rounded))
        }
        .lineLimit(1)
    }

    var body:some View {
        let layout = Self.layout(for: content, maximumWidth: maximumWidth)
        VStack(spacing:Self.lineSpacing) {
            titleLine(scale: layout.titleScale)
            ForEach(Array(layout.rows.enumerated()), id: \.offset) { _, row in
                let s = layout.hintScale
                HStack(alignment:.center,spacing:Self.dotGap*s) {
                    ForEach(Array(row.enumerated()),id:\.offset) { index,hint in
                        if index>0 {
                            Circle().frame(width:Self.dotDiameter*s,height:Self.dotDiameter*s)
                                .offset(y:-Self.dotLift*s).accessibilityHidden(true)
                        }
                        Text(hint).font(.system(size:Self.detailSize*s,weight:.medium,design:.rounded))
                    }
                }
            }
        }
            .foregroundStyle(Color.black)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal,layout.inset)
            .frame(width:layout.size.width,height:layout.size.height)
            // Ethan: each notice gets "a cool core animations based background
            // ... specific to its function". The colour still names the state
            // at a glance; the motif over it says what the state does. White
            // ink under black words can only raise their contrast.
            .background(WandMotifBackdrop(content:.pill(.notice(for:content)),live:live))
            .background(fill,in:Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(0.28),lineWidth:1))
            .accessibilityElement(children:.combine)
    }
    /// Each state keeps its known colour and warms or cools toward one end.
    /// Every stop is bright enough for black words.
    private var fill:LinearGradient {
        let colors:[Color]
        switch content {
        case .review(let mode):
            colors = mode == "changes" ? [.green,Color(red:0.62,green:0.95,blue:0.5)]
                : [Color(red:0.78,green:0.6,blue:1),Color(red:1,green:0.68,blue:0.9)]
        // The HUD's existing legend-toggle cyan: calm, distinct, legible in black.
        case .creatingChat: colors = [Color(red:0,green:205.0/255,blue:1),Color(red:0.6,green:0.8,blue:1)]
        // The arrow-key family's orange, matching the cards being repeated.
        case .repeatKeysHint: colors = [Color(red:1,green:170.0/255,blue:28.0/255),Color(red:1,green:0.84,blue:0.36)]
        }
        return LinearGradient(colors:colors,startPoint:.leading,endPoint:.trailing)
    }
}
