import UIKit
import Darwin

// TerminusChain — research demo UI (UIKit).
//
// Visual design (main-screen layout, translucent cards, dark teal theme) is
// derived from Dopamine by Lars Fröder (opa334), MIT License, Copyright
// (c) 2023-2024 Lars Fröder (opa334). See NOTICE.md and
// third_party/Dopamine/LICENSE.md. Rebranded for Terminus Chain: name,
// supported-version text, contributors and credits are TerminusChain's own;
// the Dopamine name and logo are not used anywhere in this app.
//
// Pure UIKit with explicit Auto Layout. The previous SwiftUI build rendered
// empty cards and let log text overflow the screen on iOS 27; UIKit with
// fixed constraints plus a scrolling UITextView renders deterministically.

// MARK: - Entry point

@main
@objc(TerminusChainAppDelegate)
final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    static func main() {
        _ = UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil,
                              NSStringFromClass(AppDelegate.self))
    }

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.overrideUserInterfaceStyle = .dark
        window.rootViewController = MainViewController()
        window.makeKeyAndVisible()
        self.window = window
        return true
    }
}

// MARK: - Theme (derived from the Dopamine "default" theme)

private let kCardColor = UIColor(white: 0.12, alpha: 0.52)
private let kSeparatorColor = UIColor(white: 0.6, alpha: 0.3)
private let kSidePadding: CGFloat = 24
private let kSuccessColor = UIColor(red: 0.35, green: 0.85, blue: 0.45, alpha: 1)
private let kFailureColor = UIColor(red: 1.0, green: 0.42, blue: 0.42, alpha: 1)
private let kStageCount = 7
private let stageNames: [String] = (0..<kStageCount).map { ChainStageName($0) }

// MARK: - Small helpers

private func makeSymbol(_ name: String, size: CGFloat, weight: UIImage.SymbolWeight,
                        color: UIColor = .white) -> UIImageView {
    let configuration = UIImage.SymbolConfiguration(pointSize: size, weight: weight)
    let image = UIImage(systemName: name)?.withConfiguration(configuration) ?? UIImage(systemName: name)
    let imageView = UIImageView(image: image)
    imageView.translatesAutoresizingMaskIntoConstraints = false
    imageView.tintColor = color
    imageView.contentMode = .scaleAspectFit
    return imageView
}

private func appVersionString() -> String {
    let info = Bundle.main.infoDictionary
    let short = (info?["CFBundleShortVersionString"] as? String) ?? "1.0"
    let build = (info?["CFBundleVersion"] as? String) ?? "1"
    return "\(short) (\(build))"
}

private func appIconImage() -> UIImage {
    // The RemoteCall overlay uses the same PNG (looked up by duo_milestone.m),
    // shipped as a loose bundle resource so both the header and the overlay
    // show the app icon.
    if let path = Bundle.main.path(forResource: "AppIcon76x76@2x~ipad", ofType: "png"),
       let image = UIImage(contentsOfFile: path) {
        return image
    }
    if let image = UIImage(named: "AppIcon76x76@2x~ipad") { return image }
    if let image = UIImage(named: "AppIcon") { return image }
    return UIImage(systemName: "lock.open") ?? UIImage()
}

private func addBackground(to view: UIView) {
    let container = UIView()
    container.translatesAutoresizingMaskIntoConstraints = false
    container.backgroundColor = UIColor(red: 0.02, green: 0.15, blue: 0.19, alpha: 1)
    view.addSubview(container)

    let imageView = UIImageView(image: UIImage(named: "Background_Green"))
    imageView.translatesAutoresizingMaskIntoConstraints = false
    imageView.contentMode = .scaleAspectFill
    imageView.clipsToBounds = true
    imageView.alpha = 0.9
    container.addSubview(imageView)

    let overlay = GradientOverlayView(top: UIColor(white: 0, alpha: 0.05),
                                      bottom: UIColor(white: 0, alpha: 0.38))
    overlay.translatesAutoresizingMaskIntoConstraints = false
    container.addSubview(overlay)

    NSLayoutConstraint.activate([
        container.topAnchor.constraint(equalTo: view.topAnchor),
        container.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        container.leadingAnchor.constraint(equalTo: view.leadingAnchor),
        container.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        imageView.topAnchor.constraint(equalTo: container.topAnchor),
        imageView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        imageView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
        imageView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
        overlay.topAnchor.constraint(equalTo: container.topAnchor),
        overlay.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        overlay.leadingAnchor.constraint(equalTo: container.leadingAnchor),
        overlay.trailingAnchor.constraint(equalTo: container.trailingAnchor),
    ])
}

