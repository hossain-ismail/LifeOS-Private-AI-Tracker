import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import 'transactions_table.dart';

part 'transaction_dao.g.dart';

/// Database access for transactions. It knows rows, not the domain entity.
@DriftAccessor(tables: [Transactions, TransactionItems])
class TransactionDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionDaoMixin {
  TransactionDao(super.attachedDatabase);
}
