import 'dart:async';
import 'dart:convert';

import 'package:buna_3004/models/coffee_model.dart';
import 'package:buna_3004/services/coffee_api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('CoffeeApiService', () {
    test('getAllBeverages menggabungkan endpoint hot dan iced tanpa bentrokan ID', () async {
      final mockClient = MockClient((request) async {
        if (request.url.toString() == CoffeeApiService.hotEndpointUrl) {
          return http.Response(
            jsonEncode([
              {
                'id': 1,
                'title': 'Black Coffee',
                'description': 'Hot black coffee',
                'ingredients': ['Coffee'],
                'image': 'https://example.com/1.jpg',
              },
              {
                'id': 18,
                'title': 'Orange Juice',
                'description': 'Served cold over ice',
                'ingredients': ['Fresh oranges', 'Ice'],
                'image': 'https://example.com/18.jpg',
              },
            ]),
            200,
          );
        }

        if (request.url.toString() == CoffeeApiService.icedEndpointUrl) {
          return http.Response(
            jsonEncode([
              {
                'id': 1,
                'title': 'Iced Coffee',
                'description': 'Coffee with ice',
                'ingredients': ['Coffee', 'Ice'],
                'image': 'https://example.com/iced1.jpg',
              },
            ]),
            200,
          );
        }

        return http.Response('Not Found', 404);
      });

      final service = CoffeeApiService(client: mockClient);
      final beverages = await service.getAllBeverages();

      expect(beverages.length, 3);
      expect(beverages.map((b) => b.uniqueId), ['hot_1', 'hot_18', 'iced_1']);
      expect(beverages[1].beverageType, BeverageType.nonCoffee);
      expect(beverages[1].temperature, BeverageTemperature.cold);
    });

    test('melempar CoffeeApiException saat status HTTP gagal', () async {
      final mockClient = MockClient(
        (_) async => http.Response('Server Error', 500),
      );
      final service = CoffeeApiService(client: mockClient);

      expect(
        () => service.getHotBeverages(),
        throwsA(isA<CoffeeApiException>()),
      );
    });

    test('melempar CoffeeApiException saat request timeout', () async {
      final mockClient = MockClient((_) async {
        throw TimeoutException('Timed out');
      });
      final service = CoffeeApiService(client: mockClient);

      expect(
        () => service.getIcedBeverages(),
        throwsA(isA<CoffeeApiException>()),
      );
    });
  });
}
