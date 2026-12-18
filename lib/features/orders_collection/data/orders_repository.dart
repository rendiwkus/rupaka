import '../../../core/config/supabase_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../models/order_model.dart';
import 'orders_collection_helpers.dart';

/// Repository Pesanan Masuk kreator & verifikasi transaksi via RPC atomik (T21–T22).
class OrdersRepository {
  const OrdersRepository();

  /// Mengambil daftar pesanan yang masuk ke kreator, lengkap dengan metadata karya,
  /// pembeli, dan Signed URL sementara (5 menit) untuk bukti transfer.
  Future<List<OrderModel>> fetchIncomingOrders(String creatorId) async {
    final rows = await SupabaseConfig.client
        .from('orders')
        .select(
          '*, artworks(title, license_type, status, preview_url), '
          'buyer:profiles!orders_buyer_id_fkey(full_name, username)',
        )
        .eq('creator_id', creatorId)
        .order('created_at', ascending: false);

    final parsed = rows
        .map((row) => OrderModel.fromJson(Map<String, dynamic>.from(row)))
        .toList();

    return Future.wait(
      parsed.map((order) async {
        final proofFuture = createOptionalSignedUrl(
          order.paymentProofUrl,
          expiresIn: AppConstants.paymentProofSignedUrlSeconds,
        );
        final previewFuture = createOptionalSignedUrl(
          order.artworkPreviewUrl,
          expiresIn: AppConstants.previewSignedUrlSeconds,
        );
        final results = await Future.wait([proofFuture, previewFuture]);
        return order.copyWith(
          paymentProofSignedUrl: results[0],
          previewSignedUrl: results[1],
        );
      }),
    );
  }

  /// Menyetujui pesanan secara atomik via RPC `approve_rupaka_order`.
  /// Menerbitkan kode lisensi `RPK-YYYY-XXXXXX`, dan khusus lisensi `exclusive`
  /// otomatis mengubah karya menjadi `sold_out` serta menolak order pending lain.
  Future<OrderModel> approveOrder(String orderId) async {
    final response = await SupabaseConfig.client.rpc<dynamic>(
      'approve_rupaka_order',
      params: {'p_order_id': orderId},
    );
    return _parseSingleOrderResponse(response);
  }

  /// Menolak pesanan via RPC `reject_rupaka_order` dengan alasan wajib 5–500 karakter.
  Future<OrderModel> rejectOrder(String orderId, String reason) async {
    final trimmed = reason.trim();
    if (trimmed.length < AppConstants.minRejectionReasonLength ||
        trimmed.length > maxRejectionReasonLength) {
      throw ArgumentError(
        'Alasan penolakan wajib diisi '
        '${AppConstants.minRejectionReasonLength}–$maxRejectionReasonLength karakter.',
      );
    }

    final response = await SupabaseConfig.client.rpc<dynamic>(
      'reject_rupaka_order',
      params: {
        'p_order_id': orderId,
        'p_reason': trimmed,
      },
    );
    return _parseSingleOrderResponse(response);
  }

  String mapErrorMessage(Object error) {
    return mapSupabaseFeatureError(
      error,
      fallback: 'Terjadi kendala saat memproses pesanan. Silakan coba lagi.',
      permissionMessage:
          'Anda tidak memiliki izin untuk memverifikasi pesanan ini.',
    );
  }

  OrderModel _parseSingleOrderResponse(dynamic response) {
    if (response is Map) {
      return OrderModel.fromJson(Map<String, dynamic>.from(response));
    }
    if (response is List && response.isNotEmpty && response.first is Map) {
      return OrderModel.fromJson(
        Map<String, dynamic>.from(response.first as Map),
      );
    }
    throw StateError('Respon server tidak valid saat memperbarui pesanan.');
  }
}
