import AppKit

// MARK: - Appearance & Theme Helpers

enum HubTheme {
    static let windowWidth: CGFloat = 500
    static let initialHeight: CGFloat = 420
    static let minHeight: CGFloat = 400
    static let maxAutoHeight: CGFloat = 620
    static let maxManualHeight: CGFloat = 680
    static let titlebarHeight: CGFloat = 44

    static let successGreen = NSColor(srgbRed: 0.11, green: 0.66, blue: 0.33, alpha: 1.0)
    static let lightWindowBg = NSColor(srgbRed: 250.0 / 255.0, green: 250.0 / 255.0, blue: 252.0 / 255.0, alpha: 1.0)

    static func isDark(_ appearance: NSAppearance) -> Bool {
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
    }

    static func makeLabel(
        _ text: String = "",
        size: CGFloat,
        weight: NSFont.Weight = .regular,
        monospaced: Bool = false,
        color: NSColor = .labelColor,
        singleLine: Bool = true
    ) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = monospaced
            ? NSFont.monospacedSystemFont(ofSize: size, weight: weight)
            : NSFont.systemFont(ofSize: size, weight: weight)
        label.textColor = color
        label.isEditable = false
        label.isSelectable = false
        label.isBezeled = false
        label.drawsBackground = false
        label.translatesAutoresizingMaskIntoConstraints = false
        if singleLine {
            label.maximumNumberOfLines = 1
            label.lineBreakMode = .byTruncatingTail
            label.cell?.usesSingleLineMode = true
            label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        } else {
            label.maximumNumberOfLines = 0
            label.lineBreakMode = .byWordWrapping
            label.cell?.wraps = true
        }
        return label
    }

    static func symbolImage(
        _ name: String,
        size: CGFloat,
        weight: NSFont.Weight = .regular
    ) -> NSImage? {
        let config = NSImage.SymbolConfiguration(pointSize: size, weight: weight)
        return NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(config)
    }

    @MainActor
    static func makeSymbolView(
        _ name: String,
        size: CGFloat,
        weight: NSFont.Weight = .regular,
        tint: NSColor
    ) -> NSImageView {
        let iv = NSImageView()
        iv.translatesAutoresizingMaskIntoConstraints = false
        iv.image = symbolImage(name, size: size, weight: weight)
        iv.contentTintColor = tint
        return iv
    }

    private final class FullWidthStackView: NSStackView {
        private let trackedViews = NSHashTable<NSView>.weakObjects()

        private func pinFullWidth(_ view: NSView) {
            guard view.superview === self else { return }
            NSLayoutConstraint.activate([
                view.leadingAnchor.constraint(equalTo: leadingAnchor),
                view.trailingAnchor.constraint(equalTo: trailingAnchor),
            ])
        }

        override func addArrangedSubview(_ view: NSView) {
            trackedViews.add(view)
            super.addArrangedSubview(view)
            pinFullWidth(view)
        }

        override func insertArrangedSubview(_ view: NSView, at index: Int) {
            trackedViews.add(view)
            super.insertArrangedSubview(view, at: index)
            pinFullWidth(view)
        }

        override func removeArrangedSubview(_ view: NSView) {
            trackedViews.remove(view)
            super.removeArrangedSubview(view)
        }

        override func didAddSubview(_ subview: NSView) {
            super.didAddSubview(subview)
            if trackedViews.contains(subview) {
                pinFullWidth(subview)
            }
        }
    }

    static func makeStack(
        _ views: [NSView] = [],
        orientation: NSUserInterfaceLayoutOrientation,
        alignment: NSLayoutConstraint.Attribute,
        spacing: CGFloat = 0
    ) -> NSStackView {
        if orientation == .vertical && alignment == .width {
            let stack = FullWidthStackView()
            stack.orientation = .vertical
            stack.alignment = .leading
            stack.spacing = spacing
            stack.translatesAutoresizingMaskIntoConstraints = false
            for view in views {
                stack.addArrangedSubview(view)
            }
            return stack
        }
        let stack = NSStackView(views: views)
        stack.orientation = orientation
        stack.alignment = alignment
        stack.spacing = spacing
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }

    static func makeSpacer(
        minWidth: CGFloat = 0,
        priority: NSLayoutConstraint.Priority = .defaultLow
    ) -> NSView {
        let spacer = NSView()
        spacer.translatesAutoresizingMaskIntoConstraints = false
        spacer.setContentHuggingPriority(priority, for: .horizontal)
        spacer.setContentCompressionResistancePriority(priority, for: .horizontal)
        if minWidth > 0 {
            spacer.widthAnchor.constraint(greaterThanOrEqualToConstant: minWidth).isActive = true
        }
        return spacer
    }

    @MainActor
    static func makeDivider(alpha: CGFloat = 0.45, leadingInset: CGFloat = 0) -> NSView {
        let line = ThemedView(style: .fill(.labelColor, lightAlpha: alpha * 0.16, darkAlpha: alpha * 0.18))
        line.pinSize(height: 1)
        guard leadingInset > 0 else { return line }
        let container = NSView()
        container.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(line)
        line.pinEdges(to: container, leading: leadingInset)
        return container
    }

    @MainActor
    static func makeCard(
        warningBanner: Bool = false,
        cornerRadius: CGFloat = 14,
        hasShadow: Bool = true
    ) -> ThemedView {
        let card = ThemedView(style: warningBanner ? .warningBanner : .card(hasShadow: hasShadow))
        if let layer = card.layer {
            layer.cornerRadius = cornerRadius
            layer.cornerCurve = .continuous
            layer.borderWidth = 1
            layer.masksToBounds = false
            if hasShadow && !warningBanner {
                layer.shadowRadius = 6
                layer.shadowOffset = CGSize(width: 0, height: -2)
                layer.shadowOpacity = 1
            }
        }
        return card
    }

    @MainActor
    static func makeDot(size: CGFloat, color: NSColor) -> ThemedView {
        let dot = ThemedView(style: .fill(color))
        dot.layer?.cornerRadius = size / 2
        dot.pinSize(width: size, height: size)
        return dot
    }
}