// MARK: - Reusable views

private final class GradientOverlayView: UIView {
    private let gradientLayer = CAGradientLayer()

    init(top: UIColor, bottom: UIColor) {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        gradientLayer.colors = [top.cgColor, bottom.cgColor]
        gradientLayer.startPoint = CGPoint(x: 0.5, y: 0)
        gradientLayer.endPoint = CGPoint(x: 0.5, y: 1)
        layer.addSublayer(gradientLayer)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradientLayer.frame = bounds
    }
}

private final class CardView: UIView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    private func commonInit() {
        backgroundColor = kCardColor
        layer.cornerRadius = 14
        clipsToBounds = true
    }
}

private final class RowView: UIControl {
    init(icon: String?, title: String, chevron: Bool) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: 52).isActive = true

        let label = UILabel()
        label.text = title
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.textColor = .white
        label.lineBreakMode = .byTruncatingTail
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)

        if let icon {
            let iconView = makeSymbol(icon, size: 15, weight: .medium)
            addSubview(iconView)
            NSLayoutConstraint.activate([
                iconView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
                iconView.centerYAnchor.constraint(equalTo: centerYAnchor),
                iconView.widthAnchor.constraint(equalToConstant: 22),
                iconView.heightAnchor.constraint(equalToConstant: 22),
                label.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 12),
            ])
        } else {
            NSLayoutConstraint.activate([
                label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            ])
        }

        if chevron {
            let chevronView = makeSymbol("chevron.forward", size: 14, weight: .regular,
                                         color: UIColor(white: 1, alpha: 0.6))
            addSubview(chevronView)
            NSLayoutConstraint.activate([
                chevronView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
                chevronView.centerYAnchor.constraint(equalTo: centerYAnchor),
                chevronView.widthAnchor.constraint(equalToConstant: 14),
                chevronView.heightAnchor.constraint(equalToConstant: 18),
                label.trailingAnchor.constraint(lessThanOrEqualTo: chevronView.leadingAnchor, constant: -8),
            ])
        } else {
            NSLayoutConstraint.activate([
                label.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -16),
            ])
        }
        NSLayoutConstraint.activate([
            label.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

private final class RunButtonView: UIControl {
    private let gradientLayer = CAGradientLayer()
    private let iconView = makeSymbol("lock.open", size: 15, weight: .medium)
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "Run Chain"
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.textColor = .white
        return label
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    private func commonInit() {
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: 62).isActive = true
        layer.cornerRadius = 14
        clipsToBounds = true
        gradientLayer.colors = [
            UIColor(red: 0.00, green: 0.52, blue: 0.47, alpha: 1).cgColor,
            UIColor(red: 0.00, green: 0.33, blue: 0.36, alpha: 1).cgColor,
        ]
        gradientLayer.startPoint = CGPoint(x: 0, y: 0)
        gradientLayer.endPoint = CGPoint(x: 0, y: 1)
        layer.addSublayer(gradientLayer)

        let row = UIStackView(arrangedSubviews: [iconView, titleLabel])
        row.axis = .horizontal
        row.spacing = 10
        row.alignment = .center
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)
        NSLayoutConstraint.activate([
            row.centerXAnchor.constraint(equalTo: centerXAnchor),
            row.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradientLayer.frame = bounds
    }

    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? 0.8 : (isEnabled ? 1 : 0.55) }
    }

    func setRunning(_ running: Bool) {
        isEnabled = !running
        alpha = running ? 0.55 : 1
        titleLabel.text = running ? "Running…" : "Run Chain"
    }
}

// MARK: - Main screen

final class MainViewController: UIViewController {
    private let statusLabel = UILabel()
    private let runButton = RunButtonView()
    private var running = false
    private var didAutoRun = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        addBackground(to: view)

