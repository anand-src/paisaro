# Paisaro

Android-first, completely offline personal-finance ledger for English/Hindi-speaking users recording INR amounts. Tagline: Your Money. Your Control.

The supplied Master PRD V4.0 governs this upgrade. Product truths and constraints are explicitly supplied, not inferred from competitor screenshots: retain Flutter/Dart, existing SQLite schema/data and atomic signed-entry ledger; integer paise; no login/cloud/ads/analytics/INTERNET/runtime fonts/payment processing. Core tasks: record, review, budget, lend/repay, track EMI and credit debt, export/restore safely. Use the official rupee-and-leaf logo.

Design priorities: legible finance hierarchy, normal-sized labels, amount-first chip composer, bounded glass navigation with opaque fallback, local accessibility, honest validation and state feedback. Keep native Android affordances. Tests use disposable data, never real-user erase/restore. Release credentials and hardware gaps are disclosed, not invented. Optional React prototype must remain isolated from production data if later requested.
