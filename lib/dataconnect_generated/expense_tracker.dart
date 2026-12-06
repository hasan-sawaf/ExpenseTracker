library expense_tracker_dataconnect;
import 'package:firebase_data_connect/firebase_data_connect.dart';
import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';

part 'upsert_user_profile.dart';

part 'create_transaction.dart';

part 'update_transaction.dart';

part 'delete_transaction.dart';

part 'add_income_conversion.dart';

part 'delete_income_conversion.dart';

part 'get_my_profile.dart';

part 'list_my_transactions.dart';

part 'list_my_transactions_in_range.dart';

part 'get_transaction_by_id.dart';


String? bigIntToJson(BigInt? value) {
  return value?.toString();
}

BigInt bigIntFromJson(dynamic value) {
  return BigInt.parse(value);
}


  enum CurrencyCode {
    
      USD,
    
      SYP,
    
  }
  
  String currencyCodeSerializer(EnumValue<CurrencyCode> e) {
    return e.stringValue;
  }
  EnumValue<CurrencyCode> currencyCodeDeserializer(dynamic data) {
    switch (data) {
      
      case 'USD':
        return const Known(CurrencyCode.USD);
      
      case 'SYP':
        return const Known(CurrencyCode.SYP);
      
      default:
        return Unknown(data);
    }
  }
  

  enum TransactionCategory {
    
      FOOD,
    
      TRANSPORT,
    
      UTILITIES,
    
      ENTERTAINMENT,
    
      SHOPPING,
    
      HEALTH,
    
      EDUCATION,
    
      SALARY,
    
      FREELANCE,
    
      BUSINESS,
    
      GIFT,
    
      INVESTMENT,
    
      OTHER,
    
  }
  
  String transactionCategorySerializer(EnumValue<TransactionCategory> e) {
    return e.stringValue;
  }
  EnumValue<TransactionCategory> transactionCategoryDeserializer(dynamic data) {
    switch (data) {
      
      case 'FOOD':
        return const Known(TransactionCategory.FOOD);
      
      case 'TRANSPORT':
        return const Known(TransactionCategory.TRANSPORT);
      
      case 'UTILITIES':
        return const Known(TransactionCategory.UTILITIES);
      
      case 'ENTERTAINMENT':
        return const Known(TransactionCategory.ENTERTAINMENT);
      
      case 'SHOPPING':
        return const Known(TransactionCategory.SHOPPING);
      
      case 'HEALTH':
        return const Known(TransactionCategory.HEALTH);
      
      case 'EDUCATION':
        return const Known(TransactionCategory.EDUCATION);
      
      case 'SALARY':
        return const Known(TransactionCategory.SALARY);
      
      case 'FREELANCE':
        return const Known(TransactionCategory.FREELANCE);
      
      case 'BUSINESS':
        return const Known(TransactionCategory.BUSINESS);
      
      case 'GIFT':
        return const Known(TransactionCategory.GIFT);
      
      case 'INVESTMENT':
        return const Known(TransactionCategory.INVESTMENT);
      
      case 'OTHER':
        return const Known(TransactionCategory.OTHER);
      
      default:
        return Unknown(data);
    }
  }
  

  enum TransactionType {
    
      EXPENSE,
    
      INCOME,
    
  }
  
  String transactionTypeSerializer(EnumValue<TransactionType> e) {
    return e.stringValue;
  }
  EnumValue<TransactionType> transactionTypeDeserializer(dynamic data) {
    switch (data) {
      
      case 'EXPENSE':
        return const Known(TransactionType.EXPENSE);
      
      case 'INCOME':
        return const Known(TransactionType.INCOME);
      
      default:
        return Unknown(data);
    }
  }
  



String enumSerializer(Enum e) {
  return e.name;
}



/// A sealed class representing either a known enum value or an unknown string value.
@immutable
sealed class EnumValue<T extends Enum> {
  const EnumValue();

  

  /// The string representation of the value.
  String get stringValue;
  @override
  String toString() {
    return "EnumValue($stringValue)";
  }
}

