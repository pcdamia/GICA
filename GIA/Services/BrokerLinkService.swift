import Foundation
import UIKit

/// Result of attempting to open broker/web for a ticker.
enum BrokerOpenResult {
    case openedFidelity
    case openedWeb
    case copyOnly
}

/// User preference for broker link (v1).
enum BrokerLinkPreference: String, Codable, CaseIterable {
    case fidelity = "Fidelity"
    case webOnly = "Web Quote Only"
}

/// Web quote provider for fallback (v1).
enum WebQuoteProvider: String, Codable, CaseIterable {
    case fidelityWeb = "Fidelity Web Quote"
    case nasdaq = "Nasdaq"
    case marketWatch = "MarketWatch"
}

enum BrokerLinkService {
    /// Fidelity URL schemes to try (documented or common patterns; may need update if Fidelity changes).
    private static let fidelityScheme = "fidelity"
    private static let fidelityQuotePaths = [
        "fidelity://quote/",           // hypothetical deep link
        "fidelity://mobile/quote/",
        "https://digital.fidelity.com/prgw/digital/quote/",
    ]

    /// Copy ticker to clipboard. Call this first in all flows.
    static func copyTicker(_ ticker: String) {
        UIPasteboard.general.string = ticker
    }

    /// Build web quote URL for fallback.
    static func webQuoteURL(ticker: String, provider: WebQuoteProvider) -> URL? {
        let encoded = ticker.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? ticker
        switch provider {
        case .fidelityWeb:
            return URL(string: "https://digital.fidelity.com/prgw/digital/quote?symbol=\(encoded)")
        case .nasdaq:
            return URL(string: "https://www.nasdaq.com/market-activity/stocks/\(encoded.lowercased())")
        case .marketWatch:
            return URL(string: "https://www.marketwatch.com/investing/stock/\(encoded.lowercased())")
        }
    }

    /// Try to open Fidelity app (generic or quote). Returns true if we opened something that might be Fidelity.
    private static func tryOpenFidelity(ticker: String) -> Bool {
        let schemes = [
            "\(fidelityScheme)://quote/\(ticker)",
            "\(fidelityScheme)://mobile/quote/\(ticker)",
            "\(fidelityScheme)://",
        ]
        for scheme in schemes {
            if let url = URL(string: scheme), UIApplication.shared.canOpenURL(url) {
                UIApplication.shared.open(url)
                return true
            }
        }
        return false
    }

    /// Open in Fidelity (or web fallback). Always copies ticker. Returns result for toast.
    static func openInFidelity(
        ticker: String,
        preference: BrokerLinkPreference,
        webProvider: WebQuoteProvider
    ) -> BrokerOpenResult {
        copyTicker(ticker)

        if preference == .webOnly {
            if let url = webQuoteURL(ticker: ticker, provider: webProvider) {
                UIApplication.shared.open(url)
            }
            return .openedWeb
        }

        let openedFidelity = tryOpenFidelity(ticker: ticker)
        if openedFidelity { return .openedFidelity }

        if let url = webQuoteURL(ticker: ticker, provider: webProvider) {
            UIApplication.shared.open(url)
            return .openedWeb
        }
        return .copyOnly
    }

    /// Copy ticker only. Returns message for toast.
    static func copyTickerOnly(_ ticker: String) {
        copyTicker(ticker)
    }

    /// Toast message for each result.
    static func toastMessage(ticker: String, result: BrokerOpenResult) -> String {
        switch result {
        case .openedFidelity:
            return "Copied \(ticker). Paste into Fidelity search."
        case .openedWeb:
            return "Fidelity not available. Opened web quote and copied \(ticker)."
        case .copyOnly:
            return "Copied \(ticker)."
        }
    }
}
