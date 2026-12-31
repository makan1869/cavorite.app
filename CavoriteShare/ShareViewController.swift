import UIKit
import UniformTypeIdentifiers

final class ShareViewController: UIViewController {
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        Task { await handleShare() }
    }

    private func handleShare() async {
        let items = (extensionContext?.inputItems as? [NSExtensionItem]) ?? []
        var urlString: String?
        var text: String?

        for item in items {
            for provider in item.attachments ?? [] {
                if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier),
                   let value = try? await provider.loadItem(forTypeIdentifier: UTType.url.identifier) {
                    if let url = value as? URL {
                        urlString = url.absoluteString
                    } else if let string = value as? String {
                        urlString = string
                    }
                }
                if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier),
                   let value = try? await provider.loadItem(forTypeIdentifier: UTType.plainText.identifier) as? String {
                    text = value
                }
            }
        }

        let pending = PendingShare(url: urlString, text: text, createdAt: Date())
        if let data = try? JSONEncoder().encode(pending) {
            try? data.write(to: AppGroup.pendingShareURL, options: .atomic)
        }
        extensionContext?.completeRequest(returningItems: nil)
    }
}
