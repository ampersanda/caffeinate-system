import UIKit

final class AboutViewController: UIViewController {
    private static let repository = URL(string: "https://github.com/ampersanda/caffeinate-system")!
    private static let tip = URL(string: "https://caffeinate.ampersanda.dev/#tip")!

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        let copyright = Bundle.main.object(forInfoDictionaryKey: "NSHumanReadableCopyright") as? String ?? ""

        let links = UIStackView(arrangedSubviews: [
            link("Leave a tip", to: Self.tip),
            link("Source on GitHub", to: Self.repository),
        ])

        let icon = UIImageView(image: UIImage(named: "Icon"))
        icon.contentMode = .scaleAspectFit
        icon.heightAnchor.constraint(equalToConstant: 80).isActive = true

        let stack = UIStackView(arrangedSubviews: [
            icon,
            label("caffeinate-system", style: .title2),
            label("Version \(version)", style: .subheadline, color: .secondaryLabel),
            label("Keeps your Mac awake with caffeinate\u{00A0}\u{2011}dis", style: .body),
            links,
            label(copyright, style: .footnote, color: .secondaryLabel),
        ])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: guide.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -24),
        ])
    }

    private func link(_ title: String, to url: URL) -> UIButton {
        UIButton(configuration: .plain(), primaryAction: UIAction(title: title) { _ in
            UIApplication.shared.open(url)
        })
    }

    private func label(_ text: String, style: UIFont.TextStyle, color: UIColor = .label) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: style)
        label.textColor = color
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }
}
