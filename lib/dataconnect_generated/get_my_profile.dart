part of 'expense_tracker.dart';

class GetMyProfileVariablesBuilder {
  
  final FirebaseDataConnect _dataConnect;
  GetMyProfileVariablesBuilder(this._dataConnect, );
  Deserializer<GetMyProfileData> dataDeserializer = (dynamic json)  => GetMyProfileData.fromJson(jsonDecode(json));
  
  Future<QueryResult<GetMyProfileData, void>> execute() {
    return ref().execute();
  }

  QueryRef<GetMyProfileData, void> ref() {
    
    return _dataConnect.query("GetMyProfile", dataDeserializer, emptySerializer, null);
  }
}

@immutable
class GetMyProfileUser {
  final String uid;
  final String? displayName;
  final double defaultDailyRate;
  final String displayCurrency;
  final Timestamp createdAt;
  final Timestamp updatedAt;
  GetMyProfileUser.fromJson(dynamic json):
  
  uid = nativeFromJson<String>(json['uid']),
  displayName = json['displayName'] == null ? null : nativeFromJson<String>(json['displayName']),
  defaultDailyRate = nativeFromJson<double>(json['defaultDailyRate']),
  displayCurrency = nativeFromJson<String>(json['displayCurrency']),
  createdAt = Timestamp.fromJson(json['createdAt']),
  updatedAt = Timestamp.fromJson(json['updatedAt']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final GetMyProfileUser otherTyped = other as GetMyProfileUser;
    return uid == otherTyped.uid && 
    displayName == otherTyped.displayName && 
    defaultDailyRate == otherTyped.defaultDailyRate && 
    displayCurrency == otherTyped.displayCurrency && 
    createdAt == otherTyped.createdAt && 
    updatedAt == otherTyped.updatedAt;
    
  }
  @override
  int get hashCode => Object.hashAll([uid.hashCode, displayName.hashCode, defaultDailyRate.hashCode, displayCurrency.hashCode, createdAt.hashCode, updatedAt.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['uid'] = nativeToJson<String>(uid);
    if (displayName != null) {
      json['displayName'] = nativeToJson<String?>(displayName);
    }
    json['defaultDailyRate'] = nativeToJson<double>(defaultDailyRate);
    json['displayCurrency'] = nativeToJson<String>(displayCurrency);
    json['createdAt'] = createdAt.toJson();
    json['updatedAt'] = updatedAt.toJson();
    return json;
  }

  GetMyProfileUser({
    required this.uid,
    this.displayName,
    required this.defaultDailyRate,
    required this.displayCurrency,
    required this.createdAt,
    required this.updatedAt,
  });
}

@immutable
class GetMyProfileData {
  final GetMyProfileUser? user;
  GetMyProfileData.fromJson(dynamic json):
  
  user = json['user'] == null ? null : GetMyProfileUser.fromJson(json['user']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final GetMyProfileData otherTyped = other as GetMyProfileData;
    return user == otherTyped.user;
    
  }
  @override
  int get hashCode => user.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    if (user != null) {
      json['user'] = user!.toJson();
    }
    return json;
  }

  GetMyProfileData({
    this.user,
  });
}

