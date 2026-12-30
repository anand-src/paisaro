// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get greetingMorning => 'Good morning';

  @override
  String get greetingAfternoon => 'Good afternoon';

  @override
  String get greetingEvening => 'Good evening';

  @override
  String get legacyCurrencyAccountError =>
      'This account uses an unsupported legacy currency. Editing is disabled in this INR release; its currency and value have not been changed.';

  @override
  String get installmentPaid => 'Paid';

  @override
  String get editScheduledEmi => 'Edit scheduled EMI';

  @override
  String get scheduledInstallment => 'Scheduled installment';

  @override
  String get fullInstallmentHelp =>
      'This records the full scheduled installment. To change future installments, use Edit scheduled EMI. Partial repayments are not supported in this flow.';

  @override
  String get emiEditHelp =>
      'Change future unpaid installments only. Paid history, original principal, interest rate and account balances stay unchanged. Future interest is recalculated using the existing monthly method.';

  @override
  String get futureInstallments => 'Future installments';

  @override
  String get remainingPayable => 'Projected remaining payable';

  @override
  String get scheduleChangedError =>
      'The loan may have changed. Close and reopen this editor before trying again. No payment was posted.';

  @override
  String get backupWriteError =>
      'Unable to write and verify the backup. Choose a writable location with enough free space, then try again.';

  @override
  String get fieldRequired => 'This field is required.';

  @override
  String get loanRateValidation => 'Enter an annual rate from 0% to 1,000%.';

  @override
  String get loanTermValidation => 'Enter a term from 1 to 600 months.';

  @override
  String get loanDayValidation => 'Enter a due day from 1 to 31.';

  @override
  String get loanCustomValidation =>
      'Enter an EMI that covers monthly interest and repays the loan within 600 months.';

  @override
  String get loanAccountRequired =>
      'Add a bank, cash or wallet account in Accounts before creating or paying a loan.';

  @override
  String get loanStartDate => 'Loan start date';

  @override
  String get finalInstallment => 'Final installment';

  @override
  String get security => 'Security';

  @override
  String get dataManagement => 'Data management';

  @override
  String get destructiveActions => 'Destructive actions';

  @override
  String get profilePhotoError => 'Choose a readable image smaller than 8 MB.';

  @override
  String get profileEmailError =>
      'Enter a valid email address, or leave it empty.';

  @override
  String get profileLocalHelp =>
      'Your profile stays on this device and in backups you export. No registration or internet is needed.';

  @override
  String get restoreRecoveryCopy => 'Restore protected recovery copy';

  @override
  String get recoveryCopyHelp =>
      'Before each restore, Paisaro saves an encrypted copy in private app storage. It stays on this device and is removed when app data is cleared or the app is uninstalled.';

  @override
  String get lockStorageError =>
      'Secure credentials are unavailable. Your data remains locked. Try again.';

  @override
  String get lockThrottled =>
      'Too many incorrect attempts. Wait before trying again.';

  @override
  String get bioUnavailableHelp =>
      'Biometrics were cancelled, unavailable or not enrolled. You can use your PIN.';

  @override
  String get lockThirtySeconds => 'After 30 seconds';

  @override
  String get backupIntegrityError =>
      'Backup integrity check failed. Select an undamaged backup.';

  @override
  String get backupIncomplete =>
      'The backup is empty or incomplete. Export it again.';

  @override
  String get backupAccessError =>
      'Unable to read or verify this document. Try Downloads or select the file again.';

  @override
  String get backupRestoreSafe =>
      'Restoration failed. Current data remains safe.';

  @override
  String get backupSensitive =>
      'Backups contain sensitive financial information. Use a password and keep it safe; Paisaro cannot recover it.';

  @override
  String get backupRecoveryError =>
      'Unable to create the protected recovery copy. Restoration was not started.';

  @override
  String get backupLegacyWarning =>
      'Legacy backup: no checksum was included. Data will be validated before restoration.';

  @override
  String get currencyUnsupported =>
      'This file contains unsupported non-INR records. No data was converted or replaced.';

  @override
  String get automaticEmi => 'Automatic EMI';

  @override
  String get customEmi => 'Custom EMI';

  @override
  String get actualPayment => 'Actual payment amount';

  @override
  String get principalPrepayment => 'Principal prepayment';

  @override
  String get settleLoan => 'Settle loan';

  @override
  String get loanAllocationHelp =>
      'Regular payments clear scheduled interest first, then principal. Extra principal reduces future interest. A principal prepayment does not clear an unpaid interest amount.';

  @override
  String get customEmiHelp =>
      'Custom EMI changes the remaining duration and final installment, not the original principal or rate.';

  @override
  String get loanPaymentError =>
      'Check the payment amount, account and remaining balance. Duplicate or excess payments are not saved.';

  @override
  String get localProfile => 'Local profile';

  @override
  String get displayName => 'Display name';

  @override
  String get emailOptional => 'Email (optional)';

  @override
  String get profilePhoto => 'Choose profile picture';

  @override
  String get netBalance => 'Net Balance';

  @override
  String get filteredNetHelp =>
      'Filtered income minus expense. Transfers are not income or expense.';

  @override
  String get invalidAmount =>
      'Enter a valid amount range with up to two decimal places.';

  @override
  String get welcomeDescription =>
      'Your smart companion for effortless daily expense and budget tracking.';

  @override
  String get getStarted => 'Get Started';

  @override
  String get balanceHistory => 'Balance history';

  @override
  String get sharedBankBalance => 'Shared bank balance';

  @override
  String get newestFirst => 'Date: newest first';

  @override
  String get oldestFirst => 'Date: oldest first';

  @override
  String get highestFirst => 'Amount: highest first';

  @override
  String get lowestFirst => 'Amount: lowest first';

  @override
  String get transactionName => 'Transaction name';

  @override
  String get minimumAmount => 'Minimum amount';

  @override
  String get maximumAmount => 'Maximum amount';

  @override
  String get applyFilters => 'Apply Filters';

  @override
  String get resetFilters => 'Reset Filters';

  @override
  String matchingTransactions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions',
      one: '1 transaction',
    );
    return '$_temp0';
  }

  @override
  String get linkBank => 'Balance account';

  @override
  String get independent => 'Independent balance';

  @override
  String get spendingOverview => 'Spending overview';

  @override
  String get noSpending => 'No expenses this month';

  @override
  String get savingsIcon => 'Savings';

  @override
  String get emerald => 'Emerald';

  @override
  String get blue => 'Blue';

  @override
  String get berry => 'Berry';

  @override
  String get ochre => 'Ochre';

  @override
  String get violet => 'Violet';

  @override
  String get labels => 'Labels';

  @override
  String get categories => 'Categories';

  @override
  String get groupName => 'Name';

  @override
  String get addLabel => 'Add label';

  @override
  String get addCategory => 'Add category';

  @override
  String get daily => 'Daily';

  @override
  String get weekly => 'Weekly';

  @override
  String get monthly => 'Monthly';

  @override
  String get previous => 'Previous';

  @override
  String get next => 'Next';

  @override
  String get netCash => 'Net cash flow';

  @override
  String get creditCard => 'Credit card';

  @override
  String get creditLimit => 'Credit limit';

  @override
  String get cycleDay => 'Statement day (1–31)';

  @override
  String get dueDay => 'Due day (1–31)';

  @override
  String get outstanding => 'Outstanding balance';

  @override
  String get cardCredit => 'Credit balance';

  @override
  String get availableCredit => 'Available credit';

  @override
  String get utilization => 'Utilization';

  @override
  String get payBill => 'Record bill payment';

  @override
  String get paymentHistory => 'Payment history';

  @override
  String get overLimit => 'Over limit';

  @override
  String get budgets => 'Budgets';

  @override
  String get budgetLimit => 'Monthly limit';

  @override
  String get repeatMonthly => 'Repeat monthly';

  @override
  String get remaining => 'Remaining';

  @override
  String get dailyAllowance => 'Daily allowance';

  @override
  String get daysLeft => 'Days remaining';

  @override
  String get nearLimit => 'Near limit';

  @override
  String get overBudget => 'Over budget';

  @override
  String get normal => 'On track';

  @override
  String get emptyBudgets => 'No budgets for this month';

  @override
  String get allocated => 'Total allocated';

  @override
  String get ious => 'Lending & IOUs';

  @override
  String get lent => 'Money lent';

  @override
  String get borrowed => 'Money borrowed';

  @override
  String get person => 'Person';

  @override
  String get repayment => 'Repayment';

  @override
  String get dueDate => 'Due date';

  @override
  String get settled => 'Settled';

  @override
  String get overdue => 'Overdue';

  @override
  String get pending => 'Pending';

  @override
  String get emptyIous => 'No lending records yet';

  @override
  String get principal => 'Principal';

  @override
  String get loans => 'EMI & loans';

  @override
  String get addLoan => 'Add loan';

  @override
  String get lender => 'Lender';

  @override
  String get rate => 'Annual interest (%)';

  @override
  String get tenure => 'Term in months';

  @override
  String get existing => 'Already received the loan';

  @override
  String get interest => 'Interest';

  @override
  String get installments => 'Installments';

  @override
  String get payEmi => 'Record installment';

  @override
  String get loanProceeds => 'Loan disbursement';

  @override
  String get nextDue => 'Next due';

  @override
  String get emptyLoans => 'No loans recorded';

  @override
  String get emi => 'EMI principal';

  @override
  String get reports => 'Reports';

  @override
  String get noResults => 'No records for this period';

  @override
  String get notifications => 'Reminders';

  @override
  String get backup => 'Backup';

  @override
  String get reviewAlert => 'Open Paisaro to review your reminder.';

  @override
  String get permissionDenied =>
      'Notifications are disabled in Android settings.';

  @override
  String get unread => 'Unread';

  @override
  String get read => 'Read';

  @override
  String get today => 'Today';

  @override
  String get allAccounts => 'All accounts';

  @override
  String accountCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count accounts',
      one: '1 account',
    );
    return '$_temp0';
  }

  @override
  String accountPageLabel(String name, int page, int count) {
    return '$name, $page of $count';
  }

  @override
  String get noTransactionsToday => 'No transactions today';

  @override
  String get restoreRefreshFailed =>
      'Data was restored, but the screen could not refresh. Reopen the app to reload your records.';

  @override
  String get accountRequiredHelp =>
      'Add an account to record where money comes from or goes. You can explore the app without one.';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get thisWeek => 'This week';

  @override
  String get lastMonth => 'Previous month';

  @override
  String get period => 'Period';

  @override
  String get addAccount => 'Add account';

  @override
  String get transaction => 'Transaction';

  @override
  String get accountType => 'Account type';

  @override
  String get bank => 'Bank';

  @override
  String get cash => 'Cash';

  @override
  String get wallet => 'Wallet';

  @override
  String get debitCard => 'Debit card';

  @override
  String get type => 'Type';

  @override
  String get expense => 'Expense';

  @override
  String get income => 'Income';

  @override
  String get transfer => 'Transfer';

  @override
  String get account => 'Account';

  @override
  String get destination => 'Destination';

  @override
  String get category => 'Category';

  @override
  String get accountName => 'Account name';

  @override
  String get noteOptional => 'Note (optional)';

  @override
  String get openingBalance => 'Opening balance';

  @override
  String get amount => 'Amount';

  @override
  String get cancel => 'Cancel';

  @override
  String get checkTheAmountAndSelectionsAccountNamesMustBeUnique =>
      'Check the amount and selections. Account names must be unique.';

  @override
  String get save => 'Save';

  @override
  String get home => 'Home';

  @override
  String get transactions => 'Transactions';

  @override
  String get accounts => 'Accounts';

  @override
  String get more => 'More';

  @override
  String get language => 'Language';

  @override
  String get appearance => 'Appearance';

  @override
  String get system => 'System';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get welcomeToPaisaro => 'Welcome to Paisaro';

  @override
  String
  get manageYourMoneyOfflineYourRecordsStayOnThisDeviceKeepAnExternalBackupBeforeUninstalling =>
      'Manage your money offline. Your records stay on this device. Keep an external backup before uninstalling.';

  @override
  String get createFirstAccount => 'Create first account';

  @override
  String get totalBalance => 'Total balance';

  @override
  String get toggleAmounts => 'Toggle amounts';

  @override
  String get showAmounts => 'Show amounts';

  @override
  String get hideAmounts => 'Hide amounts';

  @override
  String get thisMonth => 'This month';

  @override
  String get recentTransactions => 'Recent transactions';

  @override
  String get viewAll => 'View all';

  @override
  String get loadMore => 'Load more';

  @override
  String get noTransactionsYetTapToRecordYourFirstOne =>
      'No transactions yet. Tap + to record your first one.';

  @override
  String get addTransaction => 'Add transaction';

  @override
  String get brand => 'Paisaro';

  @override
  String get english => 'English';

  @override
  String get hindi => 'हिन्दी';

  @override
  String get upi => 'UPI';

  @override
  String get edit => 'Edit';

  @override
  String get delete => 'Delete';

  @override
  String get duplicate => 'Duplicate';

  @override
  String get deletePrompt => 'Delete this record?';

  @override
  String get details => 'Details';

  @override
  String get search => 'Search';

  @override
  String get filters => 'Filters';

  @override
  String get all => 'All';

  @override
  String get dateRange => 'Date range';

  @override
  String get clear => 'Clear';

  @override
  String get archive => 'Archive';

  @override
  String get restore => 'Activate';

  @override
  String get included => 'Include in total balance';

  @override
  String get useDefault => 'Default account';

  @override
  String get noMatches => 'No matching transactions';

  @override
  String get failed =>
      'Unable to save this change. Check the record and try again.';

  @override
  String get loadFailedTitle => 'Couldn\'t load your data';

  @override
  String get loadFailedHelp =>
      'Your ledger is safe on this device. Try again, and if it keeps happening, restart the app.';

  @override
  String get schemaTooNewTitle => 'Update Paisaro to open this ledger';

  @override
  String get schemaTooNewHelp =>
      'This data was saved by a newer version of the app. Your ledger is safe; update Paisaro and try again.';

  @override
  String get history => 'Account history';

  @override
  String get date => 'Date';

  @override
  String get retry => 'Retry';

  @override
  String get saved => 'Saved';

  @override
  String get archived => 'Archived';

  @override
  String get active => 'Active';

  @override
  String get category0 => 'Food & Dining';

  @override
  String get category1 => 'Transport';

  @override
  String get category2 => 'Shopping';

  @override
  String get category3 => 'Groceries';

  @override
  String get category4 => 'Rent';

  @override
  String get category5 => 'Bills & Utilities';

  @override
  String get category6 => 'Education';

  @override
  String get category7 => 'Health';

  @override
  String get category8 => 'Entertainment';

  @override
  String get category9 => 'Travel';

  @override
  String get category10 => 'Subscriptions';

  @override
  String get category11 => 'Loan Interest';

  @override
  String get category12 => 'Other Expenses';

  @override
  String get category13 => 'Salary';

  @override
  String get category14 => 'Freelancing';

  @override
  String get category15 => 'Business';

  @override
  String get category16 => 'Allowance';

  @override
  String get category17 => 'Gifts';

  @override
  String get category18 => 'Interest';

  @override
  String get category19 => 'Other Income';

  @override
  String get settings => 'Settings';

  @override
  String get appearanceAndLanguage => 'Appearance & language';

  @override
  String get securityAndData => 'Security & data';

  @override
  String get legal => 'Legal';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get termsConditions => 'Terms & conditions';

  @override
  String get aboutPaisaro => 'About Paisaro';

  @override
  String get version => 'Version';

  @override
  String get licenses => 'Licenses';

  @override
  String get tagline => 'Your Money. Your Control.';

  @override
  String get aboutBody =>
      'Paisaro is a fully offline personal finance manager for everyday money. Track accounts, income, expenses, transfers, budgets, lending, EMIs and labels. Every amount is stored as integer paise and formatted in Indian rupees. English and Hindi are built in.';

  @override
  String get privacyBody =>
      'Paisaro stores your financial records and profile on this device. The Android release has no internet permission, cloud sync or analytics. Reminders run locally. The optional app lock protects access to the screen. It does not encrypt the SQLite database.\n\nBefore restoring data, Paisaro can create a private encrypted recovery copy. Exported backups are encrypted only when you choose a password. CSV files and unprotected backups are readable by anyone with access to them. Erasing the app data or uninstalling does not remove external exports.\n\nhttps://paisaro-website.vercel.app/\npaisaro.support@gmail.com';

  @override
  String get csvTooLarge =>
      'Split this CSV into smaller files with the same headers. Use up to 16 MB, 100,000 rows, 128 columns and 1 million cells per file.';

  @override
  String get csvEncodingError => 'Save the file as CSV UTF-8 and try again.';

  @override
  String get backupTooLarge => 'Choose a Paisaro backup up to 64 MB.';

  @override
  String get termsBody =>
      'Paisaro is a personal record-keeping tool. It does not connect to banks, move money or provide financial advice. You are responsible for the accuracy of what you enter and for keeping your own backups. Amounts and calculations are provided as recorded, without warranty. The app lock restricts access to the interface but does not encrypt the database. Use the app lawfully and keep your device secure.';

  @override
  String get defaultAccount => 'Default account';

  @override
  String get backupRestore => 'Backup & restore';

  @override
  String get exportBackup => 'Export backup';

  @override
  String get restoreBackup => 'Restore from backup';

  @override
  String get protectWithPassword => 'Protect with password';

  @override
  String get backupPassword => 'Backup password';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get passwordRequired => 'Use at least 6 characters';

  @override
  String get passwordMismatch => 'Passwords do not match';

  @override
  String get saveBackup => 'Save backup';

  @override
  String get backupSaved => 'Backup saved';

  @override
  String get backupFailed => 'Could not create the backup';

  @override
  String get saveSafetyCopy => 'Save a safety copy first';

  @override
  String get restorePreview => 'Restore preview';

  @override
  String get backupDate => 'Backup date';

  @override
  String get records => 'Records';

  @override
  String get databaseSchema => 'Database schema';

  @override
  String get netLedger => 'Net ledger';

  @override
  String get restoreWarning => 'This replaces all current data on this device.';

  @override
  String get restoreSuccess => 'Backup restored';

  @override
  String get invalidBackup => 'This file is not a valid Paisaro backup';

  @override
  String get unsupportedVersion =>
      'This backup was made by an unsupported version';

  @override
  String get wrongPassword => 'Incorrect password';

  @override
  String get enterBackupPassword => 'Enter backup password';

  @override
  String get unlock => 'Unlock';

  @override
  String get lastBackup => 'Last successful backup';

  @override
  String get never => 'Never';

  @override
  String get chooseFile => 'Choose file';

  @override
  String get restoreNow => 'Restore';

  @override
  String get csvImportExport => 'CSV import & export';

  @override
  String get exportCsv => 'Export CSV';

  @override
  String get importCsv => 'Import CSV';

  @override
  String get csvExported => 'CSV exported';

  @override
  String get csvFailed => 'Could not read or write that CSV file';

  @override
  String get noRows => 'This file has no data rows';

  @override
  String get columnMapping => 'Column mapping';

  @override
  String get columnMappingRequired =>
      'Map date, amount and account columns to continue';

  @override
  String get dateColumn => 'Date column';

  @override
  String get timeColumn => 'Time column';

  @override
  String get typeColumn => 'Type column';

  @override
  String get amountColumn => 'Amount column';

  @override
  String get accountColumn => 'Account column';

  @override
  String get destinationColumn => 'Destination column';

  @override
  String get categoryColumn => 'Category column';

  @override
  String get labelsColumn => 'Labels column';

  @override
  String get noteColumn => 'Note column';

  @override
  String get ignore => 'Ignore';

  @override
  String get rowsTotal => 'Rows';

  @override
  String get validRows => 'Valid rows';

  @override
  String get duplicateRows => 'Duplicate rows';

  @override
  String get invalidRows => 'Invalid rows';

  @override
  String get importConfirm => 'Import the valid rows now?';

  @override
  String get applyImport => 'Import';

  @override
  String get importSummary => 'Imported';

  @override
  String get duplicatesSkipped => 'duplicates skipped';

  @override
  String get invalidRow => 'Invalid row';

  @override
  String get csvDate => 'Check the date format';

  @override
  String get csvAmount => 'Enter a positive amount with up to two decimals';

  @override
  String get csvType => 'Type must be income, expense or transfer';

  @override
  String get csvAccount => 'Account not found';

  @override
  String get csvArchived => 'Account is archived';

  @override
  String get csvDestination => 'Destination account not found';

  @override
  String get csvSameLedger => 'Source and destination share a ledger';

  @override
  String get csvCategory => 'Category not found for this type';

  @override
  String get dataHealth => 'Data health';

  @override
  String get healthIssues => 'Potential issues';

  @override
  String get noHealthIssues =>
      'No problems found. Your records look consistent.';

  @override
  String get noAutomaticChanges =>
      'Paisaro never changes or deletes records from this screen.';

  @override
  String get rerun => 'Run again';

  @override
  String get healthInvalidAmount => 'Events with zero or negative amounts';

  @override
  String get healthInvalidAmountHint =>
      'Every amount must be stored as a positive number of paise.';

  @override
  String get healthUnknownKind => 'Unrecognised event types';

  @override
  String get healthUnknownKindHint =>
      'These records do not match a known transaction type.';

  @override
  String get healthMissingEntries => 'Events without ledger entries';

  @override
  String get healthMissingEntriesHint =>
      'An event should always create at least one account entry.';

  @override
  String get healthBrokenTransfer => 'Broken transfers';

  @override
  String get healthBrokenTransferHint =>
      'A transfer needs two different ledgers and both sides.';

  @override
  String get healthCategoryKind => 'Category type mismatch';

  @override
  String get healthCategoryKindHint =>
      'Income and expense events should use a category of the same type.';

  @override
  String get healthDuplicate => 'Possible duplicates';

  @override
  String get healthDuplicateHint =>
      'Same type, amount, account, note and day. Review each pair before acting.';

  @override
  String get healthIouBalance => 'Lending balances out of range';

  @override
  String get healthIouBalanceHint =>
      'A remaining lending balance must be between zero and the principal.';

  @override
  String get healthLoanSchedule => 'Loan schedule does not reconcile';

  @override
  String get healthLoanScheduleHint =>
      'Installment principal should add up to the original loan amount.';

  @override
  String get healthInstallmentCount => 'Installment count mismatch';

  @override
  String get healthInstallmentCountHint =>
      'The number of installments should match the loan term.';

  @override
  String get healthBadBankLink => 'Unsafe bank links';

  @override
  String get healthBadBankLinkHint =>
      'Linked instruments must point at an active bank account.';

  @override
  String get healthOrphanEntry => 'Orphan ledger entries';

  @override
  String get healthOrphanEntryHint =>
      'Every entry should belong to an event and an account.';

  @override
  String get healthForeignKey => 'Broken references';

  @override
  String get healthForeignKeyHint =>
      'A record points at another record that no longer exists.';

  @override
  String get appLock => 'App lock';

  @override
  String get lockDoesNotEncrypt =>
      'App lock hides the app. It does not encrypt the database.';

  @override
  String get setPin => 'Set PIN';

  @override
  String get changePin => 'Change PIN';

  @override
  String get confirmPin => 'Confirm PIN';

  @override
  String get pin => 'PIN';

  @override
  String get pinInvalid => 'PIN must be 4 to 6 digits';

  @override
  String get pinMismatch => 'PINs do not match';

  @override
  String get biometrics => 'Biometric unlock';

  @override
  String get biometricsUnavailable =>
      'Biometrics are not available on this device';

  @override
  String get lockAfter => 'Lock after';

  @override
  String get immediately => 'Immediately';

  @override
  String get minutes => 'Minutes';

  @override
  String get lockNow => 'Lock now';

  @override
  String get paisaroLocked => 'Paisaro is locked';

  @override
  String get enterPin => 'Enter your PIN';

  @override
  String get incorrectPin => 'Incorrect PIN';

  @override
  String get useBiometrics => 'Use biometrics';

  @override
  String get eraseAllData => 'Erase all data';

  @override
  String get eraseWarning =>
      'This permanently deletes all accounts, transactions and settings on this device. Export a backup first.';

  @override
  String get continueLabel => 'Continue';

  @override
  String get typeToConfirm => 'Type the phrase below to confirm';

  @override
  String get erasePhrase => 'ERASE';

  @override
  String get eraseMismatch => 'The phrase does not match';

  @override
  String get erased => 'All data erased';

  @override
  String get eraseFailed => 'Could not erase all data';

  @override
  String get markAllRead => 'Mark all as read';

  @override
  String get close => 'Close';

  @override
  String get onboardingOffline => 'Works fully offline';

  @override
  String get onboardingPrivacy => 'Your records stay on this device';

  @override
  String get onboardingBackup => 'Keep a backup before uninstalling';

  @override
  String get repaymentDeleted => 'Repayment reversed';

  @override
  String get reverseRepayment => 'Reverse this repayment?';

  @override
  String get settleInFull => 'Settle in full';

  @override
  String get totalToReceive => 'Total to receive';

  @override
  String get totalToPay => 'Total to pay';

  @override
  String get emiCalculator => 'EMI calculator';

  @override
  String get calculate => 'Calculate';

  @override
  String get monthlyEmi => 'Monthly EMI';

  @override
  String get totalInterest => 'Total interest';

  @override
  String get totalPayment => 'Total repayment';

  @override
  String get overview => 'Overview';

  @override
  String get availableBalance => 'Available balance';

  @override
  String get manageAccount => 'Manage account';

  @override
  String get note => 'Note';

  @override
  String get planning => 'Planning';

  @override
  String get insights => 'Insights';

  @override
  String get dataAndBackup => 'Data and backup';

  @override
  String get settingsAndPrivacy => 'Settings and privacy';

  @override
  String get noAccountsYet => 'No accounts yet';

  @override
  String get swipeAccounts => 'Swipe to switch accounts';

  @override
  String get totalSpent => 'Total spent';

  @override
  String get deleteTransaction => 'Delete transaction';

  @override
  String get accountHistoryEmpty => 'No transactions for this account yet';

  @override
  String get previousMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String get noSpendingYet => 'No spending recorded';

  @override
  String get addAnExpenseToSeeTheBreakdown =>
      'Add an expense to see where your money goes.';

  @override
  String get addBudget => 'Add budget';

  @override
  String get time => 'Time';

  @override
  String get saveExpense => 'Save expense';

  @override
  String get saveIncome => 'Save income';

  @override
  String get saveTransfer => 'Save transfer';

  @override
  String get enterValidAmount =>
      'Enter at least ₹0.01, using up to two decimal places.';

  @override
  String get chooseAccount => 'Choose an account.';

  @override
  String get chooseCategory => 'Choose a category.';

  @override
  String get chooseDifferentAccount => 'Choose a different destination ledger.';

  @override
  String get transactionActions => 'Transaction actions';

  @override
  String get navigation => 'Navigation';

  @override
  String get opaqueNavigation => 'Opaque navigation';

  @override
  String get opaqueNavigationHelp =>
      'Turn off glass blur for simpler visuals and lower graphics cost.';

  @override
  String get budgetEmptyHelp =>
      'Set a monthly category limit to track your remaining allowance.';

  @override
  String get reminderPreferences => 'Reminder preferences';

  @override
  String get reminderHistory => 'Reminder history';

  @override
  String get noReminders => 'No active reminders';

  @override
  String get lendingEmptyHelp =>
      'Record money lent or borrowed, then track repayments here.';

  @override
  String get loanEmptyHelp =>
      'Add a loan to track principal, interest and upcoming installments.';

  @override
  String get savingsAccount => 'Savings account';

  @override
  String get accountHolder => 'Account holder name';

  @override
  String get holderNotSet => 'Holder not added';

  @override
  String get numberNotSet => 'No number added';

  @override
  String get lastFourDigits => 'Last four digits (optional)';

  @override
  String get lastFourHelp =>
      'Store only the final four digits, never the full account or card number.';

  @override
  String get currency => 'Currency';

  @override
  String get inrOnly => 'INR only. No exchange rates or currency conversion.';

  @override
  String get accountIcon => 'Account icon';

  @override
  String get primaryColor => 'Primary color';

  @override
  String get accentColor => 'Accent color';

  @override
  String get excludeBalance => 'Exclude from total balance';

  @override
  String get linkedExcluded =>
      'Linked instruments and credit limits are not counted as cash.';

  @override
  String get saveAccount => 'Save Account';

  @override
  String get editAccount => 'Edit account details';

  @override
  String get accountFormError =>
      'Check the name, amount and last four digits. Account names must be unique.';

  @override
  String get accountLedgerLocked =>
      'Account type and linked bank cannot be changed.';

  @override
  String get correctBalance => 'Correct current balance';

  @override
  String get correctBalanceHelp =>
      'Leave blank to keep the current balance. A correction is recorded separately from income and expenses.';

  @override
  String get balanceAdjustment => 'Balance correction';

  @override
  String get archiveAccount => 'Archive account?';

  @override
  String get reactivateAccount => 'Reactivate account?';

  @override
  String get archiveAccountHelp =>
      'Records are kept. Archived accounts are excluded from the home balance and new transactions.';

  @override
  String get confirm => 'Confirm';

  @override
  String get deleteRecordHelp =>
      'Only the selected record will be deleted. This action cannot be undone.';

  @override
  String get bankAndCards => 'Bank accounts & cards';

  @override
  String get otherAccounts => 'Other accounts';

  @override
  String get activeAccounts => 'Active accounts';

  @override
  String get includeArchivedAccounts => 'Include archived accounts';

  @override
  String get searchTransactions => 'Search transactions';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get customDateRange => 'Custom date range';

  @override
  String get expenses => 'Expenses';

  @override
  String get periodTrend =>
      'Actual income or expense by date; empty dates are zero';

  @override
  String get noTransactionsInPeriod => 'No transactions in this period';

  @override
  String get editLabel => 'Edit label';

  @override
  String get labelSingular => 'Label';

  @override
  String get transactionSingular => 'Transaction';

  @override
  String get labelDetails => 'Label details';

  @override
  String get labelInfo => 'About labels';

  @override
  String get labelInfoHelp =>
      'Use labels to group transactions across accounts and categories. A transaction can have up to five labels. Each label shows its own totals; do not add label totals together when transactions share labels.';

  @override
  String get labelNameError => 'Enter a unique label name.';

  @override
  String get listView => 'List view';

  @override
  String get gridView => 'Grid view';

  @override
  String get overall => 'Overall';

  @override
  String get yearly => 'Yearly';

  @override
  String get total => 'Total';

  @override
  String get noLabelsYet => 'No labels yet';

  @override
  String get deleteLabel => 'Delete label?';

  @override
  String get deleteLabelHelp =>
      'This removes the label from all transactions. Your transactions, balances and other labels are kept.';

  @override
  String get noLabelTransactions => 'No transactions in this period';

  @override
  String get labelAddHelp =>
      'Tap + to record a transaction with this label already selected.';

  @override
  String get labelNetHelp =>
      'Income − expenses. Transfers and principal excluded.';

  @override
  String get labelGroupingHelp =>
      'Group the loaded history by day, week, month or year. Load more reveals older records.';

  @override
  String get categoryArchiveHelp =>
      'Categories used by records or budgets will be archived to preserve their history.';

  @override
  String get groupImage => 'Choose icon image';

  @override
  String get groupNameError => 'Enter a unique name of up to 80 characters.';

  @override
  String get customColour => 'Custom colour';

  @override
  String get colourHue => 'Hue';

  @override
  String get colourSaturation => 'Saturation';

  @override
  String get colourBrightness => 'Brightness';

  @override
  String get glassColour => 'Glass colour';

  @override
  String get glassPreview => 'Preview';

  @override
  String get rubyBlack => 'Ruby Black';

  @override
  String get cobaltBlue => 'Cobalt Blue';

  @override
  String get applyAppearance => 'Apply appearance';

  @override
  String get reset => 'Reset';

  @override
  String get done => 'Done';

  @override
  String get decimal => 'Decimal point';

  @override
  String get addNote => 'Add note';

  @override
  String get amountInInr => 'Amount in INR';

  @override
  String get fromAccount => 'Paid from';

  @override
  String get toAccount => 'To account';

  @override
  String get cashFlow => 'Cash flow';

  @override
  String get transactionDetails => 'Transaction details';

  @override
  String get editTransaction => 'Edit transaction';

  @override
  String get loanAmount => 'Loan amount';

  @override
  String get annualRate => 'Annual rate';

  @override
  String get monthsShort => 'months';

  @override
  String get loanDetails => 'Loan details';

  @override
  String get repaymentSplit => 'Repayment split';

  @override
  String get estimateNote => 'Estimate based on monthly reducing balance.';

  @override
  String get estimatedEmi => 'Estimated monthly EMI';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get swapAccounts => 'Swap accounts';

  @override
  String get transactionSaved => 'Transaction saved';

  @override
  String get recorded => 'recorded';

  @override
  String get viewTransaction => 'View transaction';

  @override
  String get addAnother => 'Add another';

  @override
  String get backToHome => 'Back to Home';

  @override
  String get chooseDate => 'Choose date';

  @override
  String get chooseTime => 'Choose time';

  @override
  String get setTime => 'Set time';

  @override
  String get saveNote => 'Save note';

  @override
  String get currentBalance => 'Current balance';

  @override
  String get balanceAfter => 'Balance after deletion';

  @override
  String get hours => 'Hours';

  @override
  String get loanScheduleTitle => 'EMI schedule';

  @override
  String get loanPrincipalLeft => 'Principal left';

  @override
  String get loanOriginal => 'Original loan';

  @override
  String get loanManage => 'Manage loan';

  @override
  String get loanPaymentSchedule => 'Payment schedule';

  @override
  String get loanEditFuture => 'Edit future EMIs';

  @override
  String get loanAdjustUpcoming => 'Adjust upcoming payments';

  @override
  String get loanInstalmentsLeft => 'instalments left';

  @override
  String get loanRecordedPayments => 'recorded payments';

  @override
  String get loanRecordPayment => 'Record payment';

  @override
  String get loanPaidWord => 'paid';

  @override
  String get loanDueOn => 'Due on the';

  @override
  String get loanNextPayment => 'Next payment';

  @override
  String get loanStartedBefore => 'Started before today';

  @override
  String get loanUseFixed => 'Use a fixed payment amount';

  @override
  String get loanMonthlyInstalment => 'Monthly instalment';

  @override
  String get loanUseCustom => 'Use custom EMI';

  @override
  String get loanRevisedPlan => 'Revised plan';

  @override
  String get loanInterestRate => 'Interest rate';

  @override
  String get loanInstalments => 'Instalments';

  @override
  String get loanLastPayment => 'Last payment';

  @override
  String get loanUseThisAmount => 'Use this amount';

  @override
  String get loanCurrentEmi => 'Current EMI';

  @override
  String get loanNewPayment => 'New payment';

  @override
  String get loanInstalmentAmount => 'Instalment amount';

  @override
  String get loanApplyTo => 'Apply changes to';

  @override
  String get loanThisOnly => 'This instalment only';

  @override
  String get loanAllFuture => 'All future instalments';

  @override
  String get loanUpdatedSchedule => 'Updated schedule';

  @override
  String get loanNextInstalment => 'Next instalment';

  @override
  String get loanFollowing => 'Following';

  @override
  String get loanEach => 'each';

  @override
  String get loanFinalPayment => 'Final payment';

  @override
  String loanCompletedStay(int count) {
    return 'Your $count completed payments stay unchanged.';
  }

  @override
  String get loanRecordEmi => 'Record EMI';

  @override
  String get loanScheduledPayment => 'Scheduled payment';

  @override
  String get loanPaymentDetails => 'Payment details';

  @override
  String get loanPaidFrom => 'Paid from';

  @override
  String get loanPaymentDate => 'Payment date';

  @override
  String get loanAvailable => 'available';

  @override
  String get loanBalanceAfter => 'Balance after payment';

  @override
  String get loanPayTip => 'This records a payment you made outside Paisaro.';

  @override
  String get loanEmiRecorded => 'EMI recorded';

  @override
  String get loanRemainingLoan => 'Remaining loan';

  @override
  String get loanPaymentSummary => 'Payment summary';

  @override
  String get loanScheduledDate => 'Scheduled date';

  @override
  String get loanPrincipalRepaid => 'Principal repaid';

  @override
  String get loanInterestPaid => 'Interest paid';

  @override
  String get loanTotalPaid => 'Total paid';

  @override
  String get loanPaymentsCount => 'payments';

  @override
  String get loanComplete => 'complete';

  @override
  String get loanUpcoming => 'Upcoming';

  @override
  String get loanViewSchedule => 'View schedule';

  @override
  String get loanHistoryTip =>
      'Only recorded payments appear here. Upcoming payments are listed in the schedule.';

  @override
  String get loanCustomTip =>
      'A higher monthly payment shortens the repayment period. Review the last instalment before saving.';

  @override
  String get paidFromAccount => 'Payment account';

  @override
  String get saving => 'Saving';

  @override
  String get labelActivity => 'Label activity';

  @override
  String get icon => 'Icon';

  @override
  String get myProfile => 'My profile';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get thisDevice => 'This device';

  @override
  String get preferences => 'Preferences';

  @override
  String get onLabel => 'On';

  @override
  String get newLabel => 'New';

  @override
  String get recentAlerts => 'Recent alerts';

  @override
  String get earlier => 'Earlier';

  @override
  String get backupReminderHelp => 'Save a copy of your ledger';

  @override
  String get notificationHelp =>
      'Allow notifications in Android settings to receive reminders.';

  @override
  String get privacyTerms => 'Privacy & terms';

  @override
  String get localDataPermissions => 'Local data and permissions';

  @override
  String get usingPaisaro => 'Using Paisaro';

  @override
  String get fontsIconsLibraries => 'Fonts, icons and libraries';

  @override
  String get yourDataInPaisaro => 'Your data in Paisaro';

  @override
  String get reviewLocalData =>
      'Review how local data, device access and backups work.';

  @override
  String get chooseYourLanguage => 'Choose your language';

  @override
  String get changeLanguageHelp =>
      'Change the language used in menus and forms.';

  @override
  String get saveLanguage => 'Save language';

  @override
  String get payFrom => 'Pay from';

  @override
  String get defaultAccountHelp => 'Used first when you add a transaction.';

  @override
  String get defaultAccountNote =>
      'You can choose a different account while recording a transaction.';

  @override
  String get setDefault => 'Set default';

  @override
  String get balancePrivacy => 'Balance privacy';

  @override
  String get amountsHidden => 'Amounts hidden';

  @override
  String get amountsVisible => 'Amounts visible';

  @override
  String get hideBalancesHelp =>
      'Hide balances and transaction values when someone else can see your screen.';

  @override
  String get acrossPaisaro => 'Across Paisaro';
}
