part of 'expense_tracker.dart';

class ListMyTransactionsInRangeVariablesBuilder {
  Timestamp startDate;
  Timestamp endDate;

  final FirebaseDataConnect _dataConnect;
  ListMyTransactionsInRangeVariablesBuilder(this._dataConnect, {required  this.startDate,required  this.endDate,});
  Deserializer<ListMyTransactionsInRangeData> dataDeserializer = (dynamic json)  => ListMyTransactionsInRangeData.fromJson(jsonDecode(json));
  Serializer<ListMyTransactionsInRangeVariables> varsSerializer = (ListMyTransactionsInRangeVariables vars) => jsonEncode(vars.toJson());
  Future<QueryResult<ListMyTransactionsInRangeData, ListMyTransactionsInRangeVariables>> execute() {
    return ref().execute();
  }

  QueryRef<ListMyTransactionsInRangeData, ListMyTransactionsInRangeVariables> ref() {
    ListMyTransactionsInRangeVariables vars= ListMyTransactionsInRangeVariables(startDate: startDate,endDate: endDate,);
    return _dataConnect.query("ListMyTransactionsInRange", dataDeserializer, varsSerializer, vars);
  }
}

@immutable
class ListMyTransactionsInRangeTransactions {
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
  final List<ListMyTransactionsInRangeTransactionsConversions> conversions;
  ListMyTransactionsInRangeTransactions.fromJson(dynamic json):
  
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
        .map((e) => ListMyTransactionsInRangeTransactionsConversions.fromJson(e))
        .toList();
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final ListMyTransactionsInRangeTransactions otherTyped = other as ListMyTransactionsInRangeTransactions;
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

  ListMyTransactionsInRangeTransactions({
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
class ListMyTransactionsInRangeTransactionsConversions {
  final String id;
  final double usdAmount;
  final double exchangeRate;
  final BigInt sypAmount;
  final Timestamp date;
  final String notes;
  ListMyTransactionsInRangeTransactionsConversions.fromJson(dynamic json):
  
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

    final ListMyTransactionsInRangeTransactionsConversions otherTyped = other as ListMyTransactionsInRangeTransactionsConversions;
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

  ListMyTransactionsInRangeTransactionsConversions({
    required this.id,
    required this.usdAmount,
    required this.exchangeRate,
    required this.sypAmount,
    required this.date,
    required this.notes,
  });
}

@immutable
class ListMyTransactionsInRangeData {
  final List<ListMyTransactionsInRangeTransactions> transactions;
  ListMyTransactionsInRangeData.fromJson(dynamic json):
  
  transactions = (json['transactions'] as List<dynamic>)
        .map((e) => ListMyTransactionsInRangeTransactions.fromJson(e))
        .toList();
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final ListMyTransactionsInRangeData otherTyped = other as ListMyTransactionsInRangeData;
    return transactions == otherTyped.transactions;
    
  }
  @override
  int get hashCode => transactions.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['transactions'] = transactions.map((e) => e.toJson()).toList();
    return json;
  }

  ListMyTransactionsInRangeData({
    required this.transactions,
  });
}

@immutable
class ListMyTransactionsInRangeVariables {
  final Timestamp startDate;
  final Timestamp endDate;
  @Deprecated('fromJson is deprecated for Variable classes as they are no longer required for deserialization.')
  ListMyTransactionsInRangeVariables.fromJson(Map<String, dynamic> json):
  
  startDate = Timestamp.fromJson(json['startDate']),
  endDate = Timestamp.fromJson(json['endDate']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final ListMyTransactionsInRangeVariables otherTyped = other as ListMyTransactionsInRangeVariables;
    return startDate == otherTyped.startDate && 
    endDate == otherTyped.endDate;
    
  }
  @override
  int get hashCode => Object.hashAll([startDate.hashCode, endDate.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['startDate'] = startDate.toJson();
    json['endDate'] = endDate.toJson();
    return json;
  }

  ListMyTransactionsInRangeVariables({
    required this.startDate,
    required this.endDate,
  });
}