        let scroll = UIScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.showsVerticalScrollIndicator = false
        scroll.alwaysBounceVertical = true
        view.addSubview(scroll)

        let content = UIStackView()
        content.axis = .vertical
        content.spacing = 18
        content.alignment = .fill
        content.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(content)

        content.addArrangedSubview(makeHeader())

        statusLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        statusLabel.textColor = .white
        statusLabel.numberOfLines = 0
        statusLabel.isHidden = true
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        content.addArrangedSubview(statusLabel)

        content.addArrangedSubview(makeMenuCard())
        content.addArrangedSubview(runButton)
        runButton.addTarget(self, action: #selector(runChain), for: .touchUpInside)

        let footer = UILabel()
        footer.text = "Research demo — proves kernel read/write with a system-wide SpringBoard overlay, then halts at SPTM. The overlay needs a full reboot before each run."
        footer.font = .systemFont(ofSize: 11)
        footer.textColor = UIColor(white: 1, alpha: 0.45)
        footer.numberOfLines = 0
        footer.textAlignment = .center
        content.addArrangedSubview(footer)

        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            scroll.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -8),

            content.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 12),
            content.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor, constant: kSidePadding),
            content.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor, constant: -kSidePadding),
            content.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -12),
            scroll.contentLayoutGuide.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor),
        ])
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if !didAutoRun && CommandLine.arguments.contains("--auto-run") {
            didAutoRun = true
            runChain()
        }
    }

    private func makeHeader() -> UIView {
        let iconView = UIImageView(image: appIconImage())
        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.contentMode = .scaleAspectFill
        iconView.clipsToBounds = true
        iconView.layer.cornerRadius = 16
        iconView.layer.borderWidth = 1
        iconView.layer.borderColor = UIColor(white: 1, alpha: 0.18).cgColor

        let title = UILabel()
        title.text = "Terminus Chain"
        title.font = .systemFont(ofSize: 27, weight: .bold)
        title.textColor = .white

        let subtitle = UILabel()
        subtitle.text = "iOS 27.0 – 27.2.1  ·  v\(appVersionString())"
        subtitle.font = .systemFont(ofSize: 13.5, weight: .medium)
        subtitle.textColor = .white

        let credits = UILabel()
        credits.text = "by madcatteryt99-gif · Terminus by Revealer-team"
        credits.font = .systemFont(ofSize: 12.5)
        credits.textColor = UIColor(white: 1, alpha: 0.6)

        let textStack = UIStackView(arrangedSubviews: [title, subtitle, credits])
        textStack.axis = .vertical
        textStack.spacing = 3

        let row = UIStackView(arrangedSubviews: [iconView, textStack])
        row.axis = .horizontal
        row.spacing = 14
        row.alignment = .center
        NSLayoutConstraint.activate([
            iconView.widthAnchor.constraint(equalToConstant: 72),
            iconView.heightAnchor.constraint(equalToConstant: 72),
        ])
        return row
    }

    private func makeMenuCard() -> UIView {
        let card = CardView()
        card.translatesAutoresizingMaskIntoConstraints = false

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 0
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: card.topAnchor),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor),
        ])

        let settings = RowView(icon: "gearshape", title: "Settings", chevron: true)
        settings.addTarget(self, action: #selector(openSettings), for: .touchUpInside)
        let respring = RowView(icon: "arrow.clockwise", title: "Restart SpringBoard", chevron: false)
        respring.addTarget(self, action: #selector(showNotAvailable), for: .touchUpInside)
        let reboot = RowView(icon: "arrow.clockwise.circle", title: "Reboot Userspace", chevron: false)
        reboot.addTarget(self, action: #selector(showNotAvailable), for: .touchUpInside)
        let credits = RowView(icon: "info.circle", title: "Credits", chevron: true)
        credits.addTarget(self, action: #selector(openCredits), for: .touchUpInside)

        stack.addArrangedSubview(settings)
        stack.addArrangedSubview(makeSeparator())
        stack.addArrangedSubview(respring)
        stack.addArrangedSubview(makeSeparator())
        stack.addArrangedSubview(reboot)
        stack.addArrangedSubview(makeSeparator())
        stack.addArrangedSubview(credits)
        return card
    }

    private func makeSeparator() -> UIView {
        let separator = UIView()
        separator.translatesAutoresizingMaskIntoConstraints = false
        separator.backgroundColor = kSeparatorColor
        NSLayoutConstraint.activate([
            separator.heightAnchor.constraint(equalToConstant: 1),
        ])
        return separator
    }

    // MARK: Actions

    @objc private func openSettings() {
        let lastRun = statusLabel.isHidden ? "READY" : (statusLabel.text ?? "READY")
        let settings = SettingsViewController(lastRunStatus: lastRun)
        let nav = UINavigationController(rootViewController: settings)
        nav.modalPresentationStyle = .fullScreen
        present(nav, animated: true)
    }

    @objc private func openCredits() {
        let credits = CreditsViewController()
        let nav = UINavigationController(rootViewController: credits)
        nav.modalPresentationStyle = .fullScreen
        present(nav, animated: true)
    }

    @objc private func showNotAvailable() {
        let alert = UIAlertController(
            title: "Not available",
            message: "This build proves kernel read/write and halts at SPTM — it installs no userland jailbreak, so there is nothing to reboot. Rows that cannot work are never faked.",
            preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .cancel))
        present(alert, animated: true)
    }

    @objc private func runChain() {
        guard !running else { return }
        running = true
        runButton.setRunning(true)
        statusLabel.isHidden = false
        statusLabel.text = "RUNNING"
        statusLabel.textColor = .white
        UIApplication.shared.isIdleTimerDisabled = true

        let logViewController = LogViewController()
        logViewController.modalPresentationStyle = .fullScreen
        present(logViewController, animated: true)

        ChainRun({ kind, stage, detail in
            DispatchQueue.main.async {
                logViewController.append(kind: kind, stage: stage, detail: detail)
            }
        }, { cleanHalt in
            DispatchQueue.main.async {
                self.chainFinished(cleanHalt: cleanHalt, logViewController: logViewController)
            }
        })
    }

    private func chainFinished(cleanHalt: Bool, logViewController: LogViewController) {
        running = false
        runButton.setRunning(false)
        UIApplication.shared.isIdleTimerDisabled = false
        logViewController.isRunning = false

        if cleanHalt {
            statusLabel.text = "KERNEL R/W PROVEN — OVERLAY INSTALLED"
            statusLabel.textColor = kSuccessColor
            logViewController.markSuccess()
            if CommandLine.arguments.contains("--auto-run") {
                exit(0)
            }
            // The overlay lives inside SpringBoard, not in this app: it stays
            // on screen after this app closes, so close the app like the
            // Terminus demo does and let the overlay be the proof.
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                exit(0)
            }
        } else {
            statusLabel.text = "CHAIN FAILED — SEE LOG"
            statusLabel.textColor = kFailureColor
            logViewController.markFailure()
            if CommandLine.arguments.contains("--auto-run") {
                exit(1)
            }
        }
    }
}

