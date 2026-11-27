# Paisaro — PRD V3 implementation specification

Status: implementation and verification in progress. This document consolidates the supplied V3 requirements; it is not a verbatim copy of an unavailable source attachment.

## Product
An offline personal-finance ledger for India. English/Hindi, INR, integer paise, local SQLite. No payment processing, cloud services, analytics, ads, external APIs, runtime fonts or Android INTERNET permission.

## Non-negotiables
- Improve the existing Flutter project in place; preserve real data and working accounting behavior.
- Keep schema v10 unless a necessary, non-destructive migration is explicitly designed and tested.
- Use the supplied Paisaro logo, not a generated substitute.
- Never seed transactions in the production application. Test fixtures belong only to disposable test databases/emulators.
- Account totals exclude credit balances and linked instruments to avoid double counting.
- Production signing requires an owner-provided keystore; debug signing is not production readiness.

## Navigation and scope
Home, Transactions, center Add, Accounts, More. Home offers balance privacy, monthly inflow/outflow, spending breakdown, recent activity and feature shortcuts. Transactions provides search, kind/account/category/label/date filters and pagination. Accounts provides type filters, swipeable cards, selected-account history and management. More groups planning, reports, data tools and settings.

Preserve transaction add/edit/duplicate/delete; bank/cash/wallet/UPI/debit/credit accounts; bank-linked instruments; categories/labels; budgets; lending/repayments/reversal; loans/installments/calculator; reports; local reminders; encrypted backup/restore; CSV; data health; PIN/biometrics and erase confirmation.

## UI acceptance
- Coherent light/dark themes using bundled fonts and supplied brand mark.
- Clear amount hierarchy, Indian grouping, tabular numerals, safe long-text handling.
- Details, composition, filters and account management remain usable with keyboard/safe areas.
- Verify 320/360/390/412/480 logical widths, Hindi, 1.5x and large-text edge cases.
- Minimum 48dp interactive targets; labelled controls and non-color status cues.
- Reduced-motion preference respected by authored transitions.

## Evidence and release gates
Static analysis, regression tests, layout matrix, native smoke tests, before/after screenshots, 1k/10k/50k measured benchmarks, release APK/AAB inspection and signing disclosure. Browser rendering must never be cited as evidence for Android storage, notifications, biometric or file-picker behavior.

Missing reference material, device gaps, untested behavior and release blockers must be disclosed rather than marked complete.
