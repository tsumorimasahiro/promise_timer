import SwiftUI
import GoogleMobileAds

struct PochiBannerAd: View {
    let canLoad: Bool
    @ObservedObject private var privacy = AdPrivacyManager.shared

    var body: some View {
        // Reserve the same space before consent, during loading and on no fill.
        Color.cream
            .frame(height: AdSizeBanner.size.height)
            .overlay {
                if canLoad && privacy.canRequestAds {
                    BannerController()
                        .frame(width: AdSizeBanner.size.width, height: AdSizeBanner.size.height)
                }
            }
            .padding(.top, 8)
            .fixedSize(horizontal: false, vertical: true)
    }
}

private struct BannerController: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Host { Host() }
    func updateUIViewController(_ controller: Host, context: Context) {}

    final class Host: UIViewController {
        private let banner = BannerView(adSize: AdSizeBanner)
        private var requested = false

        override func viewDidLoad() {
            super.viewDidLoad()
#if DEBUG
            banner.adUnitID = "ca-app-pub-3940256099942544/2934735716"
#else
            banner.adUnitID = "ca-app-pub-4731680416753736/7227046727"
#endif
            banner.rootViewController = self
            banner.frame = CGRect(origin: .zero, size: AdSizeBanner.size)
            view.addSubview(banner)
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            guard !requested, AdPrivacyManager.shared.canRequestAds else { return }
            requested = true
            banner.load(Request())
        }
    }
}
