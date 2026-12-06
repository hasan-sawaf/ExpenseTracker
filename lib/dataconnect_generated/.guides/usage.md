# Basic Usage

```dart
ExpenseTrackerConnector.instance.UpsertUserProfile(upsertUserProfileVariables).execute();
ExpenseTrackerConnector.instance.CreateTransaction(createTransactionVariables).execute();
ExpenseTrackerConnector.instance.UpdateTransaction(updateTransactionVariables).execute();
ExpenseTrackerConnector.instance.DeleteTransaction(deleteTransactionVariables).execute();
ExpenseTrackerConnector.instance.AddIncomeConversion(addIncomeConversionVariables).execute();
ExpenseTrackerConnector.instance.DeleteIncomeConversion(deleteIncomeConversionVariables).execute();
ExpenseTrackerConnector.instance.GetMyProfile().execute();
ExpenseTrackerConnector.instance.ListMyTransactions().execute();
ExpenseTrackerConnector.instance.ListMyTransactionsInRange(listMyTransactionsInRangeVariables).execute();
ExpenseTrackerConnector.instance.GetTransactionById(getTransactionByIdVariables).execute();

```

## Optional Fields

Some operations may have optional fields. In these cases, the Flutter SDK exposes a builder method, and will have to be set separately.

Optional fields can be discovered based on classes that have `Optional` object types.

This is an example of a mutation with an optional field:

```dart
await ExpenseTrackerConnector.instance.UpsertUserProfile({ ... })
.displayName(...)
.execute();
```

Note: the above example is a mutation, but the same logic applies to query operations as well. Additionally, `createMovie` is an example, and may not be available to the user.

