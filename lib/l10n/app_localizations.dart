import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
  ];

  /// No description provided for @greetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get greetingMorning;

  /// No description provided for @greetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get greetingAfternoon;

  /// No description provided for @greetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get greetingEvening;

  /// No description provided for @legacyCurrencyAccountError.
  ///
  /// In en, this message translates to:
  /// **'This account uses an unsupported legacy currency. Editing is disabled in this INR release; its currency and value have not been changed.'**
  String get legacyCurrencyAccountError;

  /// No description provided for @installmentPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get installmentPaid;

  /// No description provided for @editScheduledEmi.
  ///
  /// In en, this message translates to:
  /// **'Edit scheduled EMI'**
  String get editScheduledEmi;

  /// No description provided for @scheduledInstallment.
  ///
  /// In en, this message translates to:
  /// **'Scheduled installment'**
  String get scheduledInstallment;

  /// No description provided for @fullInstallmentHelp.
  ///
  /// In en, this message translates to:
  /// **'This records the full scheduled installment. To change future installments, use Edit scheduled EMI. Partial repayments are not supported in this flow.'**
  String get fullInstallmentHelp;

  /// No description provided for @emiEditHelp.
  ///
  /// In en, this message translates to:
  /// **'Change future unpaid installments only. Paid history, original principal, interest rate and account balances stay unchanged. Future interest is recalculated using the existing monthly method.'**
  String get emiEditHelp;

  /// No description provided for @futureInstallments.
  ///
  /// In en, this message translates to:
  /// **'Future installments'**
  String get futureInstallments;

  /// No description provided for @remainingPayable.
  ///
  /// In en, this message translates to:
  /// **'Projected remaining payable'**
  String get remainingPayable;

  /// No description provided for @scheduleChangedError.
  ///
  /// In en, this message translates to:
  /// **'The loan may have changed. Close and reopen this editor before trying again. No payment was posted.'**
  String get scheduleChangedError;

  /// No description provided for @backupWriteError.
  ///
  /// In en, this message translates to:
  /// **'Unable to write and verify the backup. Choose a writable location with enough free space, then try again.'**
  String get backupWriteError;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get fieldRequired;

  /// No description provided for @loanRateValidation.
  ///
  /// In en, this message translates to:
  /// **'Enter an annual rate from 0% to 1,000%.'**
  String get loanRateValidation;

  /// No description provided for @loanTermValidation.
  ///
  /// In en, this message translates to:
  /// **'Enter a term from 1 to 600 months.'**
  String get loanTermValidation;

  /// No description provided for @loanDayValidation.
  ///
  /// In en, this message translates to:
  /// **'Enter a due day from 1 to 31.'**
  String get loanDayValidation;

  /// No description provided for @loanCustomValidation.
  ///
  /// In en, this message translates to:
  /// **'Enter an EMI that covers monthly interest and repays the loan within 600 months.'**
  String get loanCustomValidation;

  /// No description provided for @loanAccountRequired.
  ///
  /// In en, this message translates to:
  /// **'Add a bank, cash or wallet account in Accounts before creating or paying a loan.'**
  String get loanAccountRequired;

  /// No description provided for @loanStartDate.
  ///
  /// In en, this message translates to:
  /// **'Loan start date'**
  String get loanStartDate;

  /// No description provided for @finalInstallment.
  ///
  /// In en, this message translates to:
  /// **'Final installment'**
  String get finalInstallment;

  /// No description provided for @security.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get security;

  /// No description provided for @dataManagement.
  ///
  /// In en, this message translates to:
  /// **'Data management'**
  String get dataManagement;

  /// No description provided for @destructiveActions.
  ///
  /// In en, this message translates to:
  /// **'Destructive actions'**
  String get destructiveActions;

  /// No description provided for @profilePhotoError.
  ///
  /// In en, this message translates to:
  /// **'Choose a readable image smaller than 8 MB.'**
  String get profilePhotoError;

  /// No description provided for @profileEmailError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address, or leave it empty.'**
  String get profileEmailError;

  /// No description provided for @profileLocalHelp.
  ///
  /// In en, this message translates to:
  /// **'Your profile stays on this device and in backups you export. No registration or internet is needed.'**
  String get profileLocalHelp;

  /// No description provided for @restoreRecoveryCopy.
  ///
  /// In en, this message translates to:
  /// **'Restore protected recovery copy'**
  String get restoreRecoveryCopy;

  /// No description provided for @recoveryCopyHelp.
  ///
  /// In en, this message translates to:
  /// **'Before each restore, Paisaro saves an encrypted copy in private app storage. It stays on this device and is removed when app data is cleared or the app is uninstalled.'**
  String get recoveryCopyHelp;

  /// No description provided for @lockStorageError.
  ///
  /// In en, this message translates to:
  /// **'Secure credentials are unavailable. Your data remains locked. Try again.'**
  String get lockStorageError;

  /// No description provided for @lockThrottled.
  ///
  /// In en, this message translates to:
  /// **'Too many incorrect attempts. Wait before trying again.'**
  String get lockThrottled;

  /// No description provided for @bioUnavailableHelp.
  ///
  /// In en, this message translates to:
  /// **'Biometrics were cancelled, unavailable or not enrolled. You can use your PIN.'**
  String get bioUnavailableHelp;

  /// No description provided for @lockThirtySeconds.
  ///
  /// In en, this message translates to:
  /// **'After 30 seconds'**
  String get lockThirtySeconds;

  /// No description provided for @backupIntegrityError.
  ///
  /// In en, this message translates to:
  /// **'Backup integrity check failed. Select an undamaged backup.'**
  String get backupIntegrityError;

  /// No description provided for @backupIncomplete.
  ///
  /// In en, this message translates to:
  /// **'The backup is empty or incomplete. Export it again.'**
  String get backupIncomplete;

  /// No description provided for @backupAccessError.
  ///
  /// In en, this message translates to:
  /// **'Unable to read or verify this document. Try Downloads or select the file again.'**
  String get backupAccessError;

  /// No description provided for @backupRestoreSafe.
  ///
  /// In en, this message translates to:
  /// **'Restoration failed. Current data remains safe.'**
  String get backupRestoreSafe;

  /// No description provided for @backupSensitive.
  ///
  /// In en, this message translates to:
  /// **'Backups contain sensitive financial information. Use a password and keep it safe; Paisaro cannot recover it.'**
  String get backupSensitive;

  /// No description provided for @backupRecoveryError.
  ///
  /// In en, this message translates to:
  /// **'Unable to create the protected recovery copy. Restoration was not started.'**
  String get backupRecoveryError;

  /// No description provided for @backupLegacyWarning.
  ///
  /// In en, this message translates to:
  /// **'Legacy backup: no checksum was included. Data will be validated before restoration.'**
  String get backupLegacyWarning;

  /// No description provided for @currencyUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This file contains unsupported non-INR records. No data was converted or replaced.'**
  String get currencyUnsupported;

  /// No description provided for @automaticEmi.
  ///
  /// In en, this message translates to:
  /// **'Automatic EMI'**
  String get automaticEmi;

  /// No description provided for @customEmi.
  ///
  /// In en, this message translates to:
  /// **'Custom EMI'**
  String get customEmi;

  /// No description provided for @actualPayment.
  ///
  /// In en, this message translates to:
  /// **'Actual payment amount'**
  String get actualPayment;

  /// No description provided for @principalPrepayment.
  ///
  /// In en, this message translates to:
  /// **'Principal prepayment'**
  String get principalPrepayment;

  /// No description provided for @settleLoan.
  ///
  /// In en, this message translates to:
  /// **'Settle loan'**
  String get settleLoan;

  /// No description provided for @loanAllocationHelp.
  ///
  /// In en, this message translates to:
  /// **'Regular payments clear scheduled interest first, then principal. Extra principal reduces future interest. A principal prepayment does not clear an unpaid interest amount.'**
  String get loanAllocationHelp;

  /// No description provided for @customEmiHelp.
  ///
  /// In en, this message translates to:
  /// **'Custom EMI changes the remaining duration and final installment, not the original principal or rate.'**
  String get customEmiHelp;

  /// No description provided for @loanPaymentError.
  ///
  /// In en, this message translates to:
  /// **'Check the payment amount, account and remaining balance. Duplicate or excess payments are not saved.'**
  String get loanPaymentError;

  /// No description provided for @localProfile.
  ///
  /// In en, this message translates to:
  /// **'Local profile'**
  String get localProfile;

  /// No description provided for @displayName.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get displayName;

  /// No description provided for @emailOptional.
  ///
  /// In en, this message translates to:
  /// **'Email (optional)'**
  String get emailOptional;

  /// No description provided for @profilePhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose profile picture'**
  String get profilePhoto;

  /// No description provided for @netBalance.
  ///
  /// In en, this message translates to:
  /// **'Net Balance'**
  String get netBalance;

  /// No description provided for @filteredNetHelp.
  ///
  /// In en, this message translates to:
  /// **'Filtered income minus expense. Transfers are not income or expense.'**
  String get filteredNetHelp;

  /// No description provided for @invalidAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount range with up to two decimal places.'**
  String get invalidAmount;

  /// No description provided for @welcomeDescription.
  ///
  /// In en, this message translates to:
  /// **'Your smart companion for effortless daily expense and budget tracking.'**
  String get welcomeDescription;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get getStarted;

  /// No description provided for @balanceHistory.
  ///
  /// In en, this message translates to:
  /// **'Balance history'**
  String get balanceHistory;

  /// No description provided for @sharedBankBalance.
  ///
  /// In en, this message translates to:
  /// **'Shared bank balance'**
  String get sharedBankBalance;

  /// No description provided for @newestFirst.
  ///
  /// In en, this message translates to:
  /// **'Date: newest first'**
  String get newestFirst;

  /// No description provided for @oldestFirst.
  ///
  /// In en, this message translates to:
  /// **'Date: oldest first'**
  String get oldestFirst;

  /// No description provided for @highestFirst.
  ///
  /// In en, this message translates to:
  /// **'Amount: highest first'**
  String get highestFirst;

  /// No description provided for @lowestFirst.
  ///
  /// In en, this message translates to:
  /// **'Amount: lowest first'**
  String get lowestFirst;

  /// No description provided for @transactionName.
  ///
  /// In en, this message translates to:
  /// **'Transaction name'**
  String get transactionName;

  /// No description provided for @minimumAmount.
  ///
  /// In en, this message translates to:
  /// **'Minimum amount'**
  String get minimumAmount;

  /// No description provided for @maximumAmount.
  ///
  /// In en, this message translates to:
  /// **'Maximum amount'**
  String get maximumAmount;

  /// No description provided for @applyFilters.
  ///
  /// In en, this message translates to:
  /// **'Apply Filters'**
  String get applyFilters;

  /// No description provided for @resetFilters.
  ///
  /// In en, this message translates to:
  /// **'Reset Filters'**
  String get resetFilters;

  /// No description provided for @matchingTransactions.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 transaction} other{{count} transactions}}'**
  String matchingTransactions(int count);

  /// No description provided for @linkBank.
  ///
  /// In en, this message translates to:
  /// **'Balance account'**
  String get linkBank;

  /// No description provided for @independent.
  ///
  /// In en, this message translates to:
  /// **'Independent balance'**
  String get independent;

  /// No description provided for @spendingOverview.
  ///
  /// In en, this message translates to:
  /// **'Spending overview'**
  String get spendingOverview;

  /// No description provided for @noSpending.
  ///
  /// In en, this message translates to:
  /// **'No expenses this month'**
  String get noSpending;

  /// No description provided for @savingsIcon.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get savingsIcon;

  /// No description provided for @emerald.
  ///
  /// In en, this message translates to:
  /// **'Emerald'**
  String get emerald;

  /// No description provided for @blue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get blue;

  /// No description provided for @berry.
  ///
  /// In en, this message translates to:
  /// **'Berry'**
  String get berry;

  /// No description provided for @ochre.
  ///
  /// In en, this message translates to:
  /// **'Ochre'**
  String get ochre;

  /// No description provided for @violet.
  ///
  /// In en, this message translates to:
  /// **'Violet'**
  String get violet;

  /// No description provided for @labels.
  ///
  /// In en, this message translates to:
  /// **'Labels'**
  String get labels;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// No description provided for @groupName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get groupName;

  /// No description provided for @addLabel.
  ///
  /// In en, this message translates to:
  /// **'Add label'**
  String get addLabel;

  /// No description provided for @addCategory.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get addCategory;

  /// No description provided for @daily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get daily;

  /// No description provided for @weekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get weekly;

  /// No description provided for @monthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get monthly;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @netCash.
  ///
  /// In en, this message translates to:
  /// **'Net cash flow'**
  String get netCash;

  /// No description provided for @creditCard.
  ///
  /// In en, this message translates to:
  /// **'Credit card'**
  String get creditCard;

  /// No description provided for @creditLimit.
  ///
  /// In en, this message translates to:
  /// **'Credit limit'**
  String get creditLimit;

  /// No description provided for @cycleDay.
  ///
  /// In en, this message translates to:
  /// **'Statement day (1–31)'**
  String get cycleDay;

  /// No description provided for @dueDay.
  ///
  /// In en, this message translates to:
  /// **'Due day (1–31)'**
  String get dueDay;

  /// No description provided for @outstanding.
  ///
  /// In en, this message translates to:
  /// **'Outstanding balance'**
  String get outstanding;

  /// No description provided for @cardCredit.
  ///
  /// In en, this message translates to:
  /// **'Credit balance'**
  String get cardCredit;

  /// No description provided for @availableCredit.
  ///
  /// In en, this message translates to:
  /// **'Available credit'**
  String get availableCredit;

  /// No description provided for @utilization.
  ///
  /// In en, this message translates to:
  /// **'Utilization'**
  String get utilization;

  /// No description provided for @payBill.
  ///
  /// In en, this message translates to:
  /// **'Record bill payment'**
  String get payBill;

  /// No description provided for @paymentHistory.
  ///
  /// In en, this message translates to:
  /// **'Payment history'**
  String get paymentHistory;

  /// No description provided for @overLimit.
  ///
  /// In en, this message translates to:
  /// **'Over limit'**
  String get overLimit;

  /// No description provided for @budgets.
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get budgets;

  /// No description provided for @budgetLimit.
  ///
  /// In en, this message translates to:
  /// **'Monthly limit'**
  String get budgetLimit;

  /// No description provided for @repeatMonthly.
  ///
  /// In en, this message translates to:
  /// **'Repeat monthly'**
  String get repeatMonthly;

  /// No description provided for @remaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get remaining;

  /// No description provided for @dailyAllowance.
  ///
  /// In en, this message translates to:
  /// **'Daily allowance'**
  String get dailyAllowance;

  /// No description provided for @daysLeft.
  ///
  /// In en, this message translates to:
  /// **'Days remaining'**
  String get daysLeft;

  /// No description provided for @nearLimit.
  ///
  /// In en, this message translates to:
  /// **'Near limit'**
  String get nearLimit;

  /// No description provided for @overBudget.
  ///
  /// In en, this message translates to:
  /// **'Over budget'**
  String get overBudget;

  /// No description provided for @normal.
  ///
  /// In en, this message translates to:
  /// **'On track'**
  String get normal;

  /// No description provided for @emptyBudgets.
  ///
  /// In en, this message translates to:
  /// **'No budgets for this month'**
  String get emptyBudgets;

  /// No description provided for @allocated.
  ///
  /// In en, this message translates to:
  /// **'Total allocated'**
  String get allocated;

  /// No description provided for @ious.
  ///
  /// In en, this message translates to:
  /// **'Lending & IOUs'**
  String get ious;

  /// No description provided for @lent.
  ///
  /// In en, this message translates to:
  /// **'Money lent'**
  String get lent;

  /// No description provided for @borrowed.
  ///
  /// In en, this message translates to:
  /// **'Money borrowed'**
  String get borrowed;

  /// No description provided for @person.
  ///
  /// In en, this message translates to:
  /// **'Person'**
  String get person;

  /// No description provided for @repayment.
  ///
  /// In en, this message translates to:
  /// **'Repayment'**
  String get repayment;

  /// No description provided for @dueDate.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get dueDate;

  /// No description provided for @settled.
  ///
  /// In en, this message translates to:
  /// **'Settled'**
  String get settled;

  /// No description provided for @overdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get overdue;

  /// No description provided for @pending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pending;

  /// No description provided for @emptyIous.
  ///
  /// In en, this message translates to:
  /// **'No lending records yet'**
  String get emptyIous;

  /// No description provided for @principal.
  ///
  /// In en, this message translates to:
  /// **'Principal'**
  String get principal;

  /// No description provided for @loans.
  ///
  /// In en, this message translates to:
  /// **'EMI & loans'**
  String get loans;

  /// No description provided for @addLoan.
  ///
  /// In en, this message translates to:
  /// **'Add loan'**
  String get addLoan;

  /// No description provided for @lender.
  ///
  /// In en, this message translates to:
  /// **'Lender'**
  String get lender;

  /// No description provided for @rate.
  ///
  /// In en, this message translates to:
  /// **'Annual interest (%)'**
  String get rate;

  /// No description provided for @tenure.
  ///
  /// In en, this message translates to:
  /// **'Term in months'**
  String get tenure;

  /// No description provided for @existing.
  ///
  /// In en, this message translates to:
  /// **'Already received the loan'**
  String get existing;

  /// No description provided for @interest.
  ///
  /// In en, this message translates to:
  /// **'Interest'**
  String get interest;

  /// No description provided for @installments.
  ///
  /// In en, this message translates to:
  /// **'Installments'**
  String get installments;

  /// No description provided for @payEmi.
  ///
  /// In en, this message translates to:
  /// **'Record installment'**
  String get payEmi;

  /// No description provided for @loanProceeds.
  ///
  /// In en, this message translates to:
  /// **'Loan disbursement'**
  String get loanProceeds;

  /// No description provided for @nextDue.
  ///
  /// In en, this message translates to:
  /// **'Next due'**
  String get nextDue;

  /// No description provided for @emptyLoans.
  ///
  /// In en, this message translates to:
  /// **'No loans recorded'**
  String get emptyLoans;

  /// No description provided for @emi.
  ///
  /// In en, this message translates to:
  /// **'EMI principal'**
  String get emi;

  /// No description provided for @reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No records for this period'**
  String get noResults;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get notifications;

  /// No description provided for @backup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backup;

  /// No description provided for @reviewAlert.
  ///
  /// In en, this message translates to:
  /// **'Open Paisaro to review your reminder.'**
  String get reviewAlert;

  /// No description provided for @permissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are disabled in Android settings.'**
  String get permissionDenied;

  /// No description provided for @unread.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get unread;

  /// No description provided for @read.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get read;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @allAccounts.
  ///
  /// In en, this message translates to:
  /// **'All accounts'**
  String get allAccounts;

  /// No description provided for @accountCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 account} other{{count} accounts}}'**
  String accountCount(int count);

  /// No description provided for @accountPageLabel.
  ///
  /// In en, this message translates to:
  /// **'{name}, {page} of {count}'**
  String accountPageLabel(String name, int page, int count);

  /// No description provided for @noTransactionsToday.
  ///
  /// In en, this message translates to:
  /// **'No transactions today'**
  String get noTransactionsToday;

  /// No description provided for @restoreRefreshFailed.
  ///
  /// In en, this message translates to:
  /// **'Data was restored, but the screen could not refresh. Reopen the app to reload your records.'**
  String get restoreRefreshFailed;

  /// No description provided for @accountRequiredHelp.
  ///
  /// In en, this message translates to:
  /// **'Add an account to record where money comes from or goes. You can explore the app without one.'**
  String get accountRequiredHelp;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @thisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get thisWeek;

  /// No description provided for @lastMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get lastMonth;

  /// No description provided for @period.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get period;

  /// No description provided for @addAccount.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get addAccount;

  /// No description provided for @transaction.
  ///
  /// In en, this message translates to:
  /// **'Transaction'**
  String get transaction;

  /// No description provided for @accountType.
  ///
  /// In en, this message translates to:
  /// **'Account type'**
  String get accountType;

  /// No description provided for @bank.
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get bank;

  /// No description provided for @cash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get cash;

  /// No description provided for @wallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get wallet;

  /// No description provided for @debitCard.
  ///
  /// In en, this message translates to:
  /// **'Debit card'**
  String get debitCard;

  /// No description provided for @type.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get type;

  /// No description provided for @expense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get expense;

  /// No description provided for @income.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get income;

  /// No description provided for @transfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get transfer;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @destination.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get destination;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @accountName.
  ///
  /// In en, this message translates to:
  /// **'Account name'**
  String get accountName;

  /// No description provided for @noteOptional.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get noteOptional;

  /// No description provided for @openingBalance.
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get openingBalance;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @checkTheAmountAndSelectionsAccountNamesMustBeUnique.
  ///
  /// In en, this message translates to:
  /// **'Check the amount and selections. Account names must be unique.'**
  String get checkTheAmountAndSelectionsAccountNamesMustBeUnique;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @transactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get transactions;

  /// No description provided for @accounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get accounts;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @welcomeToPaisaro.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Paisaro'**
  String get welcomeToPaisaro;

  /// No description provided for @manageYourMoneyOfflineYourRecordsStayOnThisDeviceKeepAnExternalBackupBeforeUninstalling.
  ///
  /// In en, this message translates to:
  /// **'Manage your money offline. Your records stay on this device. Keep an external backup before uninstalling.'**
  String
  get manageYourMoneyOfflineYourRecordsStayOnThisDeviceKeepAnExternalBackupBeforeUninstalling;

  /// No description provided for @createFirstAccount.
  ///
  /// In en, this message translates to:
  /// **'Create first account'**
  String get createFirstAccount;

  /// No description provided for @totalBalance.
  ///
  /// In en, this message translates to:
  /// **'Total balance'**
  String get totalBalance;

  /// No description provided for @toggleAmounts.
  ///
  /// In en, this message translates to:
  /// **'Toggle amounts'**
  String get toggleAmounts;

  /// No description provided for @showAmounts.
  ///
  /// In en, this message translates to:
  /// **'Show amounts'**
  String get showAmounts;

  /// No description provided for @hideAmounts.
  ///
  /// In en, this message translates to:
  /// **'Hide amounts'**
  String get hideAmounts;

  /// No description provided for @thisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get thisMonth;

  /// No description provided for @recentTransactions.
  ///
  /// In en, this message translates to:
  /// **'Recent transactions'**
  String get recentTransactions;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAll;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @noTransactionsYetTapToRecordYourFirstOne.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet. Tap + to record your first one.'**
  String get noTransactionsYetTapToRecordYourFirstOne;

  /// No description provided for @addTransaction.
  ///
  /// In en, this message translates to:
  /// **'Add transaction'**
  String get addTransaction;

  /// No description provided for @brand.
  ///
  /// In en, this message translates to:
  /// **'Paisaro'**
  String get brand;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @hindi.
  ///
  /// In en, this message translates to:
  /// **'हिन्दी'**
  String get hindi;

  /// No description provided for @upi.
  ///
  /// In en, this message translates to:
  /// **'UPI'**
  String get upi;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @duplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get duplicate;

  /// No description provided for @deletePrompt.
  ///
  /// In en, this message translates to:
  /// **'Delete this record?'**
  String get deletePrompt;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @dateRange.
  ///
  /// In en, this message translates to:
  /// **'Date range'**
  String get dateRange;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @archive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get restore;

  /// No description provided for @included.
  ///
  /// In en, this message translates to:
  /// **'Include in total balance'**
  String get included;

  /// No description provided for @useDefault.
  ///
  /// In en, this message translates to:
  /// **'Default account'**
  String get useDefault;

  /// No description provided for @noMatches.
  ///
  /// In en, this message translates to:
  /// **'No matching transactions'**
  String get noMatches;

  /// No description provided for @failed.
  ///
  /// In en, this message translates to:
  /// **'Unable to save this change. Check the record and try again.'**
  String get failed;

  /// No description provided for @loadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your data'**
  String get loadFailedTitle;

  /// No description provided for @loadFailedHelp.
  ///
  /// In en, this message translates to:
  /// **'Your ledger is safe on this device. Try again, and if it keeps happening, restart the app.'**
  String get loadFailedHelp;

  /// No description provided for @schemaTooNewTitle.
  ///
  /// In en, this message translates to:
  /// **'Update Paisaro to open this ledger'**
  String get schemaTooNewTitle;

  /// No description provided for @schemaTooNewHelp.
  ///
  /// In en, this message translates to:
  /// **'This data was saved by a newer version of the app. Your ledger is safe; update Paisaro and try again.'**
  String get schemaTooNewHelp;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'Account history'**
  String get history;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @archived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archived;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @category0.
  ///
  /// In en, this message translates to:
  /// **'Food & Dining'**
  String get category0;

  /// No description provided for @category1.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get category1;

  /// No description provided for @category2.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get category2;

  /// No description provided for @category3.
  ///
  /// In en, this message translates to:
  /// **'Groceries'**
  String get category3;

  /// No description provided for @category4.
  ///
  /// In en, this message translates to:
  /// **'Rent'**
  String get category4;

  /// No description provided for @category5.
  ///
  /// In en, this message translates to:
  /// **'Bills & Utilities'**
  String get category5;

  /// No description provided for @category6.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get category6;

  /// No description provided for @category7.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get category7;

  /// No description provided for @category8.
  ///
  /// In en, this message translates to:
  /// **'Entertainment'**
  String get category8;

  /// No description provided for @category9.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get category9;

  /// No description provided for @category10.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions'**
  String get category10;

  /// No description provided for @category11.
  ///
  /// In en, this message translates to:
  /// **'Loan Interest'**
  String get category11;

  /// No description provided for @category12.
  ///
  /// In en, this message translates to:
  /// **'Other Expenses'**
  String get category12;

  /// No description provided for @category13.
  ///
  /// In en, this message translates to:
  /// **'Salary'**
  String get category13;

  /// No description provided for @category14.
  ///
  /// In en, this message translates to:
  /// **'Freelancing'**
  String get category14;

  /// No description provided for @category15.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get category15;

  /// No description provided for @category16.
  ///
  /// In en, this message translates to:
  /// **'Allowance'**
  String get category16;

  /// No description provided for @category17.
  ///
  /// In en, this message translates to:
  /// **'Gifts'**
  String get category17;

  /// No description provided for @category18.
  ///
  /// In en, this message translates to:
  /// **'Interest'**
  String get category18;

  /// No description provided for @category19.
  ///
  /// In en, this message translates to:
  /// **'Other Income'**
  String get category19;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @appearanceAndLanguage.
  ///
  /// In en, this message translates to:
  /// **'Appearance & language'**
  String get appearanceAndLanguage;

  /// No description provided for @securityAndData.
  ///
  /// In en, this message translates to:
  /// **'Security & data'**
  String get securityAndData;

  /// No description provided for @legal.
  ///
  /// In en, this message translates to:
  /// **'Legal'**
  String get legal;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @termsConditions.
  ///
  /// In en, this message translates to:
  /// **'Terms & conditions'**
  String get termsConditions;

  /// No description provided for @aboutPaisaro.
  ///
  /// In en, this message translates to:
  /// **'About Paisaro'**
  String get aboutPaisaro;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @licenses.
  ///
  /// In en, this message translates to:
  /// **'Licenses'**
  String get licenses;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Your Money. Your Control.'**
  String get tagline;

  /// No description provided for @aboutBody.
  ///
  /// In en, this message translates to:
  /// **'Paisaro is a fully offline personal finance manager for everyday money. Track accounts, income, expenses, transfers, budgets, lending, EMIs and labels. Every amount is stored as integer paise and formatted in Indian rupees. English and Hindi are built in.'**
  String get aboutBody;

  /// No description provided for @privacyBody.
  ///
  /// In en, this message translates to:
  /// **'Paisaro stores your financial records and profile on this device. The Android release has no internet permission, cloud sync or analytics. Reminders run locally. The optional app lock protects access to the screen. It does not encrypt the SQLite database.\n\nBefore restoring data, Paisaro can create a private encrypted recovery copy. Exported backups are encrypted only when you choose a password. CSV files and unprotected backups are readable by anyone with access to them. Erasing the app data or uninstalling does not remove external exports.\n\nhttps://paisaro-website.vercel.app/\npaisaro.support@gmail.com'**
  String get privacyBody;

  /// No description provided for @csvTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Split this CSV into smaller files with the same headers. Use up to 16 MB, 100,000 rows, 128 columns and 1 million cells per file.'**
  String get csvTooLarge;

  /// No description provided for @csvEncodingError.
  ///
  /// In en, this message translates to:
  /// **'Save the file as CSV UTF-8 and try again.'**
  String get csvEncodingError;

  /// No description provided for @backupTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Choose a Paisaro backup up to 64 MB.'**
  String get backupTooLarge;

  /// No description provided for @termsBody.
  ///
  /// In en, this message translates to:
  /// **'Paisaro is a personal record-keeping tool. It does not connect to banks, move money or provide financial advice. You are responsible for the accuracy of what you enter and for keeping your own backups. Amounts and calculations are provided as recorded, without warranty. The app lock restricts access to the interface but does not encrypt the database. Use the app lawfully and keep your device secure.'**
  String get termsBody;

  /// No description provided for @defaultAccount.
  ///
  /// In en, this message translates to:
  /// **'Default account'**
  String get defaultAccount;

  /// No description provided for @backupRestore.
  ///
  /// In en, this message translates to:
  /// **'Backup & restore'**
  String get backupRestore;

  /// No description provided for @exportBackup.
  ///
  /// In en, this message translates to:
  /// **'Export backup'**
  String get exportBackup;

  /// No description provided for @restoreBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get restoreBackup;

  /// No description provided for @protectWithPassword.
  ///
  /// In en, this message translates to:
  /// **'Protect with password'**
  String get protectWithPassword;

  /// No description provided for @backupPassword.
  ///
  /// In en, this message translates to:
  /// **'Backup password'**
  String get backupPassword;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Use at least 6 characters'**
  String get passwordRequired;

  /// No description provided for @passwordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordMismatch;

  /// No description provided for @saveBackup.
  ///
  /// In en, this message translates to:
  /// **'Save backup'**
  String get saveBackup;

  /// No description provided for @backupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved'**
  String get backupSaved;

  /// No description provided for @backupFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the backup'**
  String get backupFailed;

  /// No description provided for @saveSafetyCopy.
  ///
  /// In en, this message translates to:
  /// **'Save a safety copy first'**
  String get saveSafetyCopy;

  /// No description provided for @restorePreview.
  ///
  /// In en, this message translates to:
  /// **'Restore preview'**
  String get restorePreview;

  /// No description provided for @backupDate.
  ///
  /// In en, this message translates to:
  /// **'Backup date'**
  String get backupDate;

  /// No description provided for @records.
  ///
  /// In en, this message translates to:
  /// **'Records'**
  String get records;

  /// No description provided for @databaseSchema.
  ///
  /// In en, this message translates to:
  /// **'Database schema'**
  String get databaseSchema;

  /// No description provided for @netLedger.
  ///
  /// In en, this message translates to:
  /// **'Net ledger'**
  String get netLedger;

  /// No description provided for @restoreWarning.
  ///
  /// In en, this message translates to:
  /// **'This replaces all current data on this device.'**
  String get restoreWarning;

  /// No description provided for @restoreSuccess.
  ///
  /// In en, this message translates to:
  /// **'Backup restored'**
  String get restoreSuccess;

  /// No description provided for @invalidBackup.
  ///
  /// In en, this message translates to:
  /// **'This file is not a valid Paisaro backup'**
  String get invalidBackup;

  /// No description provided for @unsupportedVersion.
  ///
  /// In en, this message translates to:
  /// **'This backup was made by an unsupported version'**
  String get unsupportedVersion;

  /// No description provided for @wrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Incorrect password'**
  String get wrongPassword;

  /// No description provided for @enterBackupPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter backup password'**
  String get enterBackupPassword;

  /// No description provided for @unlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get unlock;

  /// No description provided for @lastBackup.
  ///
  /// In en, this message translates to:
  /// **'Last successful backup'**
  String get lastBackup;

  /// No description provided for @never.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get never;

  /// No description provided for @chooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose file'**
  String get chooseFile;

  /// No description provided for @restoreNow.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreNow;

  /// No description provided for @csvImportExport.
  ///
  /// In en, this message translates to:
  /// **'CSV import & export'**
  String get csvImportExport;

  /// No description provided for @exportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get exportCsv;

  /// No description provided for @importCsv.
  ///
  /// In en, this message translates to:
  /// **'Import CSV'**
  String get importCsv;

  /// No description provided for @csvExported.
  ///
  /// In en, this message translates to:
  /// **'CSV exported'**
  String get csvExported;

  /// No description provided for @csvFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read or write that CSV file'**
  String get csvFailed;

  /// No description provided for @noRows.
  ///
  /// In en, this message translates to:
  /// **'This file has no data rows'**
  String get noRows;

  /// No description provided for @columnMapping.
  ///
  /// In en, this message translates to:
  /// **'Column mapping'**
  String get columnMapping;

  /// No description provided for @columnMappingRequired.
  ///
  /// In en, this message translates to:
  /// **'Map date, amount and account columns to continue'**
  String get columnMappingRequired;

  /// No description provided for @dateColumn.
  ///
  /// In en, this message translates to:
  /// **'Date column'**
  String get dateColumn;

  /// No description provided for @timeColumn.
  ///
  /// In en, this message translates to:
  /// **'Time column'**
  String get timeColumn;

  /// No description provided for @typeColumn.
  ///
  /// In en, this message translates to:
  /// **'Type column'**
  String get typeColumn;

  /// No description provided for @amountColumn.
  ///
  /// In en, this message translates to:
  /// **'Amount column'**
  String get amountColumn;

  /// No description provided for @accountColumn.
  ///
  /// In en, this message translates to:
  /// **'Account column'**
  String get accountColumn;

  /// No description provided for @destinationColumn.
  ///
  /// In en, this message translates to:
  /// **'Destination column'**
  String get destinationColumn;

  /// No description provided for @categoryColumn.
  ///
  /// In en, this message translates to:
  /// **'Category column'**
  String get categoryColumn;

  /// No description provided for @labelsColumn.
  ///
  /// In en, this message translates to:
  /// **'Labels column'**
  String get labelsColumn;

  /// No description provided for @noteColumn.
  ///
  /// In en, this message translates to:
  /// **'Note column'**
  String get noteColumn;

  /// No description provided for @ignore.
  ///
  /// In en, this message translates to:
  /// **'Ignore'**
  String get ignore;

  /// No description provided for @rowsTotal.
  ///
  /// In en, this message translates to:
  /// **'Rows'**
  String get rowsTotal;

  /// No description provided for @validRows.
  ///
  /// In en, this message translates to:
  /// **'Valid rows'**
  String get validRows;

  /// No description provided for @duplicateRows.
  ///
  /// In en, this message translates to:
  /// **'Duplicate rows'**
  String get duplicateRows;

  /// No description provided for @invalidRows.
  ///
  /// In en, this message translates to:
  /// **'Invalid rows'**
  String get invalidRows;

  /// No description provided for @importConfirm.
  ///
  /// In en, this message translates to:
  /// **'Import the valid rows now?'**
  String get importConfirm;

  /// No description provided for @applyImport.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get applyImport;

  /// No description provided for @importSummary.
  ///
  /// In en, this message translates to:
  /// **'Imported'**
  String get importSummary;

  /// No description provided for @duplicatesSkipped.
  ///
  /// In en, this message translates to:
  /// **'duplicates skipped'**
  String get duplicatesSkipped;

  /// No description provided for @invalidRow.
  ///
  /// In en, this message translates to:
  /// **'Invalid row'**
  String get invalidRow;

  /// No description provided for @csvDate.
  ///
  /// In en, this message translates to:
  /// **'Check the date format'**
  String get csvDate;

  /// No description provided for @csvAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive amount with up to two decimals'**
  String get csvAmount;

  /// No description provided for @csvType.
  ///
  /// In en, this message translates to:
  /// **'Type must be income, expense or transfer'**
  String get csvType;

  /// No description provided for @csvAccount.
  ///
  /// In en, this message translates to:
  /// **'Account not found'**
  String get csvAccount;

  /// No description provided for @csvArchived.
  ///
  /// In en, this message translates to:
  /// **'Account is archived'**
  String get csvArchived;

  /// No description provided for @csvDestination.
  ///
  /// In en, this message translates to:
  /// **'Destination account not found'**
  String get csvDestination;

  /// No description provided for @csvSameLedger.
  ///
  /// In en, this message translates to:
  /// **'Source and destination share a ledger'**
  String get csvSameLedger;

  /// No description provided for @csvCategory.
  ///
  /// In en, this message translates to:
  /// **'Category not found for this type'**
  String get csvCategory;

  /// No description provided for @dataHealth.
  ///
  /// In en, this message translates to:
  /// **'Data health'**
  String get dataHealth;

  /// No description provided for @healthIssues.
  ///
  /// In en, this message translates to:
  /// **'Potential issues'**
  String get healthIssues;

  /// No description provided for @noHealthIssues.
  ///
  /// In en, this message translates to:
  /// **'No problems found. Your records look consistent.'**
  String get noHealthIssues;

  /// No description provided for @noAutomaticChanges.
  ///
  /// In en, this message translates to:
  /// **'Paisaro never changes or deletes records from this screen.'**
  String get noAutomaticChanges;

  /// No description provided for @rerun.
  ///
  /// In en, this message translates to:
  /// **'Run again'**
  String get rerun;

  /// No description provided for @healthInvalidAmount.
  ///
  /// In en, this message translates to:
  /// **'Events with zero or negative amounts'**
  String get healthInvalidAmount;

  /// No description provided for @healthInvalidAmountHint.
  ///
  /// In en, this message translates to:
  /// **'Every amount must be stored as a positive number of paise.'**
  String get healthInvalidAmountHint;

  /// No description provided for @healthUnknownKind.
  ///
  /// In en, this message translates to:
  /// **'Unrecognised event types'**
  String get healthUnknownKind;

  /// No description provided for @healthUnknownKindHint.
  ///
  /// In en, this message translates to:
  /// **'These records do not match a known transaction type.'**
  String get healthUnknownKindHint;

  /// No description provided for @healthMissingEntries.
  ///
  /// In en, this message translates to:
  /// **'Events without ledger entries'**
  String get healthMissingEntries;

  /// No description provided for @healthMissingEntriesHint.
  ///
  /// In en, this message translates to:
  /// **'An event should always create at least one account entry.'**
  String get healthMissingEntriesHint;

  /// No description provided for @healthBrokenTransfer.
  ///
  /// In en, this message translates to:
  /// **'Broken transfers'**
  String get healthBrokenTransfer;

  /// No description provided for @healthBrokenTransferHint.
  ///
  /// In en, this message translates to:
  /// **'A transfer needs two different ledgers and both sides.'**
  String get healthBrokenTransferHint;

  /// No description provided for @healthCategoryKind.
  ///
  /// In en, this message translates to:
  /// **'Category type mismatch'**
  String get healthCategoryKind;

  /// No description provided for @healthCategoryKindHint.
  ///
  /// In en, this message translates to:
  /// **'Income and expense events should use a category of the same type.'**
  String get healthCategoryKindHint;

  /// No description provided for @healthDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Possible duplicates'**
  String get healthDuplicate;

  /// No description provided for @healthDuplicateHint.
  ///
  /// In en, this message translates to:
  /// **'Same type, amount, account, note and day. Review each pair before acting.'**
  String get healthDuplicateHint;

  /// No description provided for @healthIouBalance.
  ///
  /// In en, this message translates to:
  /// **'Lending balances out of range'**
  String get healthIouBalance;

  /// No description provided for @healthIouBalanceHint.
  ///
  /// In en, this message translates to:
  /// **'A remaining lending balance must be between zero and the principal.'**
  String get healthIouBalanceHint;

  /// No description provided for @healthLoanSchedule.
  ///
  /// In en, this message translates to:
  /// **'Loan schedule does not reconcile'**
  String get healthLoanSchedule;

  /// No description provided for @healthLoanScheduleHint.
  ///
  /// In en, this message translates to:
  /// **'Installment principal should add up to the original loan amount.'**
  String get healthLoanScheduleHint;

  /// No description provided for @healthInstallmentCount.
  ///
  /// In en, this message translates to:
  /// **'Installment count mismatch'**
  String get healthInstallmentCount;

  /// No description provided for @healthInstallmentCountHint.
  ///
  /// In en, this message translates to:
  /// **'The number of installments should match the loan term.'**
  String get healthInstallmentCountHint;

  /// No description provided for @healthBadBankLink.
  ///
  /// In en, this message translates to:
  /// **'Unsafe bank links'**
  String get healthBadBankLink;

  /// No description provided for @healthBadBankLinkHint.
  ///
  /// In en, this message translates to:
  /// **'Linked instruments must point at an active bank account.'**
  String get healthBadBankLinkHint;

  /// No description provided for @healthOrphanEntry.
  ///
  /// In en, this message translates to:
  /// **'Orphan ledger entries'**
  String get healthOrphanEntry;

  /// No description provided for @healthOrphanEntryHint.
  ///
  /// In en, this message translates to:
  /// **'Every entry should belong to an event and an account.'**
  String get healthOrphanEntryHint;

  /// No description provided for @healthForeignKey.
  ///
  /// In en, this message translates to:
  /// **'Broken references'**
  String get healthForeignKey;

  /// No description provided for @healthForeignKeyHint.
  ///
  /// In en, this message translates to:
  /// **'A record points at another record that no longer exists.'**
  String get healthForeignKeyHint;

  /// No description provided for @appLock.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get appLock;

  /// No description provided for @lockDoesNotEncrypt.
  ///
  /// In en, this message translates to:
  /// **'App lock hides the app. It does not encrypt the database.'**
  String get lockDoesNotEncrypt;

  /// No description provided for @setPin.
  ///
  /// In en, this message translates to:
  /// **'Set PIN'**
  String get setPin;

  /// No description provided for @changePin.
  ///
  /// In en, this message translates to:
  /// **'Change PIN'**
  String get changePin;

  /// No description provided for @confirmPin.
  ///
  /// In en, this message translates to:
  /// **'Confirm PIN'**
  String get confirmPin;

  /// No description provided for @pin.
  ///
  /// In en, this message translates to:
  /// **'PIN'**
  String get pin;

  /// No description provided for @pinInvalid.
  ///
  /// In en, this message translates to:
  /// **'PIN must be 4 to 6 digits'**
  String get pinInvalid;

  /// No description provided for @pinMismatch.
  ///
  /// In en, this message translates to:
  /// **'PINs do not match'**
  String get pinMismatch;

  /// No description provided for @biometrics.
  ///
  /// In en, this message translates to:
  /// **'Biometric unlock'**
  String get biometrics;

  /// No description provided for @biometricsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Biometrics are not available on this device'**
  String get biometricsUnavailable;

  /// No description provided for @lockAfter.
  ///
  /// In en, this message translates to:
  /// **'Lock after'**
  String get lockAfter;

  /// No description provided for @immediately.
  ///
  /// In en, this message translates to:
  /// **'Immediately'**
  String get immediately;

  /// No description provided for @minutes.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get minutes;

  /// No description provided for @lockNow.
  ///
  /// In en, this message translates to:
  /// **'Lock now'**
  String get lockNow;

  /// No description provided for @paisaroLocked.
  ///
  /// In en, this message translates to:
  /// **'Paisaro is locked'**
  String get paisaroLocked;

  /// No description provided for @enterPin.
  ///
  /// In en, this message translates to:
  /// **'Enter your PIN'**
  String get enterPin;

  /// No description provided for @incorrectPin.
  ///
  /// In en, this message translates to:
  /// **'Incorrect PIN'**
  String get incorrectPin;

  /// No description provided for @useBiometrics.
  ///
  /// In en, this message translates to:
  /// **'Use biometrics'**
  String get useBiometrics;

  /// No description provided for @eraseAllData.
  ///
  /// In en, this message translates to:
  /// **'Erase all data'**
  String get eraseAllData;

  /// No description provided for @eraseWarning.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes all accounts, transactions and settings on this device. Export a backup first.'**
  String get eraseWarning;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @typeToConfirm.
  ///
  /// In en, this message translates to:
  /// **'Type the phrase below to confirm'**
  String get typeToConfirm;

  /// No description provided for @erasePhrase.
  ///
  /// In en, this message translates to:
  /// **'ERASE'**
  String get erasePhrase;

  /// No description provided for @eraseMismatch.
  ///
  /// In en, this message translates to:
  /// **'The phrase does not match'**
  String get eraseMismatch;

  /// No description provided for @erased.
  ///
  /// In en, this message translates to:
  /// **'All data erased'**
  String get erased;

  /// No description provided for @eraseFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not erase all data'**
  String get eraseFailed;

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get markAllRead;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @onboardingOffline.
  ///
  /// In en, this message translates to:
  /// **'Works fully offline'**
  String get onboardingOffline;

  /// No description provided for @onboardingPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Your records stay on this device'**
  String get onboardingPrivacy;

  /// No description provided for @onboardingBackup.
  ///
  /// In en, this message translates to:
  /// **'Keep a backup before uninstalling'**
  String get onboardingBackup;

  /// No description provided for @repaymentDeleted.
  ///
  /// In en, this message translates to:
  /// **'Repayment reversed'**
  String get repaymentDeleted;

  /// No description provided for @reverseRepayment.
  ///
  /// In en, this message translates to:
  /// **'Reverse this repayment?'**
  String get reverseRepayment;

  /// No description provided for @settleInFull.
  ///
  /// In en, this message translates to:
  /// **'Settle in full'**
  String get settleInFull;

  /// No description provided for @totalToReceive.
  ///
  /// In en, this message translates to:
  /// **'Total to receive'**
  String get totalToReceive;

  /// No description provided for @totalToPay.
  ///
  /// In en, this message translates to:
  /// **'Total to pay'**
  String get totalToPay;

  /// No description provided for @emiCalculator.
  ///
  /// In en, this message translates to:
  /// **'EMI calculator'**
  String get emiCalculator;

  /// No description provided for @calculate.
  ///
  /// In en, this message translates to:
  /// **'Calculate'**
  String get calculate;

  /// No description provided for @monthlyEmi.
  ///
  /// In en, this message translates to:
  /// **'Monthly EMI'**
  String get monthlyEmi;

  /// No description provided for @totalInterest.
  ///
  /// In en, this message translates to:
  /// **'Total interest'**
  String get totalInterest;

  /// No description provided for @totalPayment.
  ///
  /// In en, this message translates to:
  /// **'Total repayment'**
  String get totalPayment;

  /// No description provided for @overview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get overview;

  /// No description provided for @availableBalance.
  ///
  /// In en, this message translates to:
  /// **'Available balance'**
  String get availableBalance;

  /// No description provided for @manageAccount.
  ///
  /// In en, this message translates to:
  /// **'Manage account'**
  String get manageAccount;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @planning.
  ///
  /// In en, this message translates to:
  /// **'Planning'**
  String get planning;

  /// No description provided for @insights.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get insights;

  /// No description provided for @dataAndBackup.
  ///
  /// In en, this message translates to:
  /// **'Data and backup'**
  String get dataAndBackup;

  /// No description provided for @settingsAndPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Settings and privacy'**
  String get settingsAndPrivacy;

  /// No description provided for @noAccountsYet.
  ///
  /// In en, this message translates to:
  /// **'No accounts yet'**
  String get noAccountsYet;

  /// No description provided for @swipeAccounts.
  ///
  /// In en, this message translates to:
  /// **'Swipe to switch accounts'**
  String get swipeAccounts;

  /// No description provided for @totalSpent.
  ///
  /// In en, this message translates to:
  /// **'Total spent'**
  String get totalSpent;

  /// No description provided for @deleteTransaction.
  ///
  /// In en, this message translates to:
  /// **'Delete transaction'**
  String get deleteTransaction;

  /// No description provided for @accountHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No transactions for this account yet'**
  String get accountHistoryEmpty;

  /// No description provided for @previousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get previousMonth;

  /// No description provided for @nextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// No description provided for @noSpendingYet.
  ///
  /// In en, this message translates to:
  /// **'No spending recorded'**
  String get noSpendingYet;

  /// No description provided for @addAnExpenseToSeeTheBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Add an expense to see where your money goes.'**
  String get addAnExpenseToSeeTheBreakdown;

  /// No description provided for @addBudget.
  ///
  /// In en, this message translates to:
  /// **'Add budget'**
  String get addBudget;

  /// No description provided for @time.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get time;

  /// No description provided for @saveExpense.
  ///
  /// In en, this message translates to:
  /// **'Save expense'**
  String get saveExpense;

  /// No description provided for @saveIncome.
  ///
  /// In en, this message translates to:
  /// **'Save income'**
  String get saveIncome;

  /// No description provided for @saveTransfer.
  ///
  /// In en, this message translates to:
  /// **'Save transfer'**
  String get saveTransfer;

  /// No description provided for @enterValidAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter at least ₹0.01, using up to two decimal places.'**
  String get enterValidAmount;

  /// No description provided for @chooseAccount.
  ///
  /// In en, this message translates to:
  /// **'Choose an account.'**
  String get chooseAccount;

  /// No description provided for @chooseCategory.
  ///
  /// In en, this message translates to:
  /// **'Choose a category.'**
  String get chooseCategory;

  /// No description provided for @chooseDifferentAccount.
  ///
  /// In en, this message translates to:
  /// **'Choose a different destination ledger.'**
  String get chooseDifferentAccount;

  /// No description provided for @transactionActions.
  ///
  /// In en, this message translates to:
  /// **'Transaction actions'**
  String get transactionActions;

  /// No description provided for @navigation.
  ///
  /// In en, this message translates to:
  /// **'Navigation'**
  String get navigation;

  /// No description provided for @opaqueNavigation.
  ///
  /// In en, this message translates to:
  /// **'Opaque navigation'**
  String get opaqueNavigation;

  /// No description provided for @opaqueNavigationHelp.
  ///
  /// In en, this message translates to:
  /// **'Turn off glass blur for simpler visuals and lower graphics cost.'**
  String get opaqueNavigationHelp;

  /// No description provided for @budgetEmptyHelp.
  ///
  /// In en, this message translates to:
  /// **'Set a monthly category limit to track your remaining allowance.'**
  String get budgetEmptyHelp;

  /// No description provided for @reminderPreferences.
  ///
  /// In en, this message translates to:
  /// **'Reminder preferences'**
  String get reminderPreferences;

  /// No description provided for @reminderHistory.
  ///
  /// In en, this message translates to:
  /// **'Reminder history'**
  String get reminderHistory;

  /// No description provided for @noReminders.
  ///
  /// In en, this message translates to:
  /// **'No active reminders'**
  String get noReminders;

  /// No description provided for @lendingEmptyHelp.
  ///
  /// In en, this message translates to:
  /// **'Record money lent or borrowed, then track repayments here.'**
  String get lendingEmptyHelp;

  /// No description provided for @loanEmptyHelp.
  ///
  /// In en, this message translates to:
  /// **'Add a loan to track principal, interest and upcoming installments.'**
  String get loanEmptyHelp;

  /// No description provided for @savingsAccount.
  ///
  /// In en, this message translates to:
  /// **'Savings account'**
  String get savingsAccount;

  /// No description provided for @accountHolder.
  ///
  /// In en, this message translates to:
  /// **'Account holder name'**
  String get accountHolder;

  /// No description provided for @holderNotSet.
  ///
  /// In en, this message translates to:
  /// **'Holder not added'**
  String get holderNotSet;

  /// No description provided for @numberNotSet.
  ///
  /// In en, this message translates to:
  /// **'No number added'**
  String get numberNotSet;

  /// No description provided for @lastFourDigits.
  ///
  /// In en, this message translates to:
  /// **'Last four digits (optional)'**
  String get lastFourDigits;

  /// No description provided for @lastFourHelp.
  ///
  /// In en, this message translates to:
  /// **'Store only the final four digits, never the full account or card number.'**
  String get lastFourHelp;

  /// No description provided for @currency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currency;

  /// No description provided for @inrOnly.
  ///
  /// In en, this message translates to:
  /// **'INR only. No exchange rates or currency conversion.'**
  String get inrOnly;

  /// No description provided for @accountIcon.
  ///
  /// In en, this message translates to:
  /// **'Account icon'**
  String get accountIcon;

  /// No description provided for @primaryColor.
  ///
  /// In en, this message translates to:
  /// **'Primary color'**
  String get primaryColor;

  /// No description provided for @accentColor.
  ///
  /// In en, this message translates to:
  /// **'Accent color'**
  String get accentColor;

  /// No description provided for @excludeBalance.
  ///
  /// In en, this message translates to:
  /// **'Exclude from total balance'**
  String get excludeBalance;

  /// No description provided for @linkedExcluded.
  ///
  /// In en, this message translates to:
  /// **'Linked instruments and credit limits are not counted as cash.'**
  String get linkedExcluded;

  /// No description provided for @saveAccount.
  ///
  /// In en, this message translates to:
  /// **'Save Account'**
  String get saveAccount;

  /// No description provided for @editAccount.
  ///
  /// In en, this message translates to:
  /// **'Edit account details'**
  String get editAccount;

  /// No description provided for @accountFormError.
  ///
  /// In en, this message translates to:
  /// **'Check the name, amount and last four digits. Account names must be unique.'**
  String get accountFormError;

  /// No description provided for @accountLedgerLocked.
  ///
  /// In en, this message translates to:
  /// **'Account type and linked bank cannot be changed.'**
  String get accountLedgerLocked;

  /// No description provided for @correctBalance.
  ///
  /// In en, this message translates to:
  /// **'Correct current balance'**
  String get correctBalance;

  /// No description provided for @correctBalanceHelp.
  ///
  /// In en, this message translates to:
  /// **'Leave blank to keep the current balance. A correction is recorded separately from income and expenses.'**
  String get correctBalanceHelp;

  /// No description provided for @balanceAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Balance correction'**
  String get balanceAdjustment;

  /// No description provided for @archiveAccount.
  ///
  /// In en, this message translates to:
  /// **'Archive account?'**
  String get archiveAccount;

  /// No description provided for @reactivateAccount.
  ///
  /// In en, this message translates to:
  /// **'Reactivate account?'**
  String get reactivateAccount;

  /// No description provided for @archiveAccountHelp.
  ///
  /// In en, this message translates to:
  /// **'Records are kept. Archived accounts are excluded from the home balance and new transactions.'**
  String get archiveAccountHelp;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @deleteRecordHelp.
  ///
  /// In en, this message translates to:
  /// **'Only the selected record will be deleted. This action cannot be undone.'**
  String get deleteRecordHelp;

  /// No description provided for @bankAndCards.
  ///
  /// In en, this message translates to:
  /// **'Bank accounts & cards'**
  String get bankAndCards;

  /// No description provided for @otherAccounts.
  ///
  /// In en, this message translates to:
  /// **'Other accounts'**
  String get otherAccounts;

  /// No description provided for @activeAccounts.
  ///
  /// In en, this message translates to:
  /// **'Active accounts'**
  String get activeAccounts;

  /// No description provided for @includeArchivedAccounts.
  ///
  /// In en, this message translates to:
  /// **'Include archived accounts'**
  String get includeArchivedAccounts;

  /// No description provided for @searchTransactions.
  ///
  /// In en, this message translates to:
  /// **'Search transactions'**
  String get searchTransactions;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @customDateRange.
  ///
  /// In en, this message translates to:
  /// **'Custom date range'**
  String get customDateRange;

  /// No description provided for @expenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get expenses;

  /// No description provided for @periodTrend.
  ///
  /// In en, this message translates to:
  /// **'Actual income or expense by date; empty dates are zero'**
  String get periodTrend;

  /// No description provided for @noTransactionsInPeriod.
  ///
  /// In en, this message translates to:
  /// **'No transactions in this period'**
  String get noTransactionsInPeriod;

  /// No description provided for @editLabel.
  ///
  /// In en, this message translates to:
  /// **'Edit label'**
  String get editLabel;

  /// No description provided for @labelSingular.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get labelSingular;

  /// No description provided for @transactionSingular.
  ///
  /// In en, this message translates to:
  /// **'Transaction'**
  String get transactionSingular;

  /// No description provided for @labelDetails.
  ///
  /// In en, this message translates to:
  /// **'Label details'**
  String get labelDetails;

  /// No description provided for @labelInfo.
  ///
  /// In en, this message translates to:
  /// **'About labels'**
  String get labelInfo;

  /// No description provided for @labelInfoHelp.
  ///
  /// In en, this message translates to:
  /// **'Use labels to group transactions across accounts and categories. A transaction can have up to five labels. Each label shows its own totals; do not add label totals together when transactions share labels.'**
  String get labelInfoHelp;

  /// No description provided for @labelNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter a unique label name.'**
  String get labelNameError;

  /// No description provided for @listView.
  ///
  /// In en, this message translates to:
  /// **'List view'**
  String get listView;

  /// No description provided for @gridView.
  ///
  /// In en, this message translates to:
  /// **'Grid view'**
  String get gridView;

  /// No description provided for @overall.
  ///
  /// In en, this message translates to:
  /// **'Overall'**
  String get overall;

  /// No description provided for @yearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get yearly;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @noLabelsYet.
  ///
  /// In en, this message translates to:
  /// **'No labels yet'**
  String get noLabelsYet;

  /// No description provided for @deleteLabel.
  ///
  /// In en, this message translates to:
  /// **'Delete label?'**
  String get deleteLabel;

  /// No description provided for @deleteLabelHelp.
  ///
  /// In en, this message translates to:
  /// **'This removes the label from all transactions. Your transactions, balances and other labels are kept.'**
  String get deleteLabelHelp;

  /// No description provided for @noLabelTransactions.
  ///
  /// In en, this message translates to:
  /// **'No transactions in this period'**
  String get noLabelTransactions;

  /// No description provided for @labelAddHelp.
  ///
  /// In en, this message translates to:
  /// **'Tap + to record a transaction with this label already selected.'**
  String get labelAddHelp;

  /// No description provided for @labelNetHelp.
  ///
  /// In en, this message translates to:
  /// **'Income − expenses. Transfers and principal excluded.'**
  String get labelNetHelp;

  /// No description provided for @labelGroupingHelp.
  ///
  /// In en, this message translates to:
  /// **'Group the loaded history by day, week, month or year. Load more reveals older records.'**
  String get labelGroupingHelp;

  /// No description provided for @categoryArchiveHelp.
  ///
  /// In en, this message translates to:
  /// **'Categories used by records or budgets will be archived to preserve their history.'**
  String get categoryArchiveHelp;

  /// No description provided for @groupImage.
  ///
  /// In en, this message translates to:
  /// **'Choose icon image'**
  String get groupImage;

  /// No description provided for @groupNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter a unique name of up to 80 characters.'**
  String get groupNameError;

  /// No description provided for @customColour.
  ///
  /// In en, this message translates to:
  /// **'Custom colour'**
  String get customColour;

  /// No description provided for @colourHue.
  ///
  /// In en, this message translates to:
  /// **'Hue'**
  String get colourHue;

  /// No description provided for @colourSaturation.
  ///
  /// In en, this message translates to:
  /// **'Saturation'**
  String get colourSaturation;

  /// No description provided for @colourBrightness.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get colourBrightness;

  /// No description provided for @glassColour.
  ///
  /// In en, this message translates to:
  /// **'Glass colour'**
  String get glassColour;

  /// No description provided for @glassPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get glassPreview;

  /// No description provided for @rubyBlack.
  ///
  /// In en, this message translates to:
  /// **'Ruby Black'**
  String get rubyBlack;

  /// No description provided for @cobaltBlue.
  ///
  /// In en, this message translates to:
  /// **'Cobalt Blue'**
  String get cobaltBlue;

  /// No description provided for @applyAppearance.
  ///
  /// In en, this message translates to:
  /// **'Apply appearance'**
  String get applyAppearance;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @decimal.
  ///
  /// In en, this message translates to:
  /// **'Decimal point'**
  String get decimal;

  /// No description provided for @addNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get addNote;

  /// No description provided for @amountInInr.
  ///
  /// In en, this message translates to:
  /// **'Amount in INR'**
  String get amountInInr;

  /// No description provided for @fromAccount.
  ///
  /// In en, this message translates to:
  /// **'Paid from'**
  String get fromAccount;

  /// No description provided for @toAccount.
  ///
  /// In en, this message translates to:
  /// **'To account'**
  String get toAccount;

  /// No description provided for @cashFlow.
  ///
  /// In en, this message translates to:
  /// **'Cash flow'**
  String get cashFlow;

  /// No description provided for @transactionDetails.
  ///
  /// In en, this message translates to:
  /// **'Transaction details'**
  String get transactionDetails;

  /// No description provided for @editTransaction.
  ///
  /// In en, this message translates to:
  /// **'Edit transaction'**
  String get editTransaction;

  /// No description provided for @loanAmount.
  ///
  /// In en, this message translates to:
  /// **'Loan amount'**
  String get loanAmount;

  /// No description provided for @annualRate.
  ///
  /// In en, this message translates to:
  /// **'Annual rate'**
  String get annualRate;

  /// No description provided for @monthsShort.
  ///
  /// In en, this message translates to:
  /// **'months'**
  String get monthsShort;

  /// No description provided for @loanDetails.
  ///
  /// In en, this message translates to:
  /// **'Loan details'**
  String get loanDetails;

  /// No description provided for @repaymentSplit.
  ///
  /// In en, this message translates to:
  /// **'Repayment split'**
  String get repaymentSplit;

  /// No description provided for @estimateNote.
  ///
  /// In en, this message translates to:
  /// **'Estimate based on monthly reducing balance.'**
  String get estimateNote;

  /// No description provided for @estimatedEmi.
  ///
  /// In en, this message translates to:
  /// **'Estimated monthly EMI'**
  String get estimatedEmi;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @swapAccounts.
  ///
  /// In en, this message translates to:
  /// **'Swap accounts'**
  String get swapAccounts;

  /// No description provided for @transactionSaved.
  ///
  /// In en, this message translates to:
  /// **'Transaction saved'**
  String get transactionSaved;

  /// No description provided for @recorded.
  ///
  /// In en, this message translates to:
  /// **'recorded'**
  String get recorded;

  /// No description provided for @viewTransaction.
  ///
  /// In en, this message translates to:
  /// **'View transaction'**
  String get viewTransaction;

  /// No description provided for @addAnother.
  ///
  /// In en, this message translates to:
  /// **'Add another'**
  String get addAnother;

  /// No description provided for @backToHome.
  ///
  /// In en, this message translates to:
  /// **'Back to Home'**
  String get backToHome;

  /// No description provided for @chooseDate.
  ///
  /// In en, this message translates to:
  /// **'Choose date'**
  String get chooseDate;

  /// No description provided for @chooseTime.
  ///
  /// In en, this message translates to:
  /// **'Choose time'**
  String get chooseTime;

  /// No description provided for @setTime.
  ///
  /// In en, this message translates to:
  /// **'Set time'**
  String get setTime;

  /// No description provided for @saveNote.
  ///
  /// In en, this message translates to:
  /// **'Save note'**
  String get saveNote;

  /// No description provided for @currentBalance.
  ///
  /// In en, this message translates to:
  /// **'Current balance'**
  String get currentBalance;

  /// No description provided for @balanceAfter.
  ///
  /// In en, this message translates to:
  /// **'Balance after deletion'**
  String get balanceAfter;

  /// No description provided for @hours.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get hours;

  /// No description provided for @loanScheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'EMI schedule'**
  String get loanScheduleTitle;

  /// No description provided for @loanPrincipalLeft.
  ///
  /// In en, this message translates to:
  /// **'Principal left'**
  String get loanPrincipalLeft;

  /// No description provided for @loanOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original loan'**
  String get loanOriginal;

  /// No description provided for @loanManage.
  ///
  /// In en, this message translates to:
  /// **'Manage loan'**
  String get loanManage;

  /// No description provided for @loanPaymentSchedule.
  ///
  /// In en, this message translates to:
  /// **'Payment schedule'**
  String get loanPaymentSchedule;

  /// No description provided for @loanEditFuture.
  ///
  /// In en, this message translates to:
  /// **'Edit future EMIs'**
  String get loanEditFuture;

  /// No description provided for @loanAdjustUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Adjust upcoming payments'**
  String get loanAdjustUpcoming;

  /// No description provided for @loanInstalmentsLeft.
  ///
  /// In en, this message translates to:
  /// **'instalments left'**
  String get loanInstalmentsLeft;

  /// No description provided for @loanRecordedPayments.
  ///
  /// In en, this message translates to:
  /// **'recorded payments'**
  String get loanRecordedPayments;

  /// No description provided for @loanRecordPayment.
  ///
  /// In en, this message translates to:
  /// **'Record payment'**
  String get loanRecordPayment;

  /// No description provided for @loanPaidWord.
  ///
  /// In en, this message translates to:
  /// **'paid'**
  String get loanPaidWord;

  /// No description provided for @loanDueOn.
  ///
  /// In en, this message translates to:
  /// **'Due on the'**
  String get loanDueOn;

  /// No description provided for @loanNextPayment.
  ///
  /// In en, this message translates to:
  /// **'Next payment'**
  String get loanNextPayment;

  /// No description provided for @loanStartedBefore.
  ///
  /// In en, this message translates to:
  /// **'Started before today'**
  String get loanStartedBefore;

  /// No description provided for @loanUseFixed.
  ///
  /// In en, this message translates to:
  /// **'Use a fixed payment amount'**
  String get loanUseFixed;

  /// No description provided for @loanMonthlyInstalment.
  ///
  /// In en, this message translates to:
  /// **'Monthly instalment'**
  String get loanMonthlyInstalment;

  /// No description provided for @loanUseCustom.
  ///
  /// In en, this message translates to:
  /// **'Use custom EMI'**
  String get loanUseCustom;

  /// No description provided for @loanRevisedPlan.
  ///
  /// In en, this message translates to:
  /// **'Revised plan'**
  String get loanRevisedPlan;

  /// No description provided for @loanInterestRate.
  ///
  /// In en, this message translates to:
  /// **'Interest rate'**
  String get loanInterestRate;

  /// No description provided for @loanInstalments.
  ///
  /// In en, this message translates to:
  /// **'Instalments'**
  String get loanInstalments;

  /// No description provided for @loanLastPayment.
  ///
  /// In en, this message translates to:
  /// **'Last payment'**
  String get loanLastPayment;

  /// No description provided for @loanUseThisAmount.
  ///
  /// In en, this message translates to:
  /// **'Use this amount'**
  String get loanUseThisAmount;

  /// No description provided for @loanCurrentEmi.
  ///
  /// In en, this message translates to:
  /// **'Current EMI'**
  String get loanCurrentEmi;

  /// No description provided for @loanNewPayment.
  ///
  /// In en, this message translates to:
  /// **'New payment'**
  String get loanNewPayment;

  /// No description provided for @loanInstalmentAmount.
  ///
  /// In en, this message translates to:
  /// **'Instalment amount'**
  String get loanInstalmentAmount;

  /// No description provided for @loanApplyTo.
  ///
  /// In en, this message translates to:
  /// **'Apply changes to'**
  String get loanApplyTo;

  /// No description provided for @loanThisOnly.
  ///
  /// In en, this message translates to:
  /// **'This instalment only'**
  String get loanThisOnly;

  /// No description provided for @loanAllFuture.
  ///
  /// In en, this message translates to:
  /// **'All future instalments'**
  String get loanAllFuture;

  /// No description provided for @loanUpdatedSchedule.
  ///
  /// In en, this message translates to:
  /// **'Updated schedule'**
  String get loanUpdatedSchedule;

  /// No description provided for @loanNextInstalment.
  ///
  /// In en, this message translates to:
  /// **'Next instalment'**
  String get loanNextInstalment;

  /// No description provided for @loanFollowing.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get loanFollowing;

  /// No description provided for @loanEach.
  ///
  /// In en, this message translates to:
  /// **'each'**
  String get loanEach;

  /// No description provided for @loanFinalPayment.
  ///
  /// In en, this message translates to:
  /// **'Final payment'**
  String get loanFinalPayment;

  /// No description provided for @loanCompletedStay.
  ///
  /// In en, this message translates to:
  /// **'Your {count} completed payments stay unchanged.'**
  String loanCompletedStay(int count);

  /// No description provided for @loanRecordEmi.
  ///
  /// In en, this message translates to:
  /// **'Record EMI'**
  String get loanRecordEmi;

  /// No description provided for @loanScheduledPayment.
  ///
  /// In en, this message translates to:
  /// **'Scheduled payment'**
  String get loanScheduledPayment;

  /// No description provided for @loanPaymentDetails.
  ///
  /// In en, this message translates to:
  /// **'Payment details'**
  String get loanPaymentDetails;

  /// No description provided for @loanPaidFrom.
  ///
  /// In en, this message translates to:
  /// **'Paid from'**
  String get loanPaidFrom;

  /// No description provided for @loanPaymentDate.
  ///
  /// In en, this message translates to:
  /// **'Payment date'**
  String get loanPaymentDate;

  /// No description provided for @loanAvailable.
  ///
  /// In en, this message translates to:
  /// **'available'**
  String get loanAvailable;

  /// No description provided for @loanBalanceAfter.
  ///
  /// In en, this message translates to:
  /// **'Balance after payment'**
  String get loanBalanceAfter;

  /// No description provided for @loanPayTip.
  ///
  /// In en, this message translates to:
  /// **'This records a payment you made outside Paisaro.'**
  String get loanPayTip;

  /// No description provided for @loanEmiRecorded.
  ///
  /// In en, this message translates to:
  /// **'EMI recorded'**
  String get loanEmiRecorded;

  /// No description provided for @loanRemainingLoan.
  ///
  /// In en, this message translates to:
  /// **'Remaining loan'**
  String get loanRemainingLoan;

  /// No description provided for @loanPaymentSummary.
  ///
  /// In en, this message translates to:
  /// **'Payment summary'**
  String get loanPaymentSummary;

  /// No description provided for @loanScheduledDate.
  ///
  /// In en, this message translates to:
  /// **'Scheduled date'**
  String get loanScheduledDate;

  /// No description provided for @loanPrincipalRepaid.
  ///
  /// In en, this message translates to:
  /// **'Principal repaid'**
  String get loanPrincipalRepaid;

  /// No description provided for @loanInterestPaid.
  ///
  /// In en, this message translates to:
  /// **'Interest paid'**
  String get loanInterestPaid;

  /// No description provided for @loanTotalPaid.
  ///
  /// In en, this message translates to:
  /// **'Total paid'**
  String get loanTotalPaid;

  /// No description provided for @loanPaymentsCount.
  ///
  /// In en, this message translates to:
  /// **'payments'**
  String get loanPaymentsCount;

  /// No description provided for @loanComplete.
  ///
  /// In en, this message translates to:
  /// **'complete'**
  String get loanComplete;

  /// No description provided for @loanUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get loanUpcoming;

  /// No description provided for @loanViewSchedule.
  ///
  /// In en, this message translates to:
  /// **'View schedule'**
  String get loanViewSchedule;

  /// No description provided for @loanHistoryTip.
  ///
  /// In en, this message translates to:
  /// **'Only recorded payments appear here. Upcoming payments are listed in the schedule.'**
  String get loanHistoryTip;

  /// No description provided for @loanCustomTip.
  ///
  /// In en, this message translates to:
  /// **'A higher monthly payment shortens the repayment period. Review the last instalment before saving.'**
  String get loanCustomTip;

  /// No description provided for @paidFromAccount.
  ///
  /// In en, this message translates to:
  /// **'Payment account'**
  String get paidFromAccount;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get saving;

  /// No description provided for @labelActivity.
  ///
  /// In en, this message translates to:
  /// **'Label activity'**
  String get labelActivity;

  /// No description provided for @icon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get icon;

  /// No description provided for @myProfile.
  ///
  /// In en, this message translates to:
  /// **'My profile'**
  String get myProfile;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @thisDevice.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get thisDevice;

  /// No description provided for @preferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get preferences;

  /// No description provided for @onLabel.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get onLabel;

  /// No description provided for @newLabel.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get newLabel;

  /// No description provided for @recentAlerts.
  ///
  /// In en, this message translates to:
  /// **'Recent alerts'**
  String get recentAlerts;

  /// No description provided for @earlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get earlier;

  /// No description provided for @backupReminderHelp.
  ///
  /// In en, this message translates to:
  /// **'Save a copy of your ledger'**
  String get backupReminderHelp;

  /// No description provided for @notificationHelp.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications in Android settings to receive reminders.'**
  String get notificationHelp;

  /// No description provided for @privacyTerms.
  ///
  /// In en, this message translates to:
  /// **'Privacy & terms'**
  String get privacyTerms;

  /// No description provided for @localDataPermissions.
  ///
  /// In en, this message translates to:
  /// **'Local data and permissions'**
  String get localDataPermissions;

  /// No description provided for @usingPaisaro.
  ///
  /// In en, this message translates to:
  /// **'Using Paisaro'**
  String get usingPaisaro;

  /// No description provided for @fontsIconsLibraries.
  ///
  /// In en, this message translates to:
  /// **'Fonts, icons and libraries'**
  String get fontsIconsLibraries;

  /// No description provided for @yourDataInPaisaro.
  ///
  /// In en, this message translates to:
  /// **'Your data in Paisaro'**
  String get yourDataInPaisaro;

  /// No description provided for @reviewLocalData.
  ///
  /// In en, this message translates to:
  /// **'Review how local data, device access and backups work.'**
  String get reviewLocalData;

  /// No description provided for @chooseYourLanguage.
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get chooseYourLanguage;

  /// No description provided for @changeLanguageHelp.
  ///
  /// In en, this message translates to:
  /// **'Change the language used in menus and forms.'**
  String get changeLanguageHelp;

  /// No description provided for @saveLanguage.
  ///
  /// In en, this message translates to:
  /// **'Save language'**
  String get saveLanguage;

  /// No description provided for @payFrom.
  ///
  /// In en, this message translates to:
  /// **'Pay from'**
  String get payFrom;

  /// No description provided for @defaultAccountHelp.
  ///
  /// In en, this message translates to:
  /// **'Used first when you add a transaction.'**
  String get defaultAccountHelp;

  /// No description provided for @defaultAccountNote.
  ///
  /// In en, this message translates to:
  /// **'You can choose a different account while recording a transaction.'**
  String get defaultAccountNote;

  /// No description provided for @setDefault.
  ///
  /// In en, this message translates to:
  /// **'Set default'**
  String get setDefault;

  /// No description provided for @balancePrivacy.
  ///
  /// In en, this message translates to:
  /// **'Balance privacy'**
  String get balancePrivacy;

  /// No description provided for @amountsHidden.
  ///
  /// In en, this message translates to:
  /// **'Amounts hidden'**
  String get amountsHidden;

  /// No description provided for @amountsVisible.
  ///
  /// In en, this message translates to:
  /// **'Amounts visible'**
  String get amountsVisible;

  /// No description provided for @hideBalancesHelp.
  ///
  /// In en, this message translates to:
  /// **'Hide balances and transaction values when someone else can see your screen.'**
  String get hideBalancesHelp;

  /// No description provided for @acrossPaisaro.
  ///
  /// In en, this message translates to:
  /// **'Across Paisaro'**
  String get acrossPaisaro;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