// MARK: - Log screen

final class LogViewController: UIViewController {
    private let logTextView = UITextView()
    private let progressView = UIProgressView(progressViewStyle: .default)
    private let statusLabel = UILabel()
    private let backButton = UIButton(type: .system)
    private let footerLabel = UILabel()
    private let bannerView = LogViewController.makeBannerView()
    private let stageFont = UIFont.systemFont(ofSize: 13, weight: .medium)
    private let logFont = UIFont.monospacedSystemFont(ofSize: 11.5, weight: .regular)

    var isRunning = true {
        didSet {
            backButton.isEnabled = !isRunning
            footerLabel.text = isRunning ? "Running…" : "Tap anywhere to close"
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        addBackground(to: view)

        // Top bar: back button, title, status.
        backButton.setImage(UIImage(systemName: "chevron.backward"), for: .normal)
        backButton.tintColor = .white
        backButton.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        backButton.translatesAutoresizingMaskIntoConstraints = false
        backButton.setContentHuggingPriority(.required, for: .horizontal)

        let titleLabel = UILabel()
        titleLabel.text = "TerminusChain"
        titleLabel.font = .systemFont(ofSize: 17, weight: .semibold)
        titleLabel.textColor = .white
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let spacer = UIView()
        spacer.translatesAutoresizingMaskIntoConstraints = false
        spacer.setContentHuggingPriority(UILayoutPriority(rawValue: 100), for: .horizontal)

        let topBar = UIStackView(arrangedSubviews: [backButton, titleLabel, spacer])
        topBar.axis = .horizontal
        topBar.alignment = .center
        topBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(topBar)

        statusLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        statusLabel.textColor = .white
        statusLabel.textAlignment = .center
        statusLabel.numberOfLines = 0
        statusLabel.text = "RUNNING…"
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(statusLabel)

        progressView.translatesAutoresizingMaskIntoConstraints = false
        progressView.progressTintColor = .white
        progressView.trackTintColor = UIColor(white: 1, alpha: 0.2)
        progressView.progress = 0
        view.addSubview(progressView)

        // Log card with a scrolling, non-editable text view.
        let card = CardView()
        card.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(card)

        logTextView.translatesAutoresizingMaskIntoConstraints = false
        logTextView.isEditable = false
        logTextView.isScrollEnabled = true
        logTextView.showsHorizontalScrollIndicator = false
        logTextView.alwaysBounceVertical = true
        logTextView.backgroundColor = .clear
        logTextView.textColor = .white
        logTextView.font = logFont
        logTextView.textContainerInset = UIEdgeInsets(top: 10, left: 4, bottom: 10, right: 4)
        card.addSubview(logTextView)

        footerLabel.font = .systemFont(ofSize: 12)
        footerLabel.textColor = UIColor(white: 1, alpha: 0.6)
        footerLabel.textAlignment = .center
        footerLabel.text = "Running…"
        footerLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(footerLabel)

        // Success banner (Revealer-team emblem), hidden until the chain proves R/W.
        bannerView.translatesAutoresizingMaskIntoConstraints = false
        bannerView.isHidden = true
        bannerView.alpha = 0
        view.addSubview(bannerView)

        let tap = UITapGestureRecognizer(target: self, action: #selector(backgroundTapped))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: kSidePadding),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -kSidePadding),

            statusLabel.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: 6),
            statusLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: kSidePadding),
            statusLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -kSidePadding),

