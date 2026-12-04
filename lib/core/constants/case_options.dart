const caseCategories = {
  'cannot_pay_full': 'Cannot pay the full amount',
  'payment_not_recognized': 'Payment not recognized',
  'wrong_tax_amount': 'Wrong tax amount',
  'wrong_house_details': 'Wrong house or owner details',
  'other': 'Other',
};

String caseCategoryLabel(String key) => caseCategories[key] ?? key;
