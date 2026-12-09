import SwiftUI
import WebKit

struct LiveSiteAppView: View {
    @State private var siteURL = URL(string: "https://ton-site.com")!
    @State private var reloadToken = UUID()

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(siteURL.host() ?? "Site en direct")
                    .font(.caption.monospaced())
                    .foregroundColor(.white.opacity(0.75))
                    .lineLimit(1)

                Spacer()

                Button {
                    reloadToken = UUID()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .foregroundColor(.cyan)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color.white.opacity(0.05))

            LiveWebView(url: siteURL, refreshID: reloadToken)
        }
        .background(Color(red: 0.04, green: 0.05, blue: 0.07))
    }
}

private struct LiveWebView: UIViewRepresentable {
    let url: URL
    let refreshID: UUID

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.allowsBackForwardNavigationGestures = true
        webView.load(URLRequest(url: url, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData)
        if webView.url != url || context.coordinator.lastRefreshID != refreshID {
            context.coordinator.lastRefreshID = refreshID
            webView.load(request)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(lastRefreshID: refreshID)
    }

    final class Coordinator {
        var lastRefreshID: UUID
        init(lastRefreshID: UUID) {
            self.lastRefreshID = lastRefreshID
        }
    }
}