/// Represents a known, valid enum value.
class Known<T extends Enum> extends EnumValue<T> {
  /// The actual enum value.
  final T value;

  const Known(this.value);

  @override
  String get stringValue => value.name;

  @override
  String toString() {
    return "Known($stringValue)";
  }
}
/// Represents an unknown or unrecognized enum value.
class Unknown extends EnumValue<Never> {
  /// The raw string value that couldn't be mapped to a known enum.
  @override
  final String stringValue;

  const Unknown(this.stringValue);
  @override
  String toString() {
    return "Unknown($stringValue)";
  }
}

class ExpenseTrackerConnector {
  
  
  UpsertUserProfileVariablesBuilder upsertUserProfile ({required double defaultDailyRate, required String displayCurrency, }) {
    return UpsertUserProfileVariablesBuilder(dataConnect, defaultDailyRate: defaultDailyRate,displayCurrency: displayCurrency,);
  }
  
  
  CreateTransactionVariablesBuilder createTransaction ({required String title, required TransactionType type, required double amount, required CurrencyCode currency, required double exchangeRate, required double amountUsd, required double amountSyp, required TransactionCategory category, required Timestamp date, required String notes, }) {
    return CreateTransactionVariablesBuilder(dataConnect, title: title,type: type,amount: amount,currency: currency,exchangeRate: exchangeRate,amountUsd: amountUsd,amountSyp: amountSyp,category: category,date: date,notes: notes,);
  }
  
  
  UpdateTransactionVariablesBuilder updateTransaction ({required String id, required String title, required TransactionType type, required double amount, required CurrencyCode currency, required double exchangeRate, required double amountUsd, required double amountSyp, required TransactionCategory category, required Timestamp date, required String notes, }) {
    return UpdateTransactionVariablesBuilder(dataConnect, id: id,title: title,type: type,amount: amount,currency: currency,exchangeRate: exchangeRate,amountUsd: amountUsd,amountSyp: amountSyp,category: category,date: date,notes: notes,);
  }
  
  
  DeleteTransactionVariablesBuilder deleteTransaction ({required String id, }) {
    return DeleteTransactionVariablesBuilder(dataConnect, id: id,);
  }
  
  
  AddIncomeConversionVariablesBuilder addIncomeConversion ({required String transactionId, required double usdAmount, required double exchangeRate, required BigInt sypAmount, required Timestamp date, required String notes, }) {
    return AddIncomeConversionVariablesBuilder(dataConnect, transactionId: transactionId,usdAmount: usdAmount,exchangeRate: exchangeRate,sypAmount: sypAmount,date: date,notes: notes,);
  }
  
  
  DeleteIncomeConversionVariablesBuilder deleteIncomeConversion ({required String id, }) {
    return DeleteIncomeConversionVariablesBuilder(dataConnect, id: id,);
  }
  
  
  GetMyProfileVariablesBuilder getMyProfile () {
    return GetMyProfileVariablesBuilder(dataConnect, );
  }
  
  
  ListMyTransactionsVariablesBuilder listMyTransactions () {
    return ListMyTransactionsVariablesBuilder(dataConnect, );
  }
  
  
  ListMyTransactionsInRangeVariablesBuilder listMyTransactionsInRange ({required Timestamp startDate, required Timestamp endDate, }) {
    return ListMyTransactionsInRangeVariablesBuilder(dataConnect, startDate: startDate,endDate: endDate,);
  }
  
  
  GetTransactionByIdVariablesBuilder getTransactionById ({required String id, }) {
    return GetTransactionByIdVariablesBuilder(dataConnect, id: id,);
  }
  

  static ConnectorConfig connectorConfig = ConnectorConfig(
    'us-central1',
    'expense-tracker',
    'expense-tracker-service',
  );

  ExpenseTrackerConnector({required this.dataConnect});
  static ExpenseTrackerConnector get instance {
    
    return ExpenseTrackerConnector(
        dataConnect: FirebaseDataConnect.instanceFor(
            connectorConfig: connectorConfig,
            
            sdkType: CallerSDKType.generated));
  }

  FirebaseDataConnect dataConnect;
}
