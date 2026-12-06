# expense_tracker_dataconnect SDK

## Installation
```sh
flutter pub get firebase_data_connect
flutterfire configure
```
For more information, see [Flutter for Firebase installation documentation](https://firebase.google.com/docs/data-connect/flutter-sdk#use-core).

## Data Connect instance
Each connector creates a static class, with an instance of the `DataConnect` class that can be used to connect to your Data Connect backend and call operations.

### Connecting to the emulator

```dart
String host = 'localhost'; // or your host name
int port = 9399; // or your port number
ExpenseTrackerConnector.instance.dataConnect.useDataConnectEmulator(host, port);
```

You can also call queries and mutations by using the connector class.
## Queries

### GetMyProfile
#### Required Arguments
```dart
// No required arguments
ExpenseTrackerConnector.instance.getMyProfile().execute();
```



#### Return Type
`execute()` returns a `QueryResult<GetMyProfileData, void>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

/// Result of a query request. Created to hold extra variables in the future.
class QueryResult<Data, Variables> extends OperationResult<Data, Variables> {
  QueryResult(super.dataConnect, super.data, super.ref);
}

final result = await ExpenseTrackerConnector.instance.getMyProfile();
GetMyProfileData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
final ref = ExpenseTrackerConnector.instance.getMyProfile().ref();
ref.execute();

ref.subscribe(...);
```


### ListMyTransactions
#### Required Arguments
```dart
// No required arguments
ExpenseTrackerConnector.instance.listMyTransactions().execute();
```



#### Return Type
`execute()` returns a `QueryResult<ListMyTransactionsData, void>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

/// Result of a query request. Created to hold extra variables in the future.
class QueryResult<Data, Variables> extends OperationResult<Data, Variables> {
  QueryResult(super.dataConnect, super.data, super.ref);
}

final result = await ExpenseTrackerConnector.instance.listMyTransactions();
ListMyTransactionsData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
final ref = ExpenseTrackerConnector.instance.listMyTransactions().ref();
ref.execute();

ref.subscribe(...);
```


### ListMyTransactionsInRange
#### Required Arguments
```dart
Timestamp startDate = ...;
Timestamp endDate = ...;
ExpenseTrackerConnector.instance.listMyTransactionsInRange(
  startDate: startDate,
  endDate: endDate,
).execute();
```



#### Return Type
`execute()` returns a `QueryResult<ListMyTransactionsInRangeData, ListMyTransactionsInRangeVariables>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

/// Result of a query request. Created to hold extra variables in the future.
class QueryResult<Data, Variables> extends OperationResult<Data, Variables> {
  QueryResult(super.dataConnect, super.data, super.ref);
}

final result = await ExpenseTrackerConnector.instance.listMyTransactionsInRange(
  startDate: startDate,
  endDate: endDate,
);
ListMyTransactionsInRangeData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
Timestamp startDate = ...;
Timestamp endDate = ...;

final ref = ExpenseTrackerConnector.instance.listMyTransactionsInRange(
  startDate: startDate,
  endDate: endDate,
).ref();
ref.execute();

ref.subscribe(...);
```


### GetTransactionById
#### Required Arguments
```dart
String id = ...;
ExpenseTrackerConnector.instance.getTransactionById(
  id: id,
).execute();
```



#### Return Type
`execute()` returns a `QueryResult<GetTransactionByIdData, GetTransactionByIdVariables>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

/// Result of a query request. Created to hold extra variables in the future.
class QueryResult<Data, Variables> extends OperationResult<Data, Variables> {
  QueryResult(super.dataConnect, super.data, super.ref);
}

final result = await ExpenseTrackerConnector.instance.getTransactionById(
  id: id,
);
GetTransactionByIdData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
String id = ...;

final ref = ExpenseTrackerConnector.instance.getTransactionById(
  id: id,
).ref();
ref.execute();

ref.subscribe(...);
```

## Mutations

### UpsertUserProfile
#### Required Arguments
```dart
double defaultDailyRate = ...;
String displayCurrency = ...;
ExpenseTrackerConnector.instance.upsertUserProfile(
  defaultDailyRate: defaultDailyRate,
  displayCurrency: displayCurrency,
).execute();
```

#### Optional Arguments
We return a builder for each query. For UpsertUserProfile, we created `UpsertUserProfileBuilder`. For queries and mutations with optional parameters, we return a builder class.
The builder pattern allows Data Connect to distinguish between fields that haven't been set and fields that have been set to null. A field can be set by calling its respective setter method like below:
```dart
class UpsertUserProfileVariablesBuilder {
  ...
 
  UpsertUserProfileVariablesBuilder displayName(String? t) {
   _displayName.value = t;
   return this;
  }

  ...
}
ExpenseTrackerConnector.instance.upsertUserProfile(
  defaultDailyRate: defaultDailyRate,
  displayCurrency: displayCurrency,
)
.displayName(displayName)
.execute();
```

#### Return Type
`execute()` returns a `OperationResult<UpsertUserProfileData, UpsertUserProfileVariables>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

final result = await ExpenseTrackerConnector.instance.upsertUserProfile(
  defaultDailyRate: defaultDailyRate,
  displayCurrency: displayCurrency,
);
UpsertUserProfileData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
double defaultDailyRate = ...;
String displayCurrency = ...;

final ref = ExpenseTrackerConnector.instance.upsertUserProfile(
  defaultDailyRate: defaultDailyRate,
  displayCurrency: displayCurrency,
).ref();
ref.execute();
```


### CreateTransaction
#### Required Arguments
```dart
String title = ...;
TransactionType type = ...;
double amount = ...;
CurrencyCode currency = ...;
double exchangeRate = ...;
double amountUsd = ...;
double amountSyp = ...;
TransactionCategory category = ...;
Timestamp date = ...;
String notes = ...;
ExpenseTrackerConnector.instance.createTransaction(
  title: title,
  type: type,
  amount: amount,
  currency: currency,
  exchangeRate: exchangeRate,
  amountUsd: amountUsd,
  amountSyp: amountSyp,
  category: category,
  date: date,
  notes: notes,
).execute();
```



#### Return Type
`execute()` returns a `OperationResult<CreateTransactionData, CreateTransactionVariables>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

final result = await ExpenseTrackerConnector.instance.createTransaction(
  title: title,
  type: type,
  amount: amount,
  currency: currency,
  exchangeRate: exchangeRate,
  amountUsd: amountUsd,
  amountSyp: amountSyp,
  category: category,
  date: date,
  notes: notes,
);
CreateTransactionData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
String title = ...;
TransactionType type = ...;
double amount = ...;
CurrencyCode currency = ...;
double exchangeRate = ...;
double amountUsd = ...;
double amountSyp = ...;
TransactionCategory category = ...;
Timestamp date = ...;
String notes = ...;

final ref = ExpenseTrackerConnector.instance.createTransaction(
  title: title,
  type: type,
  amount: amount,
  currency: currency,
  exchangeRate: exchangeRate,
  amountUsd: amountUsd,
  amountSyp: amountSyp,
  category: category,
  date: date,
  notes: notes,
).ref();
ref.execute();
```


### UpdateTransaction
#### Required Arguments
```dart
String id = ...;
String title = ...;
TransactionType type = ...;
double amount = ...;
CurrencyCode currency = ...;
double exchangeRate = ...;
double amountUsd = ...;
double amountSyp = ...;
TransactionCategory category = ...;
Timestamp date = ...;
String notes = ...;
ExpenseTrackerConnector.instance.updateTransaction(
  id: id,
  title: title,
  type: type,
  amount: amount,
  currency: currency,
  exchangeRate: exchangeRate,
  amountUsd: amountUsd,
  amountSyp: amountSyp,
  category: category,
  date: date,
  notes: notes,
).execute();
```



#### Return Type
`execute()` returns a `OperationResult<UpdateTransactionData, UpdateTransactionVariables>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

final result = await ExpenseTrackerConnector.instance.updateTransaction(
  id: id,
  title: title,
  type: type,
  amount: amount,
  currency: currency,
  exchangeRate: exchangeRate,
  amountUsd: amountUsd,
  amountSyp: amountSyp,
  category: category,
  date: date,
  notes: notes,
);
UpdateTransactionData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
String id = ...;
String title = ...;
TransactionType type = ...;
double amount = ...;
CurrencyCode currency = ...;
double exchangeRate = ...;
double amountUsd = ...;
double amountSyp = ...;
TransactionCategory category = ...;
Timestamp date = ...;
String notes = ...;

final ref = ExpenseTrackerConnector.instance.updateTransaction(
  id: id,
  title: title,
  type: type,
  amount: amount,
  currency: currency,
  exchangeRate: exchangeRate,
  amountUsd: amountUsd,
  amountSyp: amountSyp,
  category: category,
  date: date,
  notes: notes,
).ref();
ref.execute();
```


### DeleteTransaction
#### Required Arguments
```dart
String id = ...;
ExpenseTrackerConnector.instance.deleteTransaction(
  id: id,
).execute();
```



#### Return Type
`execute()` returns a `OperationResult<DeleteTransactionData, DeleteTransactionVariables>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

final result = await ExpenseTrackerConnector.instance.deleteTransaction(
  id: id,
);
DeleteTransactionData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
String id = ...;

final ref = ExpenseTrackerConnector.instance.deleteTransaction(
  id: id,
).ref();
ref.execute();
```


### AddIncomeConversion
#### Required Arguments
```dart
String transactionId = ...;
double usdAmount = ...;
double exchangeRate = ...;
BigInt sypAmount = ...;
Timestamp date = ...;
String notes = ...;
ExpenseTrackerConnector.instance.addIncomeConversion(
  transactionId: transactionId,
  usdAmount: usdAmount,
  exchangeRate: exchangeRate,
  sypAmount: sypAmount,
  date: date,
  notes: notes,
).execute();
```



#### Return Type
`execute()` returns a `OperationResult<AddIncomeConversionData, AddIncomeConversionVariables>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

final result = await ExpenseTrackerConnector.instance.addIncomeConversion(
  transactionId: transactionId,
  usdAmount: usdAmount,
  exchangeRate: exchangeRate,
  sypAmount: sypAmount,
  date: date,
  notes: notes,
);
AddIncomeConversionData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
String transactionId = ...;
double usdAmount = ...;
double exchangeRate = ...;
BigInt sypAmount = ...;
Timestamp date = ...;
String notes = ...;

final ref = ExpenseTrackerConnector.instance.addIncomeConversion(
  transactionId: transactionId,
  usdAmount: usdAmount,
  exchangeRate: exchangeRate,
  sypAmount: sypAmount,
  date: date,
  notes: notes,
).ref();
ref.execute();
```


### DeleteIncomeConversion
#### Required Arguments
```dart
String id = ...;
ExpenseTrackerConnector.instance.deleteIncomeConversion(
  id: id,
).execute();
```



#### Return Type
`execute()` returns a `OperationResult<DeleteIncomeConversionData, DeleteIncomeConversionVariables>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

final result = await ExpenseTrackerConnector.instance.deleteIncomeConversion(
  id: id,
);
DeleteIncomeConversionData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
String id = ...;

final ref = ExpenseTrackerConnector.instance.deleteIncomeConversion(
  id: id,
).ref();
ref.execute();
```

