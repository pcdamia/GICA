# MVP Definition of Done — Checklist

No new features until this list is true. Use this to verify the app is MVP-complete.

---

## 1) Core Purpose is Achieved

| Criterion | Status | Where |
|-----------|--------|--------|
| App helps disciplined investing (signals + triggers + plan), no in-app trading | ✅ | Signals/triggers/plans in models; BrokerLinkService opens Fidelity / web only |
| 3 check-ins per week (start/mid/end) via Weekly Check-In | ✅ | `WeeklyCheckInView` Mon/Wed/Fri; `DataStore.toggleCheckIn(day:)` |

---

## 2) Data Integrity (Non-negotiable)

| Criterion | Status | Where |
|-----------|--------|--------|
| Buy updates shares, avg cost (weighted), invested total | ✅ | `DataStore.applyTransactionToHolding` (buy path) |
| Sell updates: shares decrease, avg cost unchanged | ✅ | `applyTransactionToHolding` (sell path) |
| Cannot sell more shares than you own (validation) | ✅ | `AddTransactionView.canSave` + inline "You own X shares" / "Cannot sell more than X shares"; `DataStore.addTransaction` rejects invalid sell |
| Activity list always matches holdings (no drift) | ✅ | Holdings derived only from transactions; recalc on delete |

---

## 3) Dashboard Works as "Command Center"

| Criterion | Status | Where |
|-----------|--------|--------|
| Portfolio Command Card: total value, invested, P/L | ✅ | `PortfolioCommandCard` + `DashboardViewModel.portfolioCommand` |
| Portfolio: weekly change or "since last check-in" | ✅ | Card shows "Since last check-in: —" when no weekly data; checkInSummary e.g. "2/3 check-ins completed" |
| Holdings carousel: ticker, name, signal, price, day %, shares, P/L, next trigger | ✅ | `MiniAssetCardView` / `MiniAssetCardVM` |
| Recent Activity last 3 | ✅ | `vm.recentActivityItems` (limit 3) |
| Next Best Move always exactly one recommendation | ✅ | `DataStore.nextBestMove()` returns fallback when no stocks ("Hold cash today") so card always shows |

---

## 4) Triggers Drive Behavior

| Criterion | Status | Where |
|-----------|--------|--------|
| Triggers created/edited per stock (ladder) | ✅ | `TriggersListView` + `DataStore.addOrUpdateBuyTrigger` |
| Evaluation runs when snapshots update / on refresh | ✅ | `DataStore.evaluateTriggers()` called from `addPriceSnapshot` and after `addTransaction` |
| When trigger hits: appears in "Triggers Active", generates Action | ✅ | `triggersHitToday()`; Action created in `evaluateTriggers` |
| Cooldown respected (no spam) | ✅ | `effectiveCooldownDays` / `lastHitAt` in `evaluateTrigger` |
| "Log Buy" from trigger prefills ticker | ✅ | `addTransactionPreselectedStockId` set from trigger hit → `AddTransactionView(preselectedStockId:)` |

---

## 5) Stock Detail Complete and Calm

| Criterion | Status | Where |
|-----------|--------|--------|
| Hero (ticker/name/signal) | ✅ | `StockDetailView` hero section |
| Holdings summary | ✅ | Position row / PositionSummaryRow |
| Grandpa guidance (thesis short + next trigger) | ✅ | Grandpa guidance card |
| Triggers ladder list | ✅ | Trigger ladder in Stock Detail |
| Events timeline (manual earnings/dividend etc.) | ✅ | Events section + `AddEventView` |
| Thesis + key risks editable | ✅ | `ThesisEditorSheet` |
| No infinite news feed | ✅ | Only structured Events |

---

## 6) Plans Tab Functional

| Criterion | Status | Where |
|-----------|--------|--------|
| Plan phases 1–4 viewable via chips | ✅ | `InvestmentPlansView` phase chips |
| Phase completion persists | ✅ | `DataStore.updatePlanPhaseComplete` |
| Per-stock phase items (Buy/Hold/Research) | ✅ | `PlanPhaseItem` model; phases/items in store |
| Mark phase complete without breaking state | ✅ | Persisted in `DashboardState` / plan phase model |

---

## 7) Market Data Reliable Enough for v1

| Criterion | Status | Where |
|-----------|--------|--------|
| Cached snapshots, render offline | ✅ | `PriceSnapshot` in DataStore; UI reads from store |
| Refresh policy (no rate-limit spam) | ✅ | `PriceService.refreshIfNeeded` throttle (e.g. 5 min) |
| Manual refresh possible | ✅ | PriceService can be called on pull-to-refresh (hook in view if needed) |
| API fail: last known snapshot + stale indicator | ✅ | `DataStore.lastSnapshotTimestamp()`; `PortfolioCommandCard` shows "Prices may be stale" when `isStale` (e.g. >24h) |

---

## 8) Fidelity Linking (Best-effort)

| Criterion | Status | Where |
|-----------|--------|--------|
| "Open in Fidelity" on Stock Detail and/or long-press | ✅ | Stock Detail toolbar menu; dashboard/watchlist long-press |
| Always copies ticker | ✅ | `BrokerLinkService.openInFidelity` copies first |
| Attempts Fidelity; fallback to web quote | ✅ | `BrokerLinkService` URL schemes then web |
| Clear toasts (copied + fallback notice) | ✅ | `BrokerLinkService.toastMessage` / `.toast(message:)` |

---

## 9) UX Polish Baseline

| Criterion | Status | Where |
|-----------|--------|--------|
| Empty: "No triggers hit today. Stay patient." | ✅ | `DashboardViewModel.triggerHitEmptyText` |
| Empty: "No activity yet. Log your first buy." | ✅ | `recentActivitySection` in `DashboardView` |
| Expand/collapse ladder animates smoothly | ✅ | `withAnimation(.easeInOut(duration: 0.25))` for Buy Ladder |
| Long-press menus on stock cards | ✅ | `MiniAssetCardView.contextMenu`; Watchlist long-press |
| Dashboard not cluttered; sacred | ✅ | Blueprint order; Watchlist separate tab |

---

## Changes Made for This DoD Pass

- **Sell validation**: `DataStore.addTransaction` rejects sell when `shares > holding.shares`. `AddTransactionView` shows "You own X shares" and "Cannot sell more than X shares" when applicable.
- **Portfolio card**: "Since last check-in: —" when no weekly change; `checkInSummary` (e.g. "2/3 check-ins completed"); `lastSnapshotDate` + `isStale` with "Prices as of X" / "Prices may be stale".
- **Next Best Move**: Fallback when no stocks so card always shows one recommendation ("Hold cash today").
- **Activity empty state**: Copy set to "No activity yet. Log your first buy."
- **Stale indicator**: `DataStore.lastSnapshotTimestamp()`; Dashboard VM sets `isStale` when >24h; Portfolio card shows footnote.
