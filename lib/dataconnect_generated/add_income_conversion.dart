part of 'expense_tracker.dart';

class AddIncomeConversionVariablesBuilder {
  String transactionId;
  double usdAmount;
  double exchangeRate;
  BigInt sypAmount;
  Timestamp date;
  String notes;

  final FirebaseDataConnect _dataConnect;
  AddIncomeConversionVariablesBuilder(this._dataConnect, {required  this.transactionId,required  this.usdAmount,required  this.exchangeRate,required  this.sypAmount,required  this.date,required  this.notes,});
  Deserializer<AddIncomeConversionData> dataDeserializer = (dynamic json)  => AddIncomeConversionData.fromJson(jsonDecode(json));
  Serializer<AddIncomeConversionVariables> varsSerializer = (AddIncomeConversionVariables vars) => jsonEncode(vars.toJson());
  Future<OperationResult<AddIncomeConversionData, AddIncomeConversionVariables>> execute() {
    return ref().execute();
  }

  MutationRef<AddIncomeConversionData, AddIncomeConversionVariables> ref() {
    AddIncomeConversionVariables vars= AddIncomeConversionVariables(transactionId: transactionId,usdAmount: usdAmount,exchangeRate: exchangeRate,sypAmount: sypAmount,date: date,notes: notes,);
    return _dataConnect.mutation("AddIncomeConversion", dataDeserializer, varsSerializer, vars);
  }
}

@immutable
class AddIncomeConversionIncomeConversionInsert {
  final String id;
  AddIncomeConversionIncomeConversionInsert.fromJson(dynamic json):
  
  id = nativeFromJson<String>(json['id']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final AddIncomeConversionIncomeConversionInsert otherTyped = other as AddIncomeConversionIncomeConversionInsert;
    return id == otherTyped.id;
    
  }
  @override
  int get hashCode => id.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['id'] = nativeToJson<String>(id);
    return json;
  }

  AddIncomeConversionIncomeConversionInsert({
    required this.id,
  });
}

@immutable
class AddIncomeConversionData {
  final AddIncomeConversionIncomeConversionInsert incomeConversion_insert;
  AddIncomeConversionData.fromJson(dynamic json):
  
  incomeConversion_insert = AddIncomeConversionIncomeConversionInsert.fromJson(json['incomeConversion_insert']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final AddIncomeConversionData otherTyped = other as AddIncomeConversionData;
    return incomeConversion_insert == otherTyped.incomeConversion_insert;
    
  }
  @override
  int get hashCode => incomeConversion_insert.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['incomeConversion_insert'] = incomeConversion_insert.toJson();
    return json;
  }

  AddIncomeConversionData({
    required this.incomeConversion_insert,
  });
}

@immutable
class AddIncomeConversionVariables {
  final String transactionId;
  final double usdAmount;
  final double exchangeRate;
  final BigInt sypAmount;
  final Timestamp date;
  final String notes;
  @Deprecated('fromJson is deprecated for Variable classes as they are no longer required for deserialization.')
  AddIncomeConversionVariables.fromJson(Map<String, dynamic> json):
  
  transactionId = nativeFromJson<String>(json['transactionId']),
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

    final AddIncomeConversionVariables otherTyped = other as AddIncomeConversionVariables;
    return transactionId == otherTyped.transactionId && 
    usdAmount == otherTyped.usdAmount && 
    exchangeRate == otherTyped.exchangeRate && 
    sypAmount == otherTyped.sypAmount && 
    date == otherTyped.date && 
    notes == otherTyped.notes;
    
  }
  @override
  int get hashCode => Object.hashAll([transactionId.hashCode, usdAmount.hashCode, exchangeRate.hashCode, sypAmount.hashCode, date.hashCode, notes.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['transactionId'] = nativeToJson<String>(transactionId);
    json['usdAmount'] = nativeToJson<double>(usdAmount);
    json['exchangeRate'] = nativeToJson<double>(exchangeRate);
    json['sypAmount'] = bigIntToJson(sypAmount);
    json['date'] = date.toJson();
    json['notes'] = nativeToJson<String>(notes);
    return json;
  }

  AddIncomeConversionVariables({
    required this.transactionId,
    required this.usdAmount,
    required this.exchangeRate,
    required this.sypAmount,
    required this.date,
    required this.notes,
  });
}

