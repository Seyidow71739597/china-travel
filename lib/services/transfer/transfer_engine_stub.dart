import 'transfer_core.dart';

/// Web: tam aktarım yok (yerel sunucu ve dosya klasörü yok).
class _Unsupported implements TransferEngine {
  @override
  bool get supported => false;
  @override
  Future<SendSession> send({required String app}) => throw UnsupportedError('transfer');
  @override
  Future<ReceiveSession> receiver() => throw UnsupportedError('transfer');
  @override
  Future<TransferSummary> localSummary() => throw UnsupportedError('transfer');
  @override
  Future<bool> recover() async => false;
}

TransferEngine createTransferEngine() => _Unsupported();