extension NSView {
    func pinEdges(
        to other: NSView,
        top: CGFloat = 0,
        leading: CGFloat = 0,
        bottom: CGFloat = 0,
        trailing: CGFloat = 0
    ) {
        NSLayoutConstraint.activate([
            leadingAnchor.constraint(equalTo: other.leadingAnchor, constant: leading),
            trailingAnchor.constraint(equalTo: other.trailingAnchor, constant: -trailing),
            topAnchor.constraint(equalTo: other.topAnchor, constant: top),
            bottomAnchor.constraint(equalTo: other.bottomAnchor, constant: -bottom)
        ])
    }

    func pinEdges(to other: NSView, horizontal: CGFloat, vertical: CGFloat) {
        pinEdges(to: other, top: vertical, leading: horizontal, bottom: vertical, trailing: horizontal)
    }

    func pinEdges(to other: NSView, inset: CGFloat) {
        pinEdges(to: other, top: inset, leading: inset, bottom: inset, trailing: inset)
    }

    func pinSize(width: CGFloat? = nil, height: CGFloat? = nil) {
        if let width {
            widthAnchor.constraint(equalToConstant: width).isActive = true
        }
        if let height {
            heightAnchor.constraint(equalToConstant: height).isActive = true
        }
    }

    func pinCenter(in other: NSView) {
        NSLayoutConstraint.activate([
            centerXAnchor.constraint(equalTo: other.centerXAnchor),
            centerYAnchor.constraint(equalTo: other.centerYAnchor)
        ])
    }
}

// MARK: - Pure-Swift Composite Hub Components

@MainActor
struct ShareTabButton {
    let control = HubActionControl()
    private let dot = HubTheme.makeDot(size: 6, color: .systemGreen)
    private let label: NSTextField

    init(title: String, onSelect: @escaping () -> Void) {
        self.label = HubTheme.makeLabel(title, size: 11.5, weight: .medium, color: .secondaryLabelColor)
        label.setContentHuggingPriority(.required, for: .horizontal)
        label.setContentCompressionResistancePriority(.required, for: .horizontal)
        control.wantsLayer = true
        control.translatesAutoresizingMaskIntoConstraints = false
        control.customAccessibilityRole = .radioButton
        control.customAccessibilityLabel = title
        control.customAccessibilityValue = 0
        control.focusRingCornerRadius = 6
        control.layer?.cornerRadius = 6
        control.layer?.cornerCurve = .continuous
        control.onClick = onSelect

        let stack = HubTheme.makeStack([dot, label], orientation: .horizontal, alignment: .centerY, spacing: 5)
        control.addSubview(stack)
        stack.pinEdges(to: control, horizontal: 9, vertical: 4)

        control.onAppearance = { ctrl, dark, _ in
            guard let layer = ctrl.layer else { return }
            if (ctrl.customAccessibilityValue as? Int) == 1 {
                layer.backgroundColor = (dark ? NSColor.white.withAlphaComponent(0.14) : NSColor.controlBackgroundColor).cgColor
                layer.borderWidth = dark ? 0.75 : 0
                layer.borderColor = (dark ? NSColor.white.withAlphaComponent(0.10) : NSColor.clear).cgColor
                layer.shadowColor = NSColor.black.withAlphaComponent(dark ? 0.25 : 0.08).cgColor
                layer.shadowRadius = 1.5
                layer.shadowOffset = CGSize(width: 0, height: -0.5)
                layer.shadowOpacity = 1
            } else {
                layer.backgroundColor = NSColor.clear.cgColor
                layer.borderWidth = 0
                layer.shadowOpacity = 0
            }
        }
    }

    func update(selected: Bool, active: Bool) {
        control.customAccessibilityValue = selected ? 1 : 0
        label.font = NSFont.systemFont(ofSize: 11.5, weight: selected ? .semibold : .medium)
        label.textColor = selected ? .labelColor : .secondaryLabelColor
        dot.style = .fill(active ? .systemGreen : NSColor.secondaryLabelColor.withAlphaComponent(0.35))
        control.refreshAppearance()
    }
}

