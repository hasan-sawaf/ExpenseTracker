part of 'expense_tracker.dart';

class DeleteIncomeConversionVariablesBuilder {
  String id;

  final FirebaseDataConnect _dataConnect;
  DeleteIncomeConversionVariablesBuilder(this._dataConnect, {required  this.id,});
  Deserializer<DeleteIncomeConversionData> dataDeserializer = (dynamic json)  => DeleteIncomeConversionData.fromJson(jsonDecode(json));
  Serializer<DeleteIncomeConversionVariables> varsSerializer = (DeleteIncomeConversionVariables vars) => jsonEncode(vars.toJson());
  Future<OperationResult<DeleteIncomeConversionData, DeleteIncomeConversionVariables>> execute() {
    return ref().execute();
  }

  MutationRef<DeleteIncomeConversionData, DeleteIncomeConversionVariables> ref() {
    DeleteIncomeConversionVariables vars= DeleteIncomeConversionVariables(id: id,);
    return _dataConnect.mutation("DeleteIncomeConversion", dataDeserializer, varsSerializer, vars);
  }
}

@immutable
class DeleteIncomeConversionIncomeConversionDelete {
  final String id;
  DeleteIncomeConversionIncomeConversionDelete.fromJson(dynamic json):
  
  id = nativeFromJson<String>(json['id']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final DeleteIncomeConversionIncomeConversionDelete otherTyped = other as DeleteIncomeConversionIncomeConversionDelete;
    return id == otherTyped.id;
    
  }
  @override
  int get hashCode => id.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['id'] = nativeToJson<String>(id);
    return json;
  }

  DeleteIncomeConversionIncomeConversionDelete({
    required this.id,
  });
}

@immutable
class DeleteIncomeConversionData {
  final DeleteIncomeConversionIncomeConversionDelete? incomeConversion_delete;
  DeleteIncomeConversionData.fromJson(dynamic json):
  
  incomeConversion_delete = json['incomeConversion_delete'] == null ? null : DeleteIncomeConversionIncomeConversionDelete.fromJson(json['incomeConversion_delete']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final DeleteIncomeConversionData otherTyped = other as DeleteIncomeConversionData;
    return incomeConversion_delete == otherTyped.incomeConversion_delete;
    
  }
  @override
  int get hashCode => incomeConversion_delete.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    if (incomeConversion_delete != null) {
      json['incomeConversion_delete'] = incomeConversion_delete!.toJson();
    }
    return json;
  }

  DeleteIncomeConversionData({
    this.incomeConversion_delete,
  });
}

@immutable
class DeleteIncomeConversionVariables {
  final String id;
  @Deprecated('fromJson is deprecated for Variable classes as they are no longer required for deserialization.')
  DeleteIncomeConversionVariables.fromJson(Map<String, dynamic> json):
  
  id = nativeFromJson<String>(json['id']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final DeleteIncomeConversionVariables otherTyped = other as DeleteIncomeConversionVariables;
    return id == otherTyped.id;
    
  }
  @override
  int get hashCode => id.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['id'] = nativeToJson<String>(id);
    return json;
  }

  DeleteIncomeConversionVariables({
    required this.id,
  });
}