            progressView.topAnchor.constraint(equalTo: statusLabel.bottomAnchor, constant: 10),
            progressView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: kSidePadding),
            progressView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -kSidePadding),

            card.topAnchor.constraint(equalTo: progressView.bottomAnchor, constant: 10),
            card.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: kSidePadding),
            card.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -kSidePadding),
            card.bottomAnchor.constraint(equalTo: footerLabel.topAnchor, constant: -10),

            logTextView.topAnchor.constraint(equalTo: card.topAnchor, constant: 6),
            logTextView.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -6),
            logTextView.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 10),
            logTextView.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -10),

            footerLabel.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -10),
            footerLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: kSidePadding),
            footerLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -kSidePadding),

            bannerView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            bannerView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            bannerView.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 30),
            bannerView.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -30),
        ])
    }

    private static func makeBannerView() -> UIView {
        let banner = UIView()
        banner.backgroundColor = UIColor(white: 0, alpha: 0.65)
        banner.layer.cornerRadius = 20
        banner.layer.borderWidth = 1
        banner.layer.borderColor = UIColor(white: 1, alpha: 0.15).cgColor

        let emblem = UIView()
        emblem.translatesAutoresizingMaskIntoConstraints = false
        emblem.backgroundColor = UIColor(white: 1, alpha: 0.12)
        emblem.layer.cornerRadius = 33
        emblem.layer.borderWidth = 1.5
        emblem.layer.borderColor = UIColor(white: 1, alpha: 0.35).cgColor
        let eye = makeSymbol("eye", size: 30, weight: .medium)
        emblem.addSubview(eye)
        NSLayoutConstraint.activate([
            emblem.widthAnchor.constraint(equalToConstant: 66),
            emblem.heightAnchor.constraint(equalToConstant: 66),
            eye.centerXAnchor.constraint(equalTo: emblem.centerXAnchor),
            eye.centerYAnchor.constraint(equalTo: emblem.centerYAnchor),
        ])

        let teamLabel = UILabel()
        teamLabel.text = "REVEALER TEAM"
        teamLabel.font = .systemFont(ofSize: 17, weight: .heavy)
        teamLabel.textColor = .white
        teamLabel.textAlignment = .center

        let provenLabel = UILabel()
        provenLabel.text = "Kernel R/W proven"
        provenLabel.font = .systemFont(ofSize: 13.5, weight: .semibold)
        provenLabel.textColor = kSuccessColor
        provenLabel.textAlignment = .center

        let detailLabel = UILabel()
        detailLabel.text = "A system-wide overlay now lives in SpringBoard. It stays on screen after this app closes — reboot the device to remove it."
        detailLabel.font = .systemFont(ofSize: 11.5)
        detailLabel.textColor = UIColor(white: 1, alpha: 0.7)
        detailLabel.textAlignment = .center
        detailLabel.numberOfLines = 0

        let stack = UIStackView(arrangedSubviews: [emblem, teamLabel, provenLabel, detailLabel])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 10
        stack.setCustomSpacing(14, after: emblem)
        stack.translatesAutoresizingMaskIntoConstraints = false
        banner.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: banner.topAnchor, constant: 22),
            stack.bottomAnchor.constraint(equalTo: banner.bottomAnchor, constant: -22),
            stack.leadingAnchor.constraint(equalTo: banner.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: banner.trailingAnchor, constant: -24),
        ])
        return banner
    }

    // MARK: Events

    func append(kind: Int, stage: Int, detail: String) {
        let name = (stage >= 0 && stage < stageNames.count) ? stageNames[stage] : "?"
        let text: String
        let color: UIColor
        let font: UIFont
        switch kind {
        case 0: // stage started
            text = "» \(name)…"
            color = UIColor(white: 0.78, alpha: 1)
            font = stageFont
        case 1: // stage passed
            text = "✓ \(name) — \(detail)"
            color = kSuccessColor
            font = stageFont
        case 2: // stage failed
            text = "✗ \(detail)"
            color = kFailureColor
            font = stageFont
        case 3: // stage skipped
            text = "– \(name) — skipped"
            color = UIColor(white: 0.55, alpha: 1)
            font = stageFont
        default: // free-form log line from the primitive
            text = "    \(detail)"
            color = UIColor(white: 0.62, alpha: 1)
            font = logFont
        }
        let attributed = NSAttributedString(string: text + "\n", attributes: [
            .font: font,
            .foregroundColor: color,
        ])
        logTextView.textStorage.append(attributed)
        if kind == 0 {
            progressView.progress = Float(stage + 1) / Float(stageNames.count)
        }
        scrollToBottom()
    }

    func markSuccess() {
        progressView.progress = 1
        statusLabel.text = "KERNEL R/W PROVEN — HALTED AT SPTM (EXPECTED)"
        statusLabel.textColor = kSuccessColor
        bannerView.isHidden = false
        UIView.animate(withDuration: 0.35, delay: 0, usingSpringWithDamping: 0.7, initialSpringVelocity: 0.3) {
            self.bannerView.alpha = 1
            self.bannerView.transform = CGAffineTransform(scaleX: 1, y: 1)
        }
    }

    func markFailure() {
        statusLabel.text = "CHAIN FAILED — SEE LOG"
        statusLabel.textColor = kFailureColor
    }

    private func scrollToBottom() {
        DispatchQueue.main.async { [weak self] in
            guard let self, self.logTextView.textStorage.length > 0 else { return }
            let end = self.logTextView.textStorage.length - 1
            self.logTextView.scrollRangeToVisible(NSRange(location: end, length: 0))
        }
    }

    // MARK: Closing

    @objc private func closeTapped() {
        guard !isRunning else { return }
        dismiss(animated: true)
    }

    @objc private func backgroundTapped() {
        guard !isRunning else { return }
        dismiss(animated: true)
    }
}

