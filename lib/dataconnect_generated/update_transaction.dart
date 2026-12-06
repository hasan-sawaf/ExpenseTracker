part of 'expense_tracker.dart';

class UpdateTransactionVariablesBuilder {
  String id;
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
  UpdateTransactionVariablesBuilder(this._dataConnect, {required  this.id,required  this.title,required  this.type,required  this.amount,required  this.currency,required  this.exchangeRate,required  this.amountUsd,required  this.amountSyp,required  this.category,required  this.date,required  this.notes,});
  Deserializer<UpdateTransactionData> dataDeserializer = (dynamic json)  => UpdateTransactionData.fromJson(jsonDecode(json));
  Serializer<UpdateTransactionVariables> varsSerializer = (UpdateTransactionVariables vars) => jsonEncode(vars.toJson());
  Future<OperationResult<UpdateTransactionData, UpdateTransactionVariables>> execute() {
    return ref().execute();
  }

  MutationRef<UpdateTransactionData, UpdateTransactionVariables> ref() {
    UpdateTransactionVariables vars= UpdateTransactionVariables(id: id,title: title,type: type,amount: amount,currency: currency,exchangeRate: exchangeRate,amountUsd: amountUsd,amountSyp: amountSyp,category: category,date: date,notes: notes,);
    return _dataConnect.mutation("UpdateTransaction", dataDeserializer, varsSerializer, vars);
  }
}

@immutable
class UpdateTransactionTransactionUpdate {
  final String id;
  UpdateTransactionTransactionUpdate.fromJson(dynamic json):
  
  id = nativeFromJson<String>(json['id']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final UpdateTransactionTransactionUpdate otherTyped = other as UpdateTransactionTransactionUpdate;
    return id == otherTyped.id;
    
  }
  @override
  int get hashCode => id.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['id'] = nativeToJson<String>(id);
    return json;
  }

  UpdateTransactionTransactionUpdate({
    required this.id,
  });
}

@immutable
class UpdateTransactionData {
  final UpdateTransactionTransactionUpdate? transaction_update;
  UpdateTransactionData.fromJson(dynamic json):
  
  transaction_update = json['transaction_update'] == null ? null : UpdateTransactionTransactionUpdate.fromJson(json['transaction_update']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final UpdateTransactionData otherTyped = other as UpdateTransactionData;
    return transaction_update == otherTyped.transaction_update;
    
  }
  @override
  int get hashCode => transaction_update.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    if (transaction_update != null) {
      json['transaction_update'] = transaction_update!.toJson();
    }
    return json;
  }

  UpdateTransactionData({
    this.transaction_update,
  });
}

@immutable
class UpdateTransactionVariables {
  final String id;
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
  UpdateTransactionVariables.fromJson(Map<String, dynamic> json):
  
  id = nativeFromJson<String>(json['id']),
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

    final UpdateTransactionVariables otherTyped = other as UpdateTransactionVariables;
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
    notes == otherTyped.notes;
    
  }
  @override
  int get hashCode => Object.hashAll([id.hashCode, title.hashCode, type.hashCode, amount.hashCode, currency.hashCode, exchangeRate.hashCode, amountUsd.hashCode, amountSyp.hashCode, category.hashCode, date.hashCode, notes.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['id'] = nativeToJson<String>(id);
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

  UpdateTransactionVariables({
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
  });
}

