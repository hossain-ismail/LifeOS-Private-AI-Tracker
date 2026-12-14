import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import 'accounts_table.dart';

part 'account_dao.g.dart';

/// Database access for accounts. It knows rows, not the domain entity.
@DriftAccessor(tables: [Accounts])
class AccountDao extends DatabaseAccessor<AppDatabase>
    with _$AccountDaoMixin {
  AccountDao(super.attachedDatabase);

  /// Accounts that were not deleted, in the order the user sees them.
  SimpleSelectStatement<$AccountsTable, AccountRow> _alive({
    required bool includeArchived,
  }) => select(accounts)
    ..where(
      (row) =>
          row.deletedAt.isNull() &
          (includeArchived ? const Constant(true) : row.archived.equals(false)),
    )
    ..orderBy([
      (row) => OrderingTerm.asc(row.sortOrder),
      (row) => OrderingTerm.asc(row.createdAt),
    ]);

  Future<List<AccountRow>> all({bool includeArchived = true}) =>
      _alive(includeArchived: includeArchived).get();

  Stream<List<AccountRow>> watchAll({bool includeArchived = true}) =>
      _alive(includeArchived: includeArchived).watch();

  Future<AccountRow?> byId(String id) =>
      (select(accounts)
            ..where((row) => row.id.equals(id) & row.deletedAt.isNull()))
          .getSingleOrNull();

  /// The next free position at the end of the list.
  Future<int> nextSortOrder() async {
    final maxOrder = accounts.sortOrder.max();
    final result = await (selectOnly(
      accounts,
    )..addColumns([maxOrder])).map((r) => r.read(maxOrder)).getSingle();
    return (result ?? -1) + 1;
  }

  Future<void> insertRow(AccountsCompanion row) => into(accounts).insert(row);

  Future<void> updateRow(String id, AccountsCompanion changes) =>
      (update(accounts)..where((row) => row.id.equals(id))).write(
        changes.copyWith(updatedAt: Value(DateTime.now().toUtc())),
      );

  Future<void> softDelete(String id) =>
      (update(accounts)..where((row) => row.id.equals(id))).write(
        AccountsCompanion(
          deletedAt: Value(DateTime.now().toUtc()),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );
}
