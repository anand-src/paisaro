import 'package:flutter/widgets.dart';

/// Report-specific labels, kept handwritten like the existing Home greeting.
class ReportsText {
  const ReportsText(this.hi);
  final bool hi;
  factory ReportsText.of(BuildContext context) =>
      ReportsText(Localizations.localeOf(context).languageCode == 'hi');
  String get quickInsights => hi ? 'त्वरित जानकारी' : 'Quick Insights';
  String get savingsRate => hi ? 'बचत दर' : 'Savings rate';
  String get averageDaily => hi ? 'औसत दैनिक खर्च' : 'Average daily expense';
  String get averageTransaction => hi ? 'औसत खर्च' : 'Average expense';
  String get peakDay => hi ? 'सबसे अधिक खर्च का दिन' : 'Peak spending day';
  String get topCategory =>
      hi ? 'सबसे अधिक खर्च की श्रेणी' : 'Top expense category';
  String get largestExpense => hi ? 'सबसे बड़ा खर्च' : 'Largest expense';
  String get transactionType => hi ? 'लेन-देन का प्रकार' : 'Transaction type';
  String get breakdown => hi ? 'विवरण' : 'Breakdown';
  String get barChart => hi ? 'बार चार्ट' : 'Bar chart';
  String get lineChart => hi ? 'लाइन चार्ट' : 'Line chart';
  String get noBreakdown =>
      hi ? 'इस अवधि में कोई विवरण नहीं' : 'No breakdown for this period';
  String get uncategorized => hi ? 'बिना श्रेणी' : 'Uncategorized';
  String get unavailable => hi ? 'उपलब्ध नहीं' : 'Not available';
  String get error =>
      hi ? 'रिपोर्ट लोड नहीं हो सकी।' : 'Unable to load the report.';
  String get savingsHelp => hi
      ? 'बचत दर = (आय − खर्च) ÷ आय। आय शून्य होने पर उपलब्ध नहीं।'
      : 'Savings rate = (income − expense) ÷ income. Unavailable when income is zero.';
  String get dailyHelp => hi
      ? 'दैनिक औसत चयनित अवधि के बीते दिनों से निकाला जाता है।'
      : 'Daily average uses elapsed calendar days in the selected period.';
}
