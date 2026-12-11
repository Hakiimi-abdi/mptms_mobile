const villages = ['Calanley'];
const sections = ['Kulmis'];

const propertyClasses = [
  'Residential',
  'Commercial',
  'Industrial',
  'Agricultural',
  'Institutional',
  'Vacant Land',
  'Mixed-Use',
];

class RateInfo {
  const RateInfo(this.label, this.annualTax);
  final String label;
  final int annualTax;
}

const houseTypes = {
  'sar_degan': RateInfo('Sar/Deegaan', 50),
  'bacweyne': RateInfo('Bacweyne', 20),
};

const propertyTypes = {
  'ganacsi_a': RateInfo('Ganacsi A', 120),
  'ganacsi_b': RateInfo('Ganacsi B', 100),
};

const occupancyTypes = {'owner': 'Owner', 'tenant': 'Tenant'};

int? houseTaxFor(String? key) => houseTypes[key]?.annualTax;
int? propertyTaxFor(String? key) => propertyTypes[key]?.annualTax;

Map<String, String> asOptions(List<String> values) => {
  for (final v in values) v: v,
};

Map<String, String> houseTypeOptions() => {
  '': 'None',
  for (final e in houseTypes.entries) e.key: e.value.label,
};

Map<String, String> propertyTypeOptions() => {
  '': 'None',
  for (final e in propertyTypes.entries) e.key: e.value.label,
};

int? annualTax({String? houseType, String? propertyType}) =>
    propertyTaxFor(propertyType) ?? houseTaxFor(houseType);

enum TypeNeed { none, houseType, propertyType }

TypeNeed typeNeed(String? propertyClass) => switch (propertyClass) {
  null || 'Vacant Land' => TypeNeed.none,
  'Residential' => TypeNeed.houseType,
  _ => TypeNeed.propertyType,
};

bool paysTax(String propertyClass) => propertyClass != 'Vacant Land';
