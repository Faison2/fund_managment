import 'dart:convert';

import 'package:tsl/constants/app_logger.dart';
import 'package:tsl/services/api_client.dart';

class Bank {
  final String bankName;
  final String bankCode;
  final String bicCode; // BIC / SWIFT code provided by API

  Bank({required this.bankName, required this.bankCode, required this.bicCode});

  factory Bank.fromJson(Map<String, dynamic> json) {
    return Bank(
      bankName: json['bankName'] ?? '', // Changed from 'BankName' to 'bankName'
      bankCode: json['bankCode'] ?? '', // Changed from 'BankCode' to 'bankCode'
      bicCode: json['bicCode'] ?? '', // New: parse 'bicCode' field
    );
  }
}

class BankController {
  List<Bank> banks = [];
  String? selectedBank;
  bool isLoading = false;

  Future<void> loadBanks() async {
    isLoading = true;

    try {
      final response = await ApiClient.post('Home/GetBanks');

      AppLogger.debug('GetBanks HTTP ${response.statusCode}');

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);

        if (responseData is Map<String, dynamic>) {
          final status = responseData['status'];

          // Handle string status "success" instead of integer 200
          if (status == "success" || status == 200) {
            if (responseData['data'] != null && responseData['data'] is List) {
              banks = (responseData['data'] as List)
                  .map((bankJson) => Bank.fromJson(bankJson))
                  .toList();
              AppLogger.info('Loaded ${banks.length} banks');

              // Clear any previously selected bank that might not exist in new list
              if (selectedBank != null && !banks.any((bank) => bank.bankName == selectedBank)) {
                selectedBank = null;
              }
            } else {
              throw Exception('Invalid data format: data is not a list or is null');
            }
          } else {
            final statusDesc = responseData['statusDesc'] ?? 'Unknown error';
            throw Exception('API Error: $statusDesc (Status: $status)');
          }
        } else {
          throw Exception('Invalid response format: not a JSON object');
        }
      } else {
        throw Exception('HTTP Error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      AppLogger.error('Error in loadBanks', e);
      rethrow;
    } finally {
      isLoading = false;
    }
  }

  void selectBank(String? bankName) {
    selectedBank = bankName;
  }
}