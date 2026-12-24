
import 'package:flutter_test/flutter_test.dart';
import 'package:auth/services/product.dart';

void main() {
  group('Product.fromMap() type safety', () {

    // Case 1: Unexpected data types
    test('uses default values when fields have unexpected types', () {
      final map = <String, dynamic>{
        'name': 123,
        'price': 'RM10.00',
        'stock': '5',
        'reorder': '2',
        'category': 456,
        'imagePath': true,
      };

      final product = Product.fromMap(map, 'test-id');

      expect(product.id, 'test-id');
      expect(product.price, 'RM10.00');
      expect(product.name, '');
      expect(product.stock, 0);
      expect(product.reorder, 0);
      expect(product.category, '');
      expect(product.imagePath, '');
    });

    // Case 2: Null values
    test('uses default values when fields are null', () {
      final map = <String, dynamic>{
        'price': 'RM10.00',
        'name': null,
        'stock': null,
        'reorder': null,
        'category': null,
        'imagePath': null,
      };

      final product = Product.fromMap(map, 'test-id');

      expect(product.id, 'test-id');
      expect(product.price, 'RM10.00');
      expect(product.name, '');
      expect(product.stock, 0);
      expect(product.reorder, 0);
      expect(product.category, '');
      expect(product.imagePath, '');
    });

    // Case 3: Missing fields
    test('uses default values when fields are missing', () {
      final map = <String, dynamic>{
        'price': 'RM10.00',
      };

      final product = Product.fromMap(map, 'test-id');

      expect(product.id, 'test-id');
      expect(product.price, 'RM10.00');
      expect(product.name, '');
      expect(product.stock, 0);
      expect(product.reorder, 0);
      expect(product.category, '');
      expect(product.imagePath, '');
    });

  });
}