// MARK: - Info tables (Settings / Credits)

private struct InfoRow {
    let title: String
    let detail: String?
    let url: String?

    init(_ title: String, detail: String? = nil, url: String? = nil) {
        self.title = title
        self.detail = detail
        self.url = url
    }
}

private final class InfoCell: UITableViewCell {
    let titleLabel = UILabel()
    let detailLabel = UILabel()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        backgroundColor = .clear
        titleLabel.font = .systemFont(ofSize: 15, weight: .medium)
        titleLabel.textColor = .white
        titleLabel.numberOfLines = 0
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        detailLabel.font = .systemFont(ofSize: 12.5)
        detailLabel.textColor = UIColor(white: 1, alpha: 0.65)
        detailLabel.numberOfLines = 0
        detailLabel.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(titleLabel)
        contentView.addSubview(detailLabel)
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 10),
            titleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            titleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            detailLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 3),
            detailLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            detailLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            detailLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -10),
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

private class InfoTableController: UITableViewController {
    let sections: [[String]]
    let rows: [[InfoRow]]

    init(sections: [[String]], rows: [[InfoRow]]) {
        self.sections = sections
        self.rows = rows
        super.init(style: .grouped)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.backgroundColor = UIColor(red: 0.03, green: 0.10, blue: 0.12, alpha: 1)
        tableView.register(InfoCell.self, forCellReuseIdentifier: "info")
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .done,
                                                            target: self, action: #selector(closeTapped))
    }

