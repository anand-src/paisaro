// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
abstract class _$Ledger extends GeneratedDatabase {
  _$Ledger(QueryExecutor e) : super(e);
  $LedgerManager get managers => $LedgerManager(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [];
}

class $LedgerManager {
  final _$Ledger _db;
  $LedgerManager(this._db);
}
