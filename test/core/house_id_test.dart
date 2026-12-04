import 'package:flutter_test/flutter_test.dart';
import 'package:mptms_mobile/core/constants/property_options.dart';
import 'package:mptms_mobile/core/utils/house_id.dart';

void main() {
  test('incrementHouseId', () {
    expect(incrementHouseId('CA-KU-0142'), 'CA-KU-0143');
    expect(incrementHouseId('CA-KU-0999'), 'CA-KU-1000');
    expect(incrementHouseId('A12'), 'A13');
    expect(incrementHouseId('ABC'), '');
  });

  test('isValidHouseId', () {
    expect(isValidHouseId('CA-KU-0001'), isTrue);
    expect(isValidHouseId('ca-ku-0001'), isFalse);
    expect(isValidHouseId('AB'), isFalse);
    expect(isValidHouseId('A B C'), isFalse);
  });

  test('tax lookups', () {
    expect(houseTaxFor('sar_degan'), 50);
    expect(houseTaxFor('bacweyne'), 20);
    expect(propertyTaxFor('ganacsi_a'), 120);
    expect(propertyTaxFor('ganacsi_b'), 100);
    expect(houseTaxFor(null), isNull);
    expect(propertyTaxFor('nope'), isNull);
  });

  test('property type wins over house type', () {
    expect(annualTax(houseType: 'sar_degan', propertyType: 'ganacsi_a'), 120);
    expect(annualTax(houseType: 'bacweyne', propertyType: 'ganacsi_b'), 100);
    expect(annualTax(houseType: 'sar_degan'), 50);
    expect(annualTax(houseType: 'bacweyne'), 20);
    expect(annualTax(), isNull);
  });
}