    @objc private func closeTapped() {
        dismiss(animated: true)
    }

    override func numberOfSections(in tableView: UITableView) -> Int {
        rows.count
    }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        section < sections.count ? sections[section] : nil
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        rows[section].count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "info", for: indexPath)
        if let info = cell as? InfoCell {
            let row = rows[indexPath.section][indexPath.row]
            info.titleLabel.text = row.title
            if let detail = row.detail {
                info.detailLabel.text = detail
                info.detailLabel.isHidden = false
            } else {
                info.detailLabel.isHidden = true
            }
        }
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let row = rows[indexPath.section][indexPath.row]
        if let urlString = row.url, let url = URL(string: urlString) {
            UIApplication.shared.open(url)
        }
        tableView.deselectRow(at: indexPath, animated: true)
    }
}

private final class SettingsViewController: InfoTableController {
    init(lastRunStatus: String) {
        super.init(
            sections: ["About", "Last run", "Supported builds", "Devices", "Notes"],
            rows: [
                [InfoRow("TerminusChain \(appVersionString())",
                         detail: "Kernel read/write research demo for iOS 27.0 – 27.2.1. Runs the public Terminus chain, proves kernel read/write with a system-wide SpringBoard overlay, then halts at SPTM — no SPTM primitive is bound in this build.")],
                [InfoRow(lastRunStatus)],
                [InfoRow("iOS 27.0 – 27.2.1",
                         detail: "Builds 24A437, 24A446, 24A94232, 24A94425, 24B119, 24B156, 24B91034")],
                [InfoRow("iPhone12,1 – iPhone19,4 · iPad14,5 · iPad16,1 · iPad17,1")],
                [InfoRow("Offset gating",
                         detail: "Stage 1 only proceeds for machine/build pairs listed in the Terminus offset table (sources/kaslr/offsets.c). Anything else fails early with \"unsupported machine/build\"."),
                 InfoRow("Reboot rows",
                         detail: "Restart SpringBoard and Reboot Userspace require a full userland jailbreak, which this build does not install — it stops at kernel R/W by design."),
                 InfoRow("Overlay proof",
                         detail: "The RemoteCall overlay proof requires a full reboot before each run. A failed attempt quarantines worker I/O and reports that explicitly.")],
            ])
        title = "Settings"
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

private final class CreditsViewController: InfoTableController {
    init() {
        super.init(
            sections: ["TerminusChain", "Components", "UI", "License"],
            rows: [
                [InfoRow("Kernel read/write research demo for iOS 27.0 – 27.2.1."),
                 InfoRow("App by madcatteryt99-gif.")],
                [InfoRow("Terminus",
                         detail: "Kernel exploit, KASLR offsets and HWX templates — Revealer-team contributors, GPL-3.0."),
                 InfoRow("libgrabkernel2",
                         detail: "Kernelcache download — Alfie CG, MIT.")],
                [InfoRow("Dopamine",
                         detail: "Interface derived from Dopamine — Lars Fröder (opa334), MIT License. Copyright (c) 2023-2024 Lars Fröder (opa334).",
                         url: "https://github.com/opa334/Dopamine")],
                [InfoRow("License",
                         detail: "This app is released under GPL-3.0. Third-party MIT notices are retained in NOTICE.md and third_party/.")],
            ])
        title = "Credits"
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}