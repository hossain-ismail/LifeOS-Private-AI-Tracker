/// What kind of money movement a transaction is. Saved by name.
enum TransactionType { expense, income, transfer }

/// For the two rows of a transfer: money leaving an account or arriving in
/// another. Saved by name.
enum TransferDirection { outgoing, incoming }

/// Where a transaction came from. Saved by name.
enum TransactionSource { manual, aiChat, import }
