part of 'expense_tracker.dart';

class GetTransactionByIdVariablesBuilder {
  String id;

  final FirebaseDataConnect _dataConnect;
  GetTransactionByIdVariablesBuilder(this._dataConnect, {required  this.id,});
  Deserializer<GetTransactionByIdData> dataDeserializer = (dynamic json)  => GetTransactionByIdData.fromJson(jsonDecode(json));
  Serializer<GetTransactionByIdVariables> varsSerializer = (GetTransactionByIdVariables vars) => jsonEncode(vars.toJson());
  Future<QueryResult<GetTransactionByIdData, GetTransactionByIdVariables>> execute() {
    return ref().execute();
  }

  QueryRef<GetTransactionByIdData, GetTransactionByIdVariables> ref() {
    GetTransactionByIdVariables vars= GetTransactionByIdVariables(id: id,);
    return _dataConnect.query("GetTransactionById", dataDeserializer, varsSerializer, vars);
  }
}

@immutable
class GetTransactionByIdTransactions {
  final String id;
  final String title;
  final EnumValue<TransactionType> type;
  final double amount;
  final EnumValue<CurrencyCode> currency;
  final double exchangeRate;
  final double amountUsd;
  final double amountSyp;
  final EnumValue<TransactionCategory> category;
  final Timestamp date;
  final String notes;
  final Timestamp createdAt;
  final Timestamp updatedAt;
  final List<GetTransactionByIdTransactionsConversions> conversions;
  GetTransactionByIdTransactions.fromJson(dynamic json):
  
  id = nativeFromJson<String>(json['id']),
  title = nativeFromJson<String>(json['title']),
  type = transactionTypeDeserializer(json['type']),
  amount = nativeFromJson<double>(json['amount']),
  currency = currencyCodeDeserializer(json['currency']),
  exchangeRate = nativeFromJson<double>(json['exchangeRate']),
  amountUsd = nativeFromJson<double>(json['amountUsd']),
  amountSyp = nativeFromJson<double>(json['amountSyp']),
  category = transactionCategoryDeserializer(json['category']),
  date = Timestamp.fromJson(json['date']),
  notes = nativeFromJson<String>(json['notes']),
  createdAt = Timestamp.fromJson(json['createdAt']),
  updatedAt = Timestamp.fromJson(json['updatedAt']),
  conversions = (json['conversions'] as List<dynamic>)
        .map((e) => GetTransactionByIdTransactionsConversions.fromJson(e))
        .toList();
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final GetTransactionByIdTransactions otherTyped = other as GetTransactionByIdTransactions;
    return id == otherTyped.id && 
    title == otherTyped.title && 
    type == otherTyped.type && 
    amount == otherTyped.amount && 
    currency == otherTyped.currency && 
    exchangeRate == otherTyped.exchangeRate && 
    amountUsd == otherTyped.amountUsd && 
    amountSyp == otherTyped.amountSyp && 
    category == otherTyped.category && 
    date == otherTyped.date && 
    notes == otherTyped.notes && 
    createdAt == otherTyped.createdAt && 
    updatedAt == otherTyped.updatedAt && 
    conversions == otherTyped.conversions;
    
  }
  @override
  int get hashCode => Object.hashAll([id.hashCode, title.hashCode, type.hashCode, amount.hashCode, currency.hashCode, exchangeRate.hashCode, amountUsd.hashCode, amountSyp.hashCode, category.hashCode, date.hashCode, notes.hashCode, createdAt.hashCode, updatedAt.hashCode, conversions.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['id'] = nativeToJson<String>(id);
    json['title'] = nativeToJson<String>(title);
    json['type'] = 
    transactionTypeSerializer(type)
    ;
    json['amount'] = nativeToJson<double>(amount);
    json['currency'] = 
    currencyCodeSerializer(currency)
    ;
    json['exchangeRate'] = nativeToJson<double>(exchangeRate);
    json['amountUsd'] = nativeToJson<double>(amountUsd);
    json['amountSyp'] = nativeToJson<double>(amountSyp);
    json['category'] = 
    transactionCategorySerializer(category)
    ;
    json['date'] = date.toJson();
    json['notes'] = nativeToJson<String>(notes);
    json['createdAt'] = createdAt.toJson();
    json['updatedAt'] = updatedAt.toJson();
    json['conversions'] = conversions.map((e) => e.toJson()).toList();
    return json;
  }

  GetTransactionByIdTransactions({
    required this.id,
    required this.title,
    required this.type,
    required this.amount,
    required this.currency,
    required this.exchangeRate,
    required this.amountUsd,
    required this.amountSyp,
    required this.category,
    required this.date,
    required this.notes,
    required this.createdAt,
    required this.updatedAt,
    required this.conversions,
  });
}

