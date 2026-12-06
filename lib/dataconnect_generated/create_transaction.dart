part of 'expense_tracker.dart';

class CreateTransactionVariablesBuilder {
  String title;
  TransactionType type;
  double amount;
  CurrencyCode currency;
  double exchangeRate;
  double amountUsd;
  double amountSyp;
  TransactionCategory category;
  Timestamp date;
  String notes;

  final FirebaseDataConnect _dataConnect;
  CreateTransactionVariablesBuilder(this._dataConnect, {required  this.title,required  this.type,required  this.amount,required  this.currency,required  this.exchangeRate,required  this.amountUsd,required  this.amountSyp,required  this.category,required  this.date,required  this.notes,});
  Deserializer<CreateTransactionData> dataDeserializer = (dynamic json)  => CreateTransactionData.fromJson(jsonDecode(json));
  Serializer<CreateTransactionVariables> varsSerializer = (CreateTransactionVariables vars) => jsonEncode(vars.toJson());
  Future<OperationResult<CreateTransactionData, CreateTransactionVariables>> execute() {
    return ref().execute();
  }

  MutationRef<CreateTransactionData, CreateTransactionVariables> ref() {
    CreateTransactionVariables vars= CreateTransactionVariables(title: title,type: type,amount: amount,currency: currency,exchangeRate: exchangeRate,amountUsd: amountUsd,amountSyp: amountSyp,category: category,date: date,notes: notes,);
    return _dataConnect.mutation("CreateTransaction", dataDeserializer, varsSerializer, vars);
  }
}

@immutable
class CreateTransactionUserUpsert {
  final String uid;
  CreateTransactionUserUpsert.fromJson(dynamic json):
  
  uid = nativeFromJson<String>(json['uid']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final CreateTransactionUserUpsert otherTyped = other as CreateTransactionUserUpsert;
    return uid == otherTyped.uid;
    
  }
  @override
  int get hashCode => uid.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['uid'] = nativeToJson<String>(uid);
    return json;
  }

  CreateTransactionUserUpsert({
    required this.uid,
  });
}

@immutable
class CreateTransactionTransactionInsert {
  final String id;
  CreateTransactionTransactionInsert.fromJson(dynamic json):
  
  id = nativeFromJson<String>(json['id']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final CreateTransactionTransactionInsert otherTyped = other as CreateTransactionTransactionInsert;
    return id == otherTyped.id;
    
  }
  @override
  int get hashCode => id.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['id'] = nativeToJson<String>(id);
    return json;
  }

  CreateTransactionTransactionInsert({
    required this.id,
  });
}

@immutable
class CreateTransactionData {
  final CreateTransactionUserUpsert user_upsert;
  final CreateTransactionTransactionInsert transaction_insert;
  CreateTransactionData.fromJson(dynamic json):
  
  user_upsert = CreateTransactionUserUpsert.fromJson(json['user_upsert']),
  transaction_insert = CreateTransactionTransactionInsert.fromJson(json['transaction_insert']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final CreateTransactionData otherTyped = other as CreateTransactionData;
    return user_upsert == otherTyped.user_upsert && 
    transaction_insert == otherTyped.transaction_insert;
    
  }
  @override
  int get hashCode => Object.hashAll([user_upsert.hashCode, transaction_insert.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['user_upsert'] = user_upsert.toJson();
    json['transaction_insert'] = transaction_insert.toJson();
    return json;
  }

  CreateTransactionData({
    required this.user_upsert,
    required this.transaction_insert,
  });
}

@immutable
class CreateTransactionVariables {
  final String title;
  final TransactionType type;
  final double amount;
  final CurrencyCode currency;
  final double exchangeRate;
  final double amountUsd;
  final double amountSyp;
  final TransactionCategory category;
  final Timestamp date;
  final String notes;
  @Deprecated('fromJson is deprecated for Variable classes as they are no longer required for deserialization.')
  CreateTransactionVariables.fromJson(Map<String, dynamic> json):
  
  title = nativeFromJson<String>(json['title']),
  type = TransactionType.values.byName(json['type']),
  amount = nativeFromJson<double>(json['amount']),
  currency = CurrencyCode.values.byName(json['currency']),
  exchangeRate = nativeFromJson<double>(json['exchangeRate']),
  amountUsd = nativeFromJson<double>(json['amountUsd']),
  amountSyp = nativeFromJson<double>(json['amountSyp']),
  category = TransactionCategory.values.byName(json['category']),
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

    final CreateTransactionVariables otherTyped = other as CreateTransactionVariables;
    return title == otherTyped.title && 
    type == otherTyped.type && 
    amount == otherTyped.amount && 
    currency == otherTyped.currency && 
    exchangeRate == otherTyped.exchangeRate && 
    amountUsd == otherTyped.amountUsd && 
    amountSyp == otherTyped.amountSyp && 
    category == otherTyped.category && 
    date == otherTyped.date && 
    notes == otherTyped.notes;
    
  }
  @override
  int get hashCode => Object.hashAll([title.hashCode, type.hashCode, amount.hashCode, currency.hashCode, exchangeRate.hashCode, amountUsd.hashCode, amountSyp.hashCode, category.hashCode, date.hashCode, notes.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['title'] = nativeToJson<String>(title);
    json['type'] = 
    type.name
    ;
    json['amount'] = nativeToJson<double>(amount);
    json['currency'] = 
    currency.name
    ;
    json['exchangeRate'] = nativeToJson<double>(exchangeRate);
    json['amountUsd'] = nativeToJson<double>(amountUsd);
    json['amountSyp'] = nativeToJson<double>(amountSyp);
    json['category'] = 
    category.name
    ;
    json['date'] = date.toJson();
    json['notes'] = nativeToJson<String>(notes);
    return json;
  }

  CreateTransactionVariables({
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
  });
}

