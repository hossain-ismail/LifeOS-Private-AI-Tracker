/// What kind of place the money is in. Saved by name, so never rename a
/// value without a migration.
enum AccountType { cash, mobile, bank, other }

/// Whether a category is for money going out or coming in.
enum CategoryType { expense, income }