@MainActor
private struct PermissionRow {
    let view = NSView()
    private let iconName: String
    private let badge: IconBadge
    private let titleLabel = HubTheme.makeLabel("", size: 13, weight: .semibold)
    private let subtitleLabel = HubTheme.makeLabel("", size: 11.5, color: .secondaryLabelColor)
    private let grantedStack: NSStackView
    private let grantedText = HubTheme.makeLabel("", size: 12, weight: .medium, color: .systemGreen)
    private let grantButton = ModernButton(variant: .primary, compact: true, title: AppLanguage.shared.t("perm.grant"))

    init(icon: String, onGrant: @escaping () -> Void) {
        self.iconName = icon
        self.badge = IconBadge(
            size: 28,
            cornerRadius: 8,
            symbol: icon,
            symbolSize: 12.5,
            symbolWeight: .semibold,
            tone: .warning
        )

        let grantedIcon = HubTheme.makeSymbolView("checkmark.circle.fill", size: 12, tint: .systemGreen)
        grantedText.setContentHuggingPriority(.required, for: .horizontal)
        grantedText.setContentCompressionResistancePriority(.required, for: .horizontal)
        self.grantedStack = HubTheme.makeStack([grantedIcon, grantedText], orientation: .horizontal, alignment: .centerY, spacing: 4)
        grantedStack.edgeInsets = NSEdgeInsets(top: 0, left: 6, bottom: 0, right: 6)

        view.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        subtitleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        grantButton.onClick = onGrant

        let textStack = HubTheme.makeStack([titleLabel, subtitleLabel], orientation: .vertical, alignment: .leading, spacing: 1.5)
        let spacer = HubTheme.makeSpacer(minWidth: 8, priority: .init(1))
        let row = HubTheme.makeStack([badge.view, textStack, spacer, grantedStack, grantButton], orientation: .horizontal, alignment: .centerY, spacing: 11)
        view.addSubview(row)
        row.pinEdges(to: view, horizontal: 11, vertical: 9)
    }

    func update(title: String, subtitle: String, granted: Bool, primaryCTA: Bool, grantedLabel: String, grantLabel: String) {
        badge.configure(symbol: granted ? "checkmark" : iconName, tone: granted ? .success : .warning)
        titleLabel.stringValue = title
        titleLabel.textColor = granted ? .secondaryLabelColor : .labelColor
        subtitleLabel.stringValue = subtitle
        grantedText.stringValue = grantedLabel
        grantButton.variant = primaryCTA ? .primary : .secondary
        grantButton.configure(title: grantLabel)
        grantedStack.isHidden = !granted
        grantButton.isHidden = granted
    }
}

@MainActor
struct PermissionsBanner {
    let view = HubTheme.makeCard(warningBanner: true, cornerRadius: 14, hasShadow: false)
    private let headerTitle = HubTheme.makeLabel("", size: 13.5, weight: .semibold)
    private let screenRow: PermissionRow
    private let accessRow: PermissionRow

    init(onRequestPermission: @escaping (String) -> Void) {
        let headerBadge = IconBadge(
            size: 22,
            cornerRadius: 6.5,
            symbol: "hand.raised.fill",
            symbolSize: 11,
            symbolWeight: .semibold,
            tone: .warningStrong
        )
        self.screenRow = PermissionRow(icon: "record.circle") { onRequestPermission("screen") }
        self.accessRow = PermissionRow(icon: "cursorarrow.click.2") { onRequestPermission("control") }

        let headerRow = HubTheme.makeStack([headerBadge.view, headerTitle], orientation: .horizontal, alignment: .centerY, spacing: 8)
        let innerCard = HubTheme.makeCard(cornerRadius: 11, hasShadow: false)
        let rowsStack = HubTheme.makeStack([screenRow.view, HubTheme.makeDivider(alpha: 0.45, leadingInset: 48), accessRow.view], orientation: .vertical, alignment: .width)
        innerCard.addSubview(rowsStack)
        rowsStack.pinEdges(to: innerCard)

        let mainStack = HubTheme.makeStack([headerRow, innerCard], orientation: .vertical, alignment: .width, spacing: 11)
        view.addSubview(mainStack)
        mainStack.pinEdges(to: view, inset: 14)
    }

    func update(state: HubState, lang: AppLanguage) {
        headerTitle.stringValue = lang.t("perm.title")
        screenRow.update(
            title: lang.t("perm.screenName"),
            subtitle: lang.t("perm.screenDesc"),
            granted: state.screenRecording,
            primaryCTA: !state.screenRecording,
            grantedLabel: lang.t("perm.granted"),
            grantLabel: lang.t("perm.grant")
        )
        accessRow.update(
            title: lang.t("perm.accessibilityName"),
            subtitle: lang.t("perm.accessibilityDesc"),
            granted: state.accessibility,
            primaryCTA: state.screenRecording && !state.accessibility,
            grantedLabel: lang.t("perm.granted"),
            grantLabel: lang.t("perm.grant")
        )
    }
}
