# V4 workflow evidence and boundaries

This is a coverage map, not a claim that every OS dialog and device has been tested.

Final evidence update: full suite133/133 passes. Native expense/income/transfer saves, bank/Pocket swipe/history, cold relaunch persistence of newly created fixtures, budget creation, lending partial/full settlement, opaque toggle, Hindi/dark/large text and all major destinations were checked. Final APK/AAB privacy/signature/AOT checks passed for debug-signed test builds. Native frame timings, OS delivery/biometrics/file flows and exhaustive control coverage remain open. Detailed final boundaries in `ANDROID_NATIVE_V4.md` and `TEST_REPORT.md` supersede the implementation-time pending notes below.

| Workflow | Automated evidence | Native scope / open gate |
|---|---|---|
| Expense/income/transfer | `v4_composer_test.dart` enters ₹0.01, invalid 3dp, type/account/category selection and successful one-row commits; core tests cover rollback and transfers | Final release composer walkthrough pending |
| Details/edit/copy/delete | `screens_test.dart` opens overflow, cancels then confirms deletion; `v4_details_test.dart` checks 320/2x both locales/themes and menu separation | Final native details/menu capture pending |
| Account switching and links | `account_history_ui_test.dart` verifies selected ledger, linked incoming transfer sign and ordinary monthly summaries excluding transfers | Swipe/history isolation captured in V3; repeat V4 |
| Credit debt/payments | `card_test.dart` financial regression; `v4_credit_layout_test.dart` very large debt/320/2x and true 150% utilization (only progress fill is capped) | Final ARM/OEM/card native matrix unverified |
| Budgets | Core threshold/daily-allocation tests; visible creation form stores exact 10050 paise in `v4_advanced_workflows_test.dart` | Permission-triggered budget delivery unverified |
| Lending | Core principal/repayment/reversal tests; visible create, partial repayment, settle-in-full forms tested | Runtime refresh assertion repaired; final native nested walkthrough pending |
| Loans/EMI | Core amortization/interest/payment split; visible setup and installment payment tested, zero-interest principal not misclassified as expense | Runtime refresh assertion repaired; final native nested walkthrough pending |
| Categories/labels | Core management, five unique labels, analytics; visible create category/choose icon and create label tested | Runtime refresh assertion repaired; production glyphs now honor metadata |
| Reports | SQL grouping/filter regression and populated responsive screens | Native destination captured before; final capture pending |
| Reminders | Core alert generation/deduplication; preference/history layout | Delivery, permission denied/granted and reboot/time-zone behavior not certified |
| Backup/restore | Snapshot/table/crypto/integrity/wrong-password and atomic recovery regressions on disposable databases | Native file-picker and interrupted-restore matrix unverified |
| CSV | Canonical export, quoting/formula defense, mapping/validation/duplicates and apply regressions | Native document UI/Excel compatibility not exhaustively verified |
| Data Health | Core corruption/read-only checks; visible Run again tested | Future-returning refresh callback repaired |
| Security | PIN cryptography tests; lock/biometric/inactivity implementation retained | Hardware enrollment, cancellation/failure and background timeout matrix unverified; app lock is not DB encryption |
| Theme/language/visibility | Existing full application workflow and 60 primary layout cases; opaque preference persists across Settings reopening | Final light/dark/Hindi/large-text captures pending |
| Accessibility | Navigation target guideline and tap semantics; token, tinted-status and worst-case glass contrast tests | Whole-app manual TalkBack/contrast/48dp audit remains distinct |
| Performance | 1k/10k/50k warm SQL timings; profile-mode native frame-timing harness added | First native run failed VM service connection; retry/build results documented separately, never invented as FPS |

All destructive/large dataset tests use in-memory or disposable test databases. No actual user's financial database was erased or restored. Browser research is not Android-native test evidence. A separate React prototype was optional and not selected; production architecture was not altered for Flutter Web.