@immutable
class GetTransactionByIdTransactionsConversions {
  final String id;
  final double usdAmount;
  final double exchangeRate;
  final BigInt sypAmount;
  final Timestamp date;
  final String notes;
  GetTransactionByIdTransactionsConversions.fromJson(dynamic json):
  
  id = nativeFromJson<String>(json['id']),
  usdAmount = nativeFromJson<double>(json['usdAmount']),
  exchangeRate = nativeFromJson<double>(json['exchangeRate']),
  sypAmount = bigIntFromJson(json['sypAmount']),
  date = Timestamp.fromJson(json['date']),
  notes = nativeFromJson<String>(json['notes']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final GetTransactionByIdTransactionsConversions otherTyped = other as GetTransactionByIdTransactionsConversions;
    return id == otherTyped.id && 
    usdAmount == otherTyped.usdAmount && 
    exchangeRate == otherTyped.exchangeRate && 
    sypAmount == otherTyped.sypAmount && 
    date == otherTyped.date && 
    notes == otherTyped.notes;
    
  }
  @override
  int get hashCode => Object.hashAll([id.hashCode, usdAmount.hashCode, exchangeRate.hashCode, sypAmount.hashCode, date.hashCode, notes.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['id'] = nativeToJson<String>(id);
    json['usdAmount'] = nativeToJson<double>(usdAmount);
    json['exchangeRate'] = nativeToJson<double>(exchangeRate);
    json['sypAmount'] = bigIntToJson(sypAmount);
    json['date'] = date.toJson();
    json['notes'] = nativeToJson<String>(notes);
    return json;
  }

  GetTransactionByIdTransactionsConversions({
    required this.id,
    required this.usdAmount,
    required this.exchangeRate,
    required this.sypAmount,
    required this.date,
    required this.notes,
  });
}

@immutable
class GetTransactionByIdData {
  final List<GetTransactionByIdTransactions> transactions;
  GetTransactionByIdData.fromJson(dynamic json):
  
  transactions = (json['transactions'] as List<dynamic>)
        .map((e) => GetTransactionByIdTransactions.fromJson(e))
        .toList();
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final GetTransactionByIdData otherTyped = other as GetTransactionByIdData;
    return transactions == otherTyped.transactions;
    
  }
  @override
  int get hashCode => transactions.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['transactions'] = transactions.map((e) => e.toJson()).toList();
    return json;
  }

  GetTransactionByIdData({
    required this.transactions,
  });
}

@immutable
class GetTransactionByIdVariables {
  final String id;
  @Deprecated('fromJson is deprecated for Variable classes as they are no longer required for deserialization.')
  GetTransactionByIdVariables.fromJson(Map<String, dynamic> json):
  
  id = nativeFromJson<String>(json['id']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final GetTransactionByIdVariables otherTyped = other as GetTransactionByIdVariables;
    return id == otherTyped.id;
    
  }
  @override
  int get hashCode => id.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['id'] = nativeToJson<String>(id);
    return json;
  }

  GetTransactionByIdVariables({
    required this.id,
  });
}

