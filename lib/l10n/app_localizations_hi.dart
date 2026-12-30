// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get greetingMorning => 'सुप्रभात';

  @override
  String get greetingAfternoon => 'नमस्कार';

  @override
  String get greetingEvening => 'शुभ संध्या';

  @override
  String get legacyCurrencyAccountError =>
      'इस खाते में पुरानी, असमर्थित मुद्रा है। इस INR संस्करण में इसे बदलना बंद है; इसकी मुद्रा और राशि नहीं बदली गई है।';

  @override
  String get installmentPaid => 'भुगतान हो गया';

  @override
  String get editScheduledEmi => 'निर्धारित EMI बदलें';

  @override
  String get scheduledInstallment => 'निर्धारित किस्त';

  @override
  String get fullInstallmentHelp =>
      'यह पूरी निर्धारित किस्त दर्ज करता है। आगे की किस्तें बदलने के लिए निर्धारित EMI बदलें चुनें। इस प्रक्रिया में आंशिक भुगतान उपलब्ध नहीं है।';

  @override
  String get emiEditHelp =>
      'केवल आगे की बकाया किस्तें बदलें। पिछला भुगतान, मूल ऋण, ब्याज दर और खाते की शेष राशि नहीं बदलती। आगे का ब्याज मौजूदा मासिक विधि से फिर गणना होता है।';

  @override
  String get futureInstallments => 'आगे की किस्तें';

  @override
  String get remainingPayable => 'अनुमानित शेष भुगतान';

  @override
  String get scheduleChangedError =>
      'ऋण बदल गया हो सकता है। इसे बंद करके फिर खोलें और प्रयास करें। कोई भुगतान दर्ज नहीं हुआ।';

  @override
  String get backupWriteError =>
      'बैकअप लिखना और सत्यापित करना संभव नहीं हुआ। पर्याप्त खाली जगह वाला स्थान चुनें और फिर प्रयास करें।';

  @override
  String get fieldRequired => 'यह जानकारी आवश्यक है।';

  @override
  String get loanRateValidation => '0% से 1,000% तक वार्षिक ब्याज दर लिखें।';

  @override
  String get loanTermValidation => '1 से 600 महीने की अवधि लिखें।';

  @override
  String get loanDayValidation => '1 से 31 तक देय दिन लिखें।';

  @override
  String get loanCustomValidation =>
      'ऐसी EMI लिखें जो मासिक ब्याज चुकाए और ऋण 600 महीने में पूरा करे।';

  @override
  String get loanAccountRequired =>
      'ऋण बनाने या चुकाने से पहले Accounts में बैंक, नकद या वॉलेट खाता जोड़ें।';

  @override
  String get loanStartDate => 'ऋण शुरू होने की तारीख';

  @override
  String get finalInstallment => 'अंतिम किस्त';

  @override
  String get security => 'सुरक्षा';

  @override
  String get dataManagement => 'डेटा प्रबंधन';

  @override
  String get destructiveActions => 'डेटा मिटाने के कार्य';

  @override
  String get profilePhotoError =>
      '8 MB से छोटी, पढ़ी जा सकने वाली तस्वीर चुनें।';

  @override
  String get profileEmailError => 'सही ईमेल पता लिखें या इसे खाली छोड़ें।';

  @override
  String get profileLocalHelp =>
      'प्रोफ़ाइल इसी डिवाइस और आपके निर्यात किए बैकअप में रहती है। पंजीकरण या इंटरनेट की ज़रूरत नहीं है।';

  @override
  String get restoreRecoveryCopy => 'सुरक्षित रिकवरी कॉपी पुनर्स्थापित करें';

  @override
  String get recoveryCopyHelp =>
      'हर पुनर्स्थापना से पहले Paisaro निजी ऐप स्टोरेज में एन्क्रिप्टेड कॉपी रखता है। यह इसी डिवाइस पर रहती है और ऐप डेटा मिटाने या ऐप हटाने पर मिट जाती है।';

  @override
  String get lockStorageError =>
      'सुरक्षित क्रेडेंशियल उपलब्ध नहीं हैं। आपका डेटा लॉक है। फिर प्रयास करें।';

  @override
  String get lockThrottled =>
      'कई गलत प्रयास हुए। फिर प्रयास करने से पहले प्रतीक्षा करें।';

  @override
  String get bioUnavailableHelp =>
      'बायोमेट्रिक रद्द, अनुपलब्ध या पंजीकृत नहीं है। आप अपना PIN इस्तेमाल कर सकते हैं।';

  @override
  String get lockThirtySeconds => '30 सेकंड के बाद';

  @override
  String get backupIntegrityError =>
      'बैकअप की अखंडता जाँच विफल। सही बैकअप चुनें।';

  @override
  String get backupIncomplete => 'बैकअप खाली या अधूरा है। दोबारा निर्यात करें।';

  @override
  String get backupAccessError =>
      'दस्तावेज़ पढ़ना या सत्यापित करना संभव नहीं। Downloads से या दोबारा फ़ाइल चुनें।';

  @override
  String get backupRestoreSafe => 'पुनर्स्थापना विफल। मौजूदा डेटा सुरक्षित है।';

  @override
  String get backupSensitive =>
      'बैकअप में संवेदनशील वित्तीय जानकारी है। पासवर्ड लगाएँ और सुरक्षित रखें; Paisaro उसे वापस नहीं ला सकता।';

  @override
  String get backupRecoveryError =>
      'सुरक्षित रिकवरी कॉपी नहीं बन सकी। पुनर्स्थापना शुरू नहीं हुई।';

  @override
  String get backupLegacyWarning =>
      'पुराने बैकअप में चेकसम नहीं है। पुनर्स्थापना से पहले डेटा जाँचा जाएगा।';

  @override
  String get currencyUnsupported =>
      'इस फ़ाइल में गैर-INR रिकॉर्ड हैं। डेटा बदला या परिवर्तित नहीं किया गया।';

  @override
  String get automaticEmi => 'स्वचालित EMI';

  @override
  String get customEmi => 'कस्टम EMI';

  @override
  String get actualPayment => 'वास्तविक भुगतान राशि';

  @override
  String get principalPrepayment => 'मूलधन का अग्रिम भुगतान';

  @override
  String get settleLoan => 'ऋण पूरा चुकाएँ';

  @override
  String get loanAllocationHelp =>
      'सामान्य भुगतान पहले निर्धारित ब्याज और फिर मूलधन चुकाता है। अतिरिक्त मूलधन से आगे का ब्याज घटता है। मूलधन का अग्रिम भुगतान बकाया ब्याज नहीं चुकाता।';

  @override
  String get customEmiHelp =>
      'कस्टम EMI से शेष अवधि और अंतिम किस्त बदलती है, मूल ऋण या ब्याज दर नहीं।';

  @override
  String get loanPaymentError =>
      'भुगतान राशि, खाता और बकाया जाँचें। दोहरा या अतिरिक्त भुगतान सहेजा नहीं जाएगा।';

  @override
  String get localProfile => 'स्थानीय प्रोफ़ाइल';

  @override
  String get displayName => 'दिखने वाला नाम';

  @override
  String get emailOptional => 'ईमेल (वैकल्पिक)';

  @override
  String get profilePhoto => 'प्रोफ़ाइल फ़ोटो चुनें';

  @override
  String get netBalance => 'शुद्ध शेष';

  @override
  String get filteredNetHelp =>
      'फ़िल्टर की गई आय में से खर्च घटाकर। ट्रांसफ़र आय या खर्च नहीं हैं।';

  @override
  String get invalidAmount => 'दो दशमलव स्थानों तक सही राशि सीमा दर्ज करें।';

  @override
  String get welcomeDescription =>
      'रोज़मर्रा के खर्च और बजट पर आसानी से नज़र रखने के लिए आपका स्मार्ट साथी।';

  @override
  String get getStarted => 'शुरू करें';

  @override
  String get balanceHistory => 'शेष राशि का इतिहास';

  @override
  String get sharedBankBalance => 'साझा बैंक शेष राशि';

  @override
  String get newestFirst => 'तारीख: नए पहले';

  @override
  String get oldestFirst => 'तारीख: पुराने पहले';

  @override
  String get highestFirst => 'राशि: अधिक पहले';

  @override
  String get lowestFirst => 'राशि: कम पहले';

  @override
  String get transactionName => 'लेनदेन का नाम';

  @override
  String get minimumAmount => 'न्यूनतम राशि';

  @override
  String get maximumAmount => 'अधिकतम राशि';

  @override
  String get applyFilters => 'फ़िल्टर लागू करें';

  @override
  String get resetFilters => 'फ़िल्टर रीसेट करें';

  @override
  String matchingTransactions(int count) {
    return '$count लेनदेन';
  }

  @override
  String get linkBank => 'शेष राशि का खाता';

  @override
  String get independent => 'स्वतंत्र शेष राशि';

  @override
  String get spendingOverview => 'खर्च का विवरण';

  @override
  String get noSpending => 'इस महीने कोई खर्च नहीं है';

  @override
  String get savingsIcon => 'बचत';

  @override
  String get emerald => 'हरा';

  @override
  String get blue => 'नीला';

  @override
  String get berry => 'जामुनी';

  @override
  String get ochre => 'गेरुआ';

  @override
  String get violet => 'बैंगनी';

  @override
  String get labels => 'लेबल';

  @override
  String get categories => 'श्रेणियाँ';

  @override
  String get groupName => 'नाम';

  @override
  String get addLabel => 'लेबल जोड़ें';

  @override
  String get addCategory => 'श्रेणी जोड़ें';

  @override
  String get daily => 'दैनिक';

  @override
  String get weekly => 'साप्ताहिक';

  @override
  String get monthly => 'मासिक';

  @override
  String get previous => 'पिछला';

  @override
  String get next => 'अगला';

  @override
  String get netCash => 'शुद्ध नकदी प्रवाह';

  @override
  String get creditCard => 'क्रेडिट कार्ड';

  @override
  String get creditLimit => 'क्रेडिट सीमा';

  @override
  String get cycleDay => 'विवरण दिवस (1–31)';

  @override
  String get dueDay => 'भुगतान दिवस (1–31)';

  @override
  String get outstanding => 'बकाया राशि';

  @override
  String get cardCredit => 'क्रेडिट शेष';

  @override
  String get availableCredit => 'उपलब्ध क्रेडिट';

  @override
  String get utilization => 'उपयोग';

  @override
  String get payBill => 'बिल भुगतान दर्ज करें';

  @override
  String get paymentHistory => 'भुगतान इतिहास';

  @override
  String get overLimit => 'सीमा पार';

  @override
  String get budgets => 'बजट';

  @override
  String get budgetLimit => 'मासिक सीमा';

  @override
  String get repeatMonthly => 'हर महीने दोहराएँ';

  @override
  String get remaining => 'शेष';

  @override
  String get dailyAllowance => 'दैनिक भत्ता';

  @override
  String get daysLeft => 'शेष दिन';

  @override
  String get nearLimit => 'सीमा के करीब';

  @override
  String get overBudget => 'बजट सीमा पूरी';

  @override
  String get normal => 'सीमा के भीतर';

  @override
  String get emptyBudgets => 'इस महीने के लिए कोई बजट नहीं है';

  @override
  String get allocated => 'कुल आवंटन';

  @override
  String get ious => 'उधार का हिसाब';

  @override
  String get lent => 'दिया हुआ उधार';

  @override
  String get borrowed => 'लिया हुआ उधार';

  @override
  String get person => 'व्यक्ति';

  @override
  String get repayment => 'चुकौती';

  @override
  String get dueDate => 'देय तिथि';

  @override
  String get settled => 'चुकाया गया';

  @override
  String get overdue => 'अतिदेय';

  @override
  String get pending => 'बाकी';

  @override
  String get emptyIous => 'अभी कोई उधार रिकॉर्ड नहीं है';

  @override
  String get principal => 'मूलधन';

  @override
  String get loans => 'ईएमआई और ऋण';

  @override
  String get addLoan => 'ऋण जोड़ें';

  @override
  String get lender => 'ऋणदाता';

  @override
  String get rate => 'वार्षिक ब्याज (%)';

  @override
  String get tenure => 'अवधि (महीने)';

  @override
  String get existing => 'ऋण राशि पहले ही मिल चुकी है';

  @override
  String get interest => 'ब्याज';

  @override
  String get installments => 'किस्तें';

  @override
  String get payEmi => 'किस्त दर्ज करें';

  @override
  String get loanProceeds => 'ऋण वितरण';

  @override
  String get nextDue => 'अगली देय तिथि';

  @override
  String get emptyLoans => 'कोई ऋण दर्ज नहीं है';

  @override
  String get emi => 'ईएमआई मूलधन';

  @override
  String get reports => 'रिपोर्ट';

  @override
  String get noResults => 'इस अवधि के लिए कोई रिकॉर्ड नहीं है';

  @override
  String get notifications => 'अनुस्मारक';

  @override
  String get backup => 'बैकअप';

  @override
  String get reviewAlert => 'अनुस्मारक देखने के लिए पैसारो खोलें।';

  @override
  String get permissionDenied => 'Android सेटिंग्स में सूचनाएँ बंद हैं।';

  @override
  String get unread => 'अपठित';

  @override
  String get read => 'पढ़ा गया';

  @override
  String get today => 'आज';

  @override
  String get allAccounts => 'सभी खाते';

  @override
  String accountCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count खाते',
      one: '1 खाता',
    );
    return '$_temp0';
  }

  @override
  String accountPageLabel(String name, int page, int count) {
    return '$name, $count में से $page';
  }

  @override
  String get noTransactionsToday => 'आज कोई लेन-देन नहीं';

  @override
  String get restoreRefreshFailed =>
      'डेटा बहाल हो गया, लेकिन स्क्रीन रीफ़्रेश नहीं हो सकी। रिकॉर्ड देखने के लिए ऐप फिर से खोलें।';

  @override
  String get accountRequiredHelp =>
      'पैसे कहाँ से आते हैं या कहाँ जाते हैं, यह दर्ज करने के लिए खाता जोड़ें। बिना खाते के भी ऐप देख सकते हैं।';

  @override
  String get yesterday => 'कल';

  @override
  String get thisWeek => 'इस सप्ताह';

  @override
  String get lastMonth => 'पिछला महीना';

  @override
  String get period => 'अवधि';

  @override
  String get addAccount => 'खाता जोड़ें';

  @override
  String get transaction => 'लेनदेन';

  @override
  String get accountType => 'खाता प्रकार';

  @override
  String get bank => 'बैंक';

  @override
  String get cash => 'नकद';

  @override
  String get wallet => 'वॉलेट';

  @override
  String get debitCard => 'डेबिट कार्ड';

  @override
  String get type => 'प्रकार';

  @override
  String get expense => 'खर्च';

  @override
  String get income => 'आय';

  @override
  String get transfer => 'स्थानांतरण';

  @override
  String get account => 'खाता';

  @override
  String get destination => 'गंतव्य';

  @override
  String get category => 'श्रेणी';

  @override
  String get accountName => 'खाते का नाम';

  @override
  String get noteOptional => 'नोट (वैकल्पिक)';

  @override
  String get openingBalance => 'शुरुआती शेष';

  @override
  String get amount => 'राशि';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get checkTheAmountAndSelectionsAccountNamesMustBeUnique =>
      'राशि और चयन जाँचें। खाते का नाम अद्वितीय होना चाहिए।';

  @override
  String get save => 'सहेजें';

  @override
  String get home => 'होम';

  @override
  String get transactions => 'लेनदेन';

  @override
  String get accounts => 'खाते';

  @override
  String get more => 'अधिक';

  @override
  String get language => 'भाषा';

  @override
  String get appearance => 'थीम';

  @override
  String get system => 'सिस्टम';

  @override
  String get light => 'हल्का';

  @override
  String get dark => 'गहरा';

  @override
  String get welcomeToPaisaro => 'पैसारो में आपका स्वागत है';

  @override
  String
  get manageYourMoneyOfflineYourRecordsStayOnThisDeviceKeepAnExternalBackupBeforeUninstalling =>
      'अपने पैसे का हिसाब ऑफ़लाइन रखें। रिकॉर्ड इस डिवाइस पर रहते हैं। ऐप हटाने से पहले बाहरी बैकअप रखें।';

  @override
  String get createFirstAccount => 'पहला खाता बनाएँ';

  @override
  String get totalBalance => 'कुल शेष';

  @override
  String get toggleAmounts => 'राशि दिखाएँ या छिपाएँ';

  @override
  String get showAmounts => 'राशि दिखाएँ';

  @override
  String get hideAmounts => 'राशि छिपाएँ';

  @override
  String get thisMonth => 'इस महीने';

  @override
  String get recentTransactions => 'हाल के लेन-देन';

  @override
  String get viewAll => 'सभी देखें';

  @override
  String get loadMore => 'और देखें';

  @override
  String get noTransactionsYetTapToRecordYourFirstOne =>
      'कोई लेनदेन नहीं है। पहला लेनदेन जोड़ने के लिए + दबाएँ।';

  @override
  String get addTransaction => 'लेनदेन जोड़ें';

  @override
  String get brand => 'पैसारो';

  @override
  String get english => 'English';

  @override
  String get hindi => 'हिन्दी';

  @override
  String get upi => 'यूपीआई';

  @override
  String get edit => 'संपादित करें';

  @override
  String get delete => 'हटाएँ';

  @override
  String get duplicate => 'प्रतिलिपि बनाएँ';

  @override
  String get deletePrompt => 'यह रिकॉर्ड हटाएँ?';

  @override
  String get details => 'विवरण';

  @override
  String get search => 'खोजें';

  @override
  String get filters => 'फ़िल्टर';

  @override
  String get all => 'सभी';

  @override
  String get dateRange => 'तिथि सीमा';

  @override
  String get clear => 'साफ़ करें';

  @override
  String get archive => 'संग्रहित करें';

  @override
  String get restore => 'सक्रिय करें';

  @override
  String get included => 'कुल शेष में शामिल करें';

  @override
  String get useDefault => 'डिफ़ॉल्ट खाता';

  @override
  String get noMatches => 'कोई मेल खाता लेनदेन नहीं';

  @override
  String get failed =>
      'बदलाव सहेजा नहीं जा सका। रिकॉर्ड जाँचें और पुनः प्रयास करें।';

  @override
  String get loadFailedTitle => 'आपका डेटा लोड नहीं हो सका';

  @override
  String get loadFailedHelp =>
      'आपका लेजर इस डिवाइस पर सुरक्षित है। फिर से प्रयास करें, और यदि समस्या बनी रहे तो ऐप पुनः शुरू करें।';

  @override
  String get schemaTooNewTitle => 'यह लेजर खोलने के लिए Paisaro अपडेट करें';

  @override
  String get schemaTooNewHelp =>
      'यह डेटा ऐप के नए संस्करण से सहेजा गया था। आपका लेजर सुरक्षित है; Paisaro अपडेट करके फिर से प्रयास करें।';

  @override
  String get history => 'खाते का इतिहास';

  @override
  String get date => 'तारीख';

  @override
  String get retry => 'पुनः प्रयास करें';

  @override
  String get saved => 'सहेजा गया';

  @override
  String get archived => 'संग्रहित';

  @override
  String get active => 'सक्रिय';

  @override
  String get category0 => 'भोजन';

  @override
  String get category1 => 'परिवहन';

  @override
  String get category2 => 'खरीदारी';

  @override
  String get category3 => 'किराना';

  @override
  String get category4 => 'किराया';

  @override
  String get category5 => 'बिल और सेवाएँ';

  @override
  String get category6 => 'शिक्षा';

  @override
  String get category7 => 'स्वास्थ्य';

  @override
  String get category8 => 'मनोरंजन';

  @override
  String get category9 => 'यात्रा';

  @override
  String get category10 => 'सदस्यताएँ';

  @override
  String get category11 => 'ऋण ब्याज';

  @override
  String get category12 => 'अन्य खर्च';

  @override
  String get category13 => 'वेतन';

  @override
  String get category14 => 'फ्रीलांसिंग';

  @override
  String get category15 => 'व्यवसाय';

  @override
  String get category16 => 'भत्ता';

  @override
  String get category17 => 'उपहार';

  @override
  String get category18 => 'ब्याज';

  @override
  String get category19 => 'अन्य आय';

  @override
  String get settings => 'सेटिंग्स';

  @override
  String get appearanceAndLanguage => 'रूप और भाषा';

  @override
  String get securityAndData => 'सुरक्षा और डेटा';

  @override
  String get legal => 'कानूनी';

  @override
  String get privacyPolicy => 'गोपनीयता नीति';

  @override
  String get termsConditions => 'नियम और शर्तें';

  @override
  String get aboutPaisaro => 'Paisaro के बारे में';

  @override
  String get version => 'संस्करण';

  @override
  String get licenses => 'लाइसेंस';

  @override
  String get tagline => 'आपका पैसा। आपका नियंत्रण।';

  @override
  String get aboutBody =>
      'Paisaro रोज़ के पैसे के लिए पूरी तरह ऑफ़लाइन व्यक्तिगत वित्त प्रबंधक है। खाते, आय, व्यय, स्थानांतरण, बजट, उधार, EMI और लेबल ट्रैक करें। प्रत्येक राशि पूर्णांक पैसे में संग्रहित होती है और भारतीय रुपये में दिखती है। अंग्रेज़ी और हिंदी अंतर्निहित हैं।';

  @override
  String get privacyBody =>
      'Paisaro आपके वित्तीय रिकॉर्ड और प्रोफ़ाइल इसी डिवाइस पर रखता है। Android रिलीज़ में इंटरनेट की अनुमति, क्लाउड सिंक या एनालिटिक्स नहीं हैं। रिमाइंडर इसी डिवाइस पर चलते हैं। ऐप लॉक स्क्रीन तक पहुँच रोकता है। यह SQLite डेटाबेस को एन्क्रिप्ट नहीं करता।\n\nडेटा बहाल करने से पहले ऐप एक निजी एन्क्रिप्टेड रिकवरी कॉपी बना सकता है। निर्यात किया गया बैकअप पासवर्ड चुनने पर ही एन्क्रिप्ट होता है। CSV और बिना पासवर्ड वाले बैकअप को फ़ाइल तक पहुँच रखने वाला कोई भी व्यक्ति पढ़ सकता है। ऐप या उसका डेटा हटाने पर बाहर सेव की गई फ़ाइलें नहीं हटती हैं।\n\nhttps://paisaro-website.vercel.app/\npaisaro.support@gmail.com';

  @override
  String get csvTooLarge =>
      'CSV को समान हेडर वाली छोटी फ़ाइलों में बाँटें। हर फ़ाइल में अधिकतम 16 MB, 1 लाख पंक्तियाँ, 128 कॉलम और 10 लाख सेल रखें।';

  @override
  String get csvEncodingError =>
      'फ़ाइल को CSV UTF-8 में सेव करके फिर कोशिश करें।';

  @override
  String get backupTooLarge => '64 MB तक का Paisaro बैकअप चुनें।';

  @override
  String get termsBody =>
      'Paisaro एक व्यक्तिगत रिकॉर्ड-कीपिंग टूल है। यह बैंकों से नहीं जुड़ता, पैसा नहीं भेजता और वित्तीय सलाह नहीं देता। आप जो दर्ज करते हैं उसकी सटीकता और अपने बैकअप रखने की ज़िम्मेदारी आपकी है। राशियाँ और गणनाएँ दर्ज किए गए रूप में, बिना किसी वारंटी के दी जाती हैं। ऐप लॉक इंटरफ़ेस तक पहुँच सीमित करता है, पर डेटाबेस को एन्क्रिप्ट नहीं करता। ऐप का उपयोग कानूनी रूप से करें और अपना डिवाइस सुरक्षित रखें।';

  @override
  String get defaultAccount => 'डिफ़ॉल्ट खाता';

  @override
  String get backupRestore => 'बैकअप और पुनर्स्थापना';

  @override
  String get exportBackup => 'बैकअप निर्यात करें';

  @override
  String get restoreBackup => 'बैकअप से पुनर्स्थापित करें';

  @override
  String get protectWithPassword => 'पासवर्ड से सुरक्षित करें';

  @override
  String get backupPassword => 'बैकअप पासवर्ड';

  @override
  String get confirmPassword => 'पासवर्ड की पुष्टि करें';

  @override
  String get passwordRequired => 'कम से कम 6 अक्षर उपयोग करें';

  @override
  String get passwordMismatch => 'पासवर्ड मेल नहीं खाते';

  @override
  String get saveBackup => 'बैकअप सहेजें';

  @override
  String get backupSaved => 'बैकअप सहेजा गया';

  @override
  String get backupFailed => 'बैकअप नहीं बनाया जा सका';

  @override
  String get saveSafetyCopy => 'पहले सुरक्षा प्रति सहेजें';

  @override
  String get restorePreview => 'पुनर्स्थापना पूर्वावलोकन';

  @override
  String get backupDate => 'बैकअप तिथि';

  @override
  String get records => 'रिकॉर्ड';

  @override
  String get databaseSchema => 'डेटाबेस स्कीमा';

  @override
  String get netLedger => 'शुद्ध बहीखाता';

  @override
  String get restoreWarning => 'यह इस डिवाइस का सारा मौजूदा डेटा बदल देगा।';

  @override
  String get restoreSuccess => 'बैकअप पुनर्स्थापित हुआ';

  @override
  String get invalidBackup => 'यह फ़ाइल मान्य Paisaro बैकअप नहीं है';

  @override
  String get unsupportedVersion => 'यह बैकअप असमर्थित संस्करण से बनाया गया है';

  @override
  String get wrongPassword => 'गलत पासवर्ड';

  @override
  String get enterBackupPassword => 'बैकअप पासवर्ड दर्ज करें';

  @override
  String get unlock => 'अनलॉक';

  @override
  String get lastBackup => 'अंतिम सफल बैकअप';

  @override
  String get never => 'कभी नहीं';

  @override
  String get chooseFile => 'फ़ाइल चुनें';

  @override
  String get restoreNow => 'पुनर्स्थापित करें';

  @override
  String get csvImportExport => 'CSV आयात और निर्यात';

  @override
  String get exportCsv => 'CSV निर्यात करें';

  @override
  String get importCsv => 'CSV आयात करें';

  @override
  String get csvExported => 'CSV निर्यात हुआ';

  @override
  String get csvFailed => 'वह CSV फ़ाइल पढ़ी या लिखी नहीं जा सकी';

  @override
  String get noRows => 'इस फ़ाइल में कोई डेटा पंक्ति नहीं है';

  @override
  String get columnMapping => 'कॉलम मैपिंग';

  @override
  String get columnMappingRequired =>
      'जारी रखने के लिए दिनांक, राशि और खाता कॉलम मैप करें';

  @override
  String get dateColumn => 'दिनांक कॉलम';

  @override
  String get timeColumn => 'समय कॉलम';

  @override
  String get typeColumn => 'प्रकार कॉलम';

  @override
  String get amountColumn => 'राशि कॉलम';

  @override
  String get accountColumn => 'खाता कॉलम';

  @override
  String get destinationColumn => 'गंतव्य कॉलम';

  @override
  String get categoryColumn => 'श्रेणी कॉलम';

  @override
  String get labelsColumn => 'लेबल कॉलम';

  @override
  String get noteColumn => 'टिप्पणी कॉलम';

  @override
  String get ignore => 'अनदेखा करें';

  @override
  String get rowsTotal => 'पंक्तियाँ';

  @override
  String get validRows => 'मान्य पंक्तियाँ';

  @override
  String get duplicateRows => 'डुप्लिकेट पंक्तियाँ';

  @override
  String get invalidRows => 'अमान्य पंक्तियाँ';

  @override
  String get importConfirm => 'अभी मान्य पंक्तियाँ आयात करें?';

  @override
  String get applyImport => 'आयात करें';

  @override
  String get importSummary => 'आयातित';

  @override
  String get duplicatesSkipped => 'डुप्लिकेट छोड़े गए';

  @override
  String get invalidRow => 'अमान्य पंक्ति';

  @override
  String get csvDate => 'दिनांक प्रारूप जाँचें';

  @override
  String get csvAmount => 'दो दशमलव तक सकारात्मक राशि दर्ज करें';

  @override
  String get csvType => 'प्रकार आय, व्यय या स्थानांतरण होना चाहिए';

  @override
  String get csvAccount => 'खाता नहीं मिला';

  @override
  String get csvArchived => 'खाता संग्रहीत है';

  @override
  String get csvDestination => 'गंतव्य खाता नहीं मिला';

  @override
  String get csvSameLedger => 'स्रोत और गंतव्य एक ही बहीखाता साझा करते हैं';

  @override
  String get csvCategory => 'इस प्रकार के लिए श्रेणी नहीं मिली';

  @override
  String get dataHealth => 'डेटा स्वास्थ्य';

  @override
  String get healthIssues => 'संभावित समस्याएँ';

  @override
  String get noHealthIssues => 'कोई समस्या नहीं मिली। आपके रिकॉर्ड सुसंगत हैं।';

  @override
  String get noAutomaticChanges =>
      'Paisaro इस स्क्रीन से कभी रिकॉर्ड नहीं बदलता या हटाता।';

  @override
  String get rerun => 'फिर से जाँचें';

  @override
  String get healthInvalidAmount => 'शून्य या ऋणात्मक राशि वाले लेन-देन';

  @override
  String get healthInvalidAmountHint =>
      'प्रत्येक राशि सकारात्मक पैसे में संग्रहित होनी चाहिए।';

  @override
  String get healthUnknownKind => 'अज्ञात लेन-देन प्रकार';

  @override
  String get healthUnknownKindHint =>
      'ये रिकॉर्ड किसी ज्ञात लेन-देन प्रकार से मेल नहीं खाते।';

  @override
  String get healthMissingEntries => 'बहीखाता प्रविष्टियों के बिना लेन-देन';

  @override
  String get healthMissingEntriesHint =>
      'प्रत्येक लेन-देन को कम से कम एक खाता प्रविष्टि बनानी चाहिए।';

  @override
  String get healthBrokenTransfer => 'टूटे स्थानांतरण';

  @override
  String get healthBrokenTransferHint =>
      'स्थानांतरण के लिए दो अलग बहीखाते और दोनों पक्ष आवश्यक हैं।';

  @override
  String get healthCategoryKind => 'श्रेणी प्रकार बेमेल';

  @override
  String get healthCategoryKindHint =>
      'आय और व्यय लेन-देन उसी प्रकार की श्रेणी उपयोग करें।';

  @override
  String get healthDuplicate => 'संभावित डुप्लिकेट';

  @override
  String get healthDuplicateHint =>
      'एक ही प्रकार, राशि, खाता, टिप्पणी और दिन। कार्रवाई से पहले प्रत्येक जोड़ी जाँचें।';

  @override
  String get healthIouBalance => 'उधार शेष सीमा से बाहर';

  @override
  String get healthIouBalanceHint =>
      'शेष उधार राशि शून्य और मूलधन के बीच होनी चाहिए।';

  @override
  String get healthLoanSchedule => 'ऋण अनुसूची मेल नहीं खाती';

  @override
  String get healthLoanScheduleHint =>
      'किस्तों का मूलधन मूल ऋण राशि के बराबर होना चाहिए।';

  @override
  String get healthInstallmentCount => 'किस्त संख्या बेमेल';

  @override
  String get healthInstallmentCountHint =>
      'किस्तों की संख्या ऋण अवधि से मेल खानी चाहिए।';

  @override
  String get healthBadBankLink => 'असुरक्षित बैंक लिंक';

  @override
  String get healthBadBankLinkHint =>
      'लिंक किए गए साधन सक्रिय बैंक खाते की ओर इंगित होने चाहिए।';

  @override
  String get healthOrphanEntry => 'अनाथ बहीखाता प्रविष्टियाँ';

  @override
  String get healthOrphanEntryHint =>
      'प्रत्येक प्रविष्टि किसी लेन-देन और खाते की होनी चाहिए।';

  @override
  String get healthForeignKey => 'टूटे संदर्भ';

  @override
  String get healthForeignKeyHint =>
      'कोई रिकॉर्ड ऐसे रिकॉर्ड की ओर इंगित करता है जो अब मौजूद नहीं है।';

  @override
  String get appLock => 'ऐप लॉक';

  @override
  String get lockDoesNotEncrypt =>
      'ऐप लॉक ऐप छुपाता है। यह डेटाबेस को एन्क्रिप्ट नहीं करता।';

  @override
  String get setPin => 'PIN सेट करें';

  @override
  String get changePin => 'PIN बदलें';

  @override
  String get confirmPin => 'PIN की पुष्टि करें';

  @override
  String get pin => 'PIN';

  @override
  String get pinInvalid => 'PIN 4 से 6 अंकों का होना चाहिए';

  @override
  String get pinMismatch => 'PIN मेल नहीं खाते';

  @override
  String get biometrics => 'बायोमेट्रिक अनलॉक';

  @override
  String get biometricsUnavailable => 'इस डिवाइस पर बायोमेट्रिक उपलब्ध नहीं है';

  @override
  String get lockAfter => 'इतने समय बाद लॉक करें';

  @override
  String get immediately => 'तुरंत';

  @override
  String get minutes => 'मिनट';

  @override
  String get lockNow => 'अभी लॉक करें';

  @override
  String get paisaroLocked => 'Paisaro लॉक है';

  @override
  String get enterPin => 'अपना PIN दर्ज करें';

  @override
  String get incorrectPin => 'गलत PIN';

  @override
  String get useBiometrics => 'बायोमेट्रिक्स उपयोग करें';

  @override
  String get eraseAllData => 'सारा डेटा मिटाएँ';

  @override
  String get eraseWarning =>
      'यह इस डिवाइस के सभी खाते, लेन-देन और सेटिंग्स हमेशा के लिए हटा देगा। पहले बैकअप निर्यात करें।';

  @override
  String get continueLabel => 'जारी रखें';

  @override
  String get typeToConfirm => 'पुष्टि के लिए नीचे वाक्यांश लिखें';

  @override
  String get erasePhrase => 'मिटाएँ';

  @override
  String get eraseMismatch => 'वाक्यांश मेल नहीं खाता';

  @override
  String get erased => 'सारा डेटा मिटा दिया गया';

  @override
  String get eraseFailed => 'सारा डेटा नहीं मिटाया जा सका';

  @override
  String get markAllRead => 'सभी को पढ़ा हुआ चिह्नित करें';

  @override
  String get close => 'बंद करें';

  @override
  String get onboardingOffline => 'पूरी तरह ऑफ़लाइन काम करता है';

  @override
  String get onboardingPrivacy => 'आपके रिकॉर्ड इसी डिवाइस पर रहते हैं';

  @override
  String get onboardingBackup => 'अनइंस्टॉल करने से पहले बैकअप रखें';

  @override
  String get repaymentDeleted => 'भुगतान वापस लिया गया';

  @override
  String get reverseRepayment => 'यह भुगतान वापस लें?';

  @override
  String get settleInFull => 'पूरा निपटान करें';

  @override
  String get totalToReceive => 'कुल प्राप्त करना है';

  @override
  String get totalToPay => 'कुल देना है';

  @override
  String get emiCalculator => 'EMI कैलकुलेटर';

  @override
  String get calculate => 'गणना करें';

  @override
  String get monthlyEmi => 'मासिक EMI';

  @override
  String get totalInterest => 'कुल ब्याज';

  @override
  String get totalPayment => 'कुल भुगतान';

  @override
  String get overview => 'अवलोकन';

  @override
  String get availableBalance => 'उपलब्ध शेष';

  @override
  String get manageAccount => 'खाता प्रबंधित करें';

  @override
  String get note => 'नोट';

  @override
  String get planning => 'योजना';

  @override
  String get insights => 'अंतर्दृष्टि';

  @override
  String get dataAndBackup => 'डेटा और बैकअप';

  @override
  String get settingsAndPrivacy => 'सेटिंग्स और गोपनीयता';

  @override
  String get noAccountsYet => 'अभी कोई खाता नहीं';

  @override
  String get swipeAccounts => 'खाते बदलने के लिए स्वाइप करें';

  @override
  String get totalSpent => 'कुल खर्च';

  @override
  String get deleteTransaction => 'लेन-देन हटाएँ';

  @override
  String get accountHistoryEmpty => 'इस खाते के लिए अभी कोई लेन-देन नहीं';

  @override
  String get previousMonth => 'पिछला महीना';

  @override
  String get nextMonth => 'अगला महीना';

  @override
  String get noSpendingYet => 'कोई खर्च दर्ज नहीं';

  @override
  String get addAnExpenseToSeeTheBreakdown =>
      'पैसा कहाँ जा रहा है देखने के लिए एक खर्च जोड़ें।';

  @override
  String get addBudget => 'बजट जोड़ें';

  @override
  String get time => 'समय';

  @override
  String get saveExpense => 'खर्च सहेजें';

  @override
  String get saveIncome => 'आय सहेजें';

  @override
  String get saveTransfer => 'स्थानांतरण सहेजें';

  @override
  String get enterValidAmount => 'दो दशमलव तक कम से कम ₹0.01 दर्ज करें।';

  @override
  String get chooseAccount => 'एक खाता चुनें।';

  @override
  String get chooseCategory => 'एक श्रेणी चुनें।';

  @override
  String get chooseDifferentAccount => 'अलग बहीखाते वाला गंतव्य खाता चुनें।';

  @override
  String get transactionActions => 'लेनदेन के विकल्प';

  @override
  String get navigation => 'नेविगेशन';

  @override
  String get opaqueNavigation => 'अपारदर्शी नेविगेशन';

  @override
  String get opaqueNavigationHelp =>
      'सरल दृश्य और कम ग्राफ़िक्स लागत के लिए ग्लास ब्लर बंद करें।';

  @override
  String get budgetEmptyHelp =>
      'बची हुई राशि जानने के लिए मासिक श्रेणी सीमा तय करें।';

  @override
  String get reminderPreferences => 'अनुस्मारक प्राथमिकताएँ';

  @override
  String get reminderHistory => 'अनुस्मारक इतिहास';

  @override
  String get noReminders => 'कोई सक्रिय अनुस्मारक नहीं';

  @override
  String get lendingEmptyHelp =>
      'दिया या लिया उधार दर्ज करें और यहाँ भुगतान देखें।';

  @override
  String get loanEmptyHelp =>
      'मूलधन, ब्याज और आने वाली किस्तें देखने के लिए ऋण जोड़ें।';

  @override
  String get savingsAccount => 'बचत खाता';

  @override
  String get accountHolder => 'खाताधारक का नाम';

  @override
  String get holderNotSet => 'धारक नहीं जोड़ा गया';

  @override
  String get numberNotSet => 'नंबर नहीं जोड़ा गया';

  @override
  String get lastFourDigits => 'अंतिम चार अंक (वैकल्पिक)';

  @override
  String get lastFourHelp =>
      'केवल अंतिम चार अंक रखें, पूरा खाता या कार्ड नंबर कभी नहीं।';

  @override
  String get currency => 'मुद्रा';

  @override
  String get inrOnly => 'केवल INR। विनिमय दर या मुद्रा परिवर्तन नहीं।';

  @override
  String get accountIcon => 'खाते का आइकन';

  @override
  String get primaryColor => 'मुख्य रंग';

  @override
  String get accentColor => 'एक्सेंट रंग';

  @override
  String get excludeBalance => 'कुल शेष से बाहर रखें';

  @override
  String get linkedExcluded =>
      'लिंक किए साधन और क्रेडिट सीमा नकद में नहीं गिने जाते।';

  @override
  String get saveAccount => 'खाता सहेजें';

  @override
  String get editAccount => 'खाते का विवरण बदलें';

  @override
  String get accountFormError =>
      'नाम, राशि और अंतिम चार अंक जाँचें। खाते के नाम अलग होने चाहिए।';

  @override
  String get accountLedgerLocked =>
      'खाते का प्रकार और जुड़ा बैंक नहीं बदला जा सकता।';

  @override
  String get correctBalance => 'वर्तमान शेष ठीक करें';

  @override
  String get correctBalanceHelp =>
      'वर्तमान शेष रखने के लिए खाली छोड़ें। सुधार आय और खर्च से अलग दर्ज होगा।';

  @override
  String get balanceAdjustment => 'शेष सुधार';

  @override
  String get archiveAccount => 'खाता संग्रहित करें?';

  @override
  String get reactivateAccount => 'खाता फिर सक्रिय करें?';

  @override
  String get archiveAccountHelp =>
      'रिकॉर्ड सुरक्षित रहेंगे। संग्रहित खाते होम के शेष और नए लेनदेन से बाहर रहते हैं।';

  @override
  String get confirm => 'पुष्टि करें';

  @override
  String get deleteRecordHelp =>
      'केवल चुना गया रिकॉर्ड हटाया जाएगा। इसे वापस नहीं किया जा सकता।';

  @override
  String get bankAndCards => 'बैंक खाते और कार्ड';

  @override
  String get otherAccounts => 'अन्य खाते';

  @override
  String get activeAccounts => 'सक्रिय खाते';

  @override
  String get includeArchivedAccounts => 'संग्रहित खाते भी दिखाएँ';

  @override
  String get searchTransactions => 'लेनदेन खोजें';

  @override
  String get clearSearch => 'खोज साफ़ करें';

  @override
  String get customDateRange => 'तारीख की सीमा चुनें';

  @override
  String get expenses => 'खर्च';

  @override
  String get periodTrend =>
      'तारीख के अनुसार वास्तविक आय या खर्च; खाली तारीखों पर शून्य';

  @override
  String get noTransactionsInPeriod => 'इस अवधि में कोई लेनदेन नहीं';

  @override
  String get editLabel => 'लेबल बदलें';

  @override
  String get labelSingular => 'लेबल';

  @override
  String get transactionSingular => 'लेनदेन';

  @override
  String get labelDetails => 'लेबल का विवरण';

  @override
  String get labelInfo => 'लेबल के बारे में';

  @override
  String get labelInfoHelp =>
      'अलग खातों और श्रेणियों के लेनदेन को लेबल से समूहित करें। एक लेनदेन में अधिकतम पाँच लेबल हो सकते हैं। साझा लेबल वाले लेनदेन के कारण सभी लेबल के कुल को आपस में न जोड़ें।';

  @override
  String get labelNameError => 'एक अलग लेबल नाम दर्ज करें।';

  @override
  String get listView => 'सूची दृश्य';

  @override
  String get gridView => 'ग्रिड दृश्य';

  @override
  String get overall => 'सभी समय';

  @override
  String get yearly => 'वार्षिक';

  @override
  String get total => 'कुल';

  @override
  String get noLabelsYet => 'अभी कोई लेबल नहीं';

  @override
  String get deleteLabel => 'लेबल हटाएँ?';

  @override
  String get deleteLabelHelp =>
      'यह सभी लेनदेन से लेबल हटाएगा। लेनदेन, शेष और दूसरे लेबल सुरक्षित रहेंगे।';

  @override
  String get noLabelTransactions => 'इस अवधि में कोई लेनदेन नहीं';

  @override
  String get labelAddHelp => 'इस लेबल के साथ लेनदेन जोड़ने के लिए + दबाएँ।';

  @override
  String get labelNetHelp => 'आय − खर्च। ट्रांसफ़र और मूलधन शामिल नहीं हैं।';

  @override
  String get labelGroupingHelp =>
      'लोड किए रिकॉर्ड को दिन, सप्ताह, महीने या वर्ष से समूहित करें। पुराने रिकॉर्ड के लिए और लोड करें दबाएँ।';

  @override
  String get categoryArchiveHelp =>
      'रिकॉर्ड या बजट में इस्तेमाल की गई श्रेणियाँ उनका इतिहास सुरक्षित रखने के लिए संग्रहित की जाएँगी।';

  @override
  String get groupImage => 'आइकन की तस्वीर चुनें';

  @override
  String get groupNameError => 'अधिकतम 80 अक्षरों का अलग नाम दर्ज करें।';

  @override
  String get customColour => 'मनपसंद रंग';

  @override
  String get colourHue => 'रंगत';

  @override
  String get colourSaturation => 'रंग की गहराई';

  @override
  String get colourBrightness => 'चमक';

  @override
  String get glassColour => 'ग्लास रंग';

  @override
  String get glassPreview => 'प्रीव्यू';

  @override
  String get rubyBlack => 'रूबी ब्लैक';

  @override
  String get cobaltBlue => 'कोबाल्ट ब्लू';

  @override
  String get applyAppearance => 'रूप लागू करें';

  @override
  String get reset => 'रीसेट';

  @override
  String get done => 'हो गया';

  @override
  String get decimal => 'दशमलव';

  @override
  String get addNote => 'नोट जोड़ें';

  @override
  String get amountInInr => 'राशि INR में';

  @override
  String get fromAccount => 'भुगतान खाते से';

  @override
  String get toAccount => 'खाते में';

  @override
  String get cashFlow => 'कैश फ़्लो';

  @override
  String get transactionDetails => 'लेन-देन विवरण';

  @override
  String get editTransaction => 'लेन-देन संपादित करें';

  @override
  String get loanAmount => 'ऋण राशि';

  @override
  String get annualRate => 'वार्षिक दर';

  @override
  String get monthsShort => 'महीने';

  @override
  String get loanDetails => 'ऋण विवरण';

  @override
  String get repaymentSplit => 'भुगतान विभाजन';

  @override
  String get estimateNote => 'यह अनुमान मासिक घटती शेष राशि पर आधारित है।';

  @override
  String get estimatedEmi => 'अनुमानित मासिक EMI';

  @override
  String get saveChanges => 'बदलाव सहेजें';

  @override
  String get swapAccounts => 'खाते बदलें';

  @override
  String get transactionSaved => 'लेन-देन सहेजा गया';

  @override
  String get recorded => 'दर्ज हुआ';

  @override
  String get viewTransaction => 'लेन-देन देखें';

  @override
  String get addAnother => 'एक और जोड़ें';

  @override
  String get backToHome => 'होम पर लौटें';

  @override
  String get chooseDate => 'तारीख चुनें';

  @override
  String get chooseTime => 'समय चुनें';

  @override
  String get setTime => 'समय सेट करें';

  @override
  String get saveNote => 'नोट सहेजें';

  @override
  String get currentBalance => 'वर्तमान शेष';

  @override
  String get balanceAfter => 'हटाने के बाद शेष';

  @override
  String get hours => 'घंटे';

  @override
  String get loanScheduleTitle => 'EMI शेड्यूल';

  @override
  String get loanPrincipalLeft => 'बाकी मूलधन';

  @override
  String get loanOriginal => 'मूल ऋण';

  @override
  String get loanManage => 'ऋण प्रबंधित करें';

  @override
  String get loanPaymentSchedule => 'भुगतान शेड्यूल';

  @override
  String get loanEditFuture => 'आगे की EMI बदलें';

  @override
  String get loanAdjustUpcoming => 'आगामी भुगतान समायोजित करें';

  @override
  String get loanInstalmentsLeft => 'किस्तें शेष';

  @override
  String get loanRecordedPayments => 'दर्ज भुगतान';

  @override
  String get loanRecordPayment => 'भुगतान दर्ज करें';

  @override
  String get loanPaidWord => 'चुकता';

  @override
  String get loanDueOn => 'देय तारीख';

  @override
  String get loanNextPayment => 'अगला भुगतान';

  @override
  String get loanStartedBefore => 'आज से पहले शुरू हुआ';

  @override
  String get loanUseFixed => 'निश्चित भुगतान राशि उपयोग करें';

  @override
  String get loanMonthlyInstalment => 'मासिक किस्त';

  @override
  String get loanUseCustom => 'कस्टम EMI उपयोग करें';

  @override
  String get loanRevisedPlan => 'संशोधित योजना';

  @override
  String get loanInterestRate => 'ब्याज दर';

  @override
  String get loanInstalments => 'किस्तें';

  @override
  String get loanLastPayment => 'अंतिम भुगतान';

  @override
  String get loanUseThisAmount => 'यह राशि उपयोग करें';

  @override
  String get loanCurrentEmi => 'वर्तमान EMI';

  @override
  String get loanNewPayment => 'नया भुगतान';

  @override
  String get loanInstalmentAmount => 'किस्त राशि';

  @override
  String get loanApplyTo => 'बदलाव लागू करें';

  @override
  String get loanThisOnly => 'केवल यह किस्त';

  @override
  String get loanAllFuture => 'आगे की सभी किस्तें';

  @override
  String get loanUpdatedSchedule => 'अद्यतन शेड्यूल';

  @override
  String get loanNextInstalment => 'अगली किस्त';

  @override
  String get loanFollowing => 'अगले';

  @override
  String get loanEach => 'प्रत्येक';

  @override
  String get loanFinalPayment => 'अंतिम भुगतान';

  @override
  String loanCompletedStay(int count) {
    return 'आपके $count पूर्ण भुगतान अपरिवर्तित रहेंगे।';
  }

  @override
  String get loanRecordEmi => 'EMI दर्ज करें';

  @override
  String get loanScheduledPayment => 'निर्धारित भुगतान';

  @override
  String get loanPaymentDetails => 'भुगतान विवरण';

  @override
  String get loanPaidFrom => 'भुगतान खाते से';

  @override
  String get loanPaymentDate => 'भुगतान तिथि';

  @override
  String get loanAvailable => 'उपलब्ध';

  @override
  String get loanBalanceAfter => 'भुगतान के बाद शेष';

  @override
  String get loanPayTip => 'यह Paisaro के बाहर किए गए भुगतान को दर्ज करता है।';

  @override
  String get loanEmiRecorded => 'EMI दर्ज हुआ';

  @override
  String get loanRemainingLoan => 'शेष ऋण';

  @override
  String get loanPaymentSummary => 'भुगतान सारांश';

  @override
  String get loanScheduledDate => 'निर्धारित तिथि';

  @override
  String get loanPrincipalRepaid => 'चुकाया मूलधन';

  @override
  String get loanInterestPaid => 'चुकाया ब्याज';

  @override
  String get loanTotalPaid => 'कुल चुकाया';

  @override
  String get loanPaymentsCount => 'भुगतान';

  @override
  String get loanComplete => 'पूर्ण';

  @override
  String get loanUpcoming => 'आगामी';

  @override
  String get loanViewSchedule => 'शेड्यूल देखें';

  @override
  String get loanHistoryTip =>
      'यहाँ केवल दर्ज भुगतान दिखते हैं। आगामी भुगतान शेड्यूल में हैं।';

  @override
  String get loanCustomTip =>
      'अधिक मासिक भुगतान अवधि घटाता है। सहेजने से पहले अंतिम किस्त देखें।';

  @override
  String get paidFromAccount => 'भुगतान खाता';

  @override
  String get saving => 'सहेजा जा रहा है';

  @override
  String get labelActivity => 'लेबल गतिविधि';

  @override
  String get icon => 'आइकन';

  @override
  String get myProfile => 'मेरी प्रोफ़ाइल';

  @override
  String get editProfile => 'प्रोफ़ाइल संपादित करें';

  @override
  String get thisDevice => 'इस डिवाइस';

  @override
  String get preferences => 'प्राथमिकताएँ';

  @override
  String get onLabel => 'चालू';

  @override
  String get newLabel => 'नया';

  @override
  String get recentAlerts => 'हाल की सूचनाएँ';

  @override
  String get earlier => 'पहले';

  @override
  String get backupReminderHelp => 'अपने लेजर की प्रति सहेजें';

  @override
  String get notificationHelp =>
      'रिमाइंडर पाने के लिए Android सेटिंग्स में सूचनाएँ अनुमत करें।';

  @override
  String get privacyTerms => 'गोपनीयता और शर्तें';

  @override
  String get localDataPermissions => 'स्थानीय डेटा और अनुमतियाँ';

  @override
  String get usingPaisaro => 'Paisaro का उपयोग';

  @override
  String get fontsIconsLibraries => 'फ़ॉन्ट, आइकन और लाइब्रेरी';

  @override
  String get yourDataInPaisaro => 'Paisaro में आपका डेटा';

  @override
  String get reviewLocalData =>
      'देखें कि स्थानीय डेटा, डिवाइस एक्सेस और बैकअप कैसे काम करते हैं।';

  @override
  String get chooseYourLanguage => 'अपनी भाषा चुनें';

  @override
  String get changeLanguageHelp =>
      'मेनू और फ़ॉर्म में उपयोग होने वाली भाषा बदलें।';

  @override
  String get saveLanguage => 'भाषा सहेजें';

  @override
  String get payFrom => 'भुगतान करें';

  @override
  String get defaultAccountHelp => 'लेन-देन जोड़ते समय पहले उपयोग होता है।';

  @override
  String get defaultAccountNote =>
      'लेन-देन दर्ज करते समय आप दूसरा खाता चुन सकते हैं।';

  @override
  String get setDefault => 'डिफ़ॉल्ट बनाएँ';

  @override
  String get balancePrivacy => 'शेष गोपनीयता';

  @override
  String get amountsHidden => 'राशियाँ छिपी हैं';

  @override
  String get amountsVisible => 'राशियाँ दिख रही हैं';

  @override
  String get hideBalancesHelp =>
      'जब कोई और आपकी स्क्रीन देख सके तो शेष और लेन-देन राशियाँ छिपाएँ।';

  @override
  String get acrossPaisaro => 'पूरे Paisaro में';
}
