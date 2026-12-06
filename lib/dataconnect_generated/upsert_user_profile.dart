part of 'expense_tracker.dart';

class UpsertUserProfileVariablesBuilder {
  Optional<String> _displayName = Optional.optional(nativeFromJson, nativeToJson);
  double defaultDailyRate;
  String displayCurrency;

  final FirebaseDataConnect _dataConnect;
  UpsertUserProfileVariablesBuilder displayName(String? t) {
   _displayName.value = t;
   return this;
  }

  UpsertUserProfileVariablesBuilder(this._dataConnect, {required  this.defaultDailyRate,required  this.displayCurrency,});
  Deserializer<UpsertUserProfileData> dataDeserializer = (dynamic json)  => UpsertUserProfileData.fromJson(jsonDecode(json));
  Serializer<UpsertUserProfileVariables> varsSerializer = (UpsertUserProfileVariables vars) => jsonEncode(vars.toJson());
  Future<OperationResult<UpsertUserProfileData, UpsertUserProfileVariables>> execute() {
    return ref().execute();
  }

  MutationRef<UpsertUserProfileData, UpsertUserProfileVariables> ref() {
    UpsertUserProfileVariables vars= UpsertUserProfileVariables(displayName: _displayName,defaultDailyRate: defaultDailyRate,displayCurrency: displayCurrency,);
    return _dataConnect.mutation("UpsertUserProfile", dataDeserializer, varsSerializer, vars);
  }
}

@immutable
class UpsertUserProfileUserUpsert {
  final String uid;
  UpsertUserProfileUserUpsert.fromJson(dynamic json):
  
  uid = nativeFromJson<String>(json['uid']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final UpsertUserProfileUserUpsert otherTyped = other as UpsertUserProfileUserUpsert;
    return uid == otherTyped.uid;
    
  }
  @override
  int get hashCode => uid.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['uid'] = nativeToJson<String>(uid);
    return json;
  }

  UpsertUserProfileUserUpsert({
    required this.uid,
  });
}

@immutable
class UpsertUserProfileData {
  final UpsertUserProfileUserUpsert user_upsert;
  UpsertUserProfileData.fromJson(dynamic json):
  
  user_upsert = UpsertUserProfileUserUpsert.fromJson(json['user_upsert']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final UpsertUserProfileData otherTyped = other as UpsertUserProfileData;
    return user_upsert == otherTyped.user_upsert;
    
  }
  @override
  int get hashCode => user_upsert.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['user_upsert'] = user_upsert.toJson();
    return json;
  }

  UpsertUserProfileData({
    required this.user_upsert,
  });
}

@immutable
class UpsertUserProfileVariables {
  late final Optional<String>displayName;
  final double defaultDailyRate;
  final String displayCurrency;
  @Deprecated('fromJson is deprecated for Variable classes as they are no longer required for deserialization.')
  UpsertUserProfileVariables.fromJson(Map<String, dynamic> json):
  
  defaultDailyRate = nativeFromJson<double>(json['defaultDailyRate']),
  displayCurrency = nativeFromJson<String>(json['displayCurrency']) {
  
  
    displayName = Optional.optional(nativeFromJson, nativeToJson);
    displayName.value = json['displayName'] == null ? null : nativeFromJson<String>(json['displayName']);
  
  
  
  }
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final UpsertUserProfileVariables otherTyped = other as UpsertUserProfileVariables;
    return displayName == otherTyped.displayName && 
    defaultDailyRate == otherTyped.defaultDailyRate && 
    displayCurrency == otherTyped.displayCurrency;
    
  }
  @override
  int get hashCode => Object.hashAll([displayName.hashCode, defaultDailyRate.hashCode, displayCurrency.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    if(displayName.state == OptionalState.set) {
      json['displayName'] = displayName.toJson();
    }
    json['defaultDailyRate'] = nativeToJson<double>(defaultDailyRate);
    json['displayCurrency'] = nativeToJson<String>(displayCurrency);
    return json;
  }

  UpsertUserProfileVariables({
    required this.displayName,
    required this.defaultDailyRate,
    required this.displayCurrency,
  });
}

