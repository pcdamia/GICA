# Grandpa Investor Companion (GIA)

A personal investing companion app for iPhone and iPad that helps you follow a disciplined investment plan with signals, triggers, and weekly check-ins. **The app does not execute trades**—use your broker (e.g. Fidelity) for that.

**Repo:** [github.com/pcdamia/GICA](https://github.com/pcdamia/GICA)

---

## Features

- **Dashboard** — Portfolio status, Grandpa’s weekly note, holdings carousel (ticker, signal, price, P/L, next trigger), Triggers Active, Next Best Move, Buy Ladder, Weekly Check-In (Mon/Wed/Fri), Recent Activity. Long-press on stock cards for Open in Fidelity, Log Transaction, View Details, Copy Ticker, Edit Thesis, Edit Triggers, Add Event, Move to Watchlist.
- **Stock Detail** — Hero (ticker, name, signal), position summary, Grandpa guidance, triggers ladder, Events timeline, editable thesis + key risks. Toolbar menu: Open in Fidelity, Log Transaction, Copy Ticker, Edit Thesis, Edit Triggers, Add Event, Move to Watchlist.
- **Watchlist** — Dedicated tab for ideas you’re tracking (not yet in holdings). Add ticker (with category, risk, “why I’m watching”), tap for Stock Detail, long-press for Move to Holdings.
- **Plans** — Phase chips (1–4), per-stock phase items (Buy/Hold/Research), mark phase complete.
- **Activity** — All transactions (Buys/Sells), filter, add transaction, swipe to delete.
- **Fidelity linking** — “Open in Fidelity” copies ticker and attempts app or web quote; Settings: Broker Link Preference, Web Quote Provider.
- **Offline** — Data cached locally; app works without network when cache exists. Stale indicator when prices are old.

---

## Requirements

- Xcode 15+
- iOS 17+ / iPadOS 17+

---

## Build and Run

1. Clone the repo: `git clone https://github.com/pcdamia/GICA.git`
2. Open `GIA.xcodeproj` in Xcode.
3. Select a simulator or device and run (⌘R).

---

## Project Structure

```
GIA/
├── GIAApp.swift
├── ContentView.swift          # Tabs: Home, Plans, Activity, Watchlist
├── Models/                    # Stock, Holding, Transaction, PriceSnapshot, Thesis, BuyTrigger, Plan, Event, etc.
├── Services/
│   ├── DataStore.swift       # Persistence, portfolio math, trigger evaluation
│   ├── BrokerLinkService.swift
│   └── PriceService.swift
├── ViewModels/
│   ├── ComponentViewModels.swift  # MiniAssetCardVM, TriggerHitVM, etc.
│   └── DashboardViewModel.swift
└── Views/
    ├── Components/           # Cards, SignalPill, ToastBanner, etc.
    ├── Dashboard/
    ├── StockDetail/
    ├── Watchlist/
    ├── Activity/
    ├── InvestmentPlans/
    └── Settings/
```

See `docs/MVP_Definition_of_Done.md` for the MVP checklist.

---

## Data

- **Persistence:** JSON in the app Documents directory.
- **Quotes (v1):** Cached `PriceSnapshot` only; no live API. Add Alpha Vantage/Finnhub later via `PriceService` with throttling.

---

## License

Private / personal use. No warranty.
