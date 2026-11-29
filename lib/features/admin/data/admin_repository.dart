import '../../../core/network/api_client.dart';
import '../../booking/domain/booking_order.dart';

class AdminRepository {
  AdminRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  Future<Map<String, dynamic>> fetchOverview() async {
    final response = await _apiClient.request('/admin/overview');
    return Map<String, dynamic>.from(response.data as Map);
  }

  /// Every [name] funnel event on business day [date] (`yyyy-MM-dd`), newest
  /// first, with the user, salon and service each row refers to.
  Future<List<Map<String, dynamic>>> fetchAnalyticsEventDetails({
    required String name,
    required String date,
  }) async {
    final data = await _apiClient.requestAllPages(
      '/admin/analytics/events',
      queryParameters: {'name': name, 'date': date},
    );
    return data.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  Future<Map<String, dynamic>> fetchAd() async {
    final response = await _apiClient.request('/admin/ad');
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> saveAd({
    required String imageUrl,
    required String link,
    required bool enabled,
    String? fileName,
    String? base64Data,
  }) async {
    if (base64Data != null && base64Data.isNotEmpty) {
      imageUrl = await _uploadImage(fileName ?? 'ad.jpeg', base64Data);
    }
    final response = await _apiClient.request(
      '/admin/ad',
      method: 'PATCH',
      data: {'imageUrl': imageUrl, 'link': link, 'enabled': enabled},
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> fetchCouponCampaign() async {
    final response = await _apiClient.request(
      '/admin/campaigns/new-user-registration',
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> saveCouponCampaign(
    Map<String, dynamic> campaign,
  ) async {
    final payload = Map<String, dynamic>.from(campaign);
    final imageData = payload.remove('promotionImageData') as String?;
    final fileName = payload.remove('promotionImageFileName') as String?;
    if (imageData != null && imageData.isNotEmpty) {
      payload['promotionImageUrl'] = await _uploadImage(
        fileName ?? 'coupon-promotion.jpeg',
        imageData,
      );
    }
    final response = await _apiClient.request(
      '/admin/campaigns/new-user-registration',
      method: 'PATCH',
      data: payload,
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<String> _uploadImage(String fileName, String base64Data) async {
    final uploads = await _apiClient.uploadBase64Images(
      type: 'public',
      signingPath: '/admin/uploads/sign',
      images: [(fileName: fileName, base64Data: base64Data)],
    );
    final url = uploads.single['url'] as String?;
    if (url == null || url.isEmpty) throw StateError('图片上传地址无效');
    return url;
  }

  Future<List<String>> fetchBusinessDistricts() async {
    final response = await _apiClient.request('/admin/business-districts');
    return List<String>.from(response.data as List);
  }

  Future<List<Map<String, dynamic>>> fetchMerchants() async {
    final data = await _apiClient.requestAllPages(
      '/admin/merchants',
      queryParameters: {'view': 'summary'},
    );
    return data.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  Future<Map<String, dynamic>> fetchMerchant(String id) async {
    final response = await _apiClient.request('/admin/merchants/$id');
    return Map<String, dynamic>.from((response.data as Map)['merchant'] as Map);
  }

  /// Name, phone and address of every salon, keyed by `salonId`, for order
  /// tables. Much lighter than [fetchMerchants].
  Future<List<Map<String, dynamic>>> fetchSalonContacts() async {
    final data = await _apiClient.requestAllPages('/admin/salon-contacts');
    return data.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  /// One row per published service with a promotion request, carrying its
  /// `merchantId` and `salonName`.
  Future<List<Map<String, dynamic>>> fetchServicePromotions() async {
    final response = await _apiClient.request('/admin/service-promotions');
    return (response.data as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<Map<String, dynamic>> createMerchant({
    required String username,
    required String displayName,
    required String password,
    required String salonId,
    required String deposit,
    required List<String> tags,
    String? businessDistrict,
  }) async {
    final response = await _apiClient.request(
      '/admin/merchants',
      method: 'POST',
      data: {
        'username': username,
        'displayName': displayName,
        'password': password,
        'salonId': salonId,
        'deposit': deposit,
        'tags': tags,
        'businessDistrict': ?businessDistrict,
      },
    );
    final data = Map<String, dynamic>.from(response.data as Map);
    return Map<String, dynamic>.from(data['user'] as Map);
  }

  Future<Map<String, dynamic>> updateMerchant({
    required String id,
    required String username,
    required String displayName,
    required String salonId,
    required String deposit,
    required List<String> tags,
    String? businessDistrict,
    String password = '',
  }) async {
    final response = await _apiClient.request(
      '/admin/merchants/$id',
      method: 'PATCH',
      data: {
        'username': username,
        'displayName': displayName,
        'salonId': salonId,
        'deposit': deposit,
        'tags': tags,
        'businessDistrict': ?businessDistrict,
        'password': password,
      },
    );
    final data = Map<String, dynamic>.from(response.data as Map);
    return Map<String, dynamic>.from(data['user'] as Map);
  }

  Future<void> deleteMerchant(String id) async {
    await _apiClient.request('/admin/merchants/$id', method: 'DELETE');
  }

  Future<Map<String, dynamic>> reviewMerchantLicense({
    required String id,
    required bool approve,
    String reason = '',
  }) async {
    final response = await _apiClient.request(
      '/admin/merchants/$id/license',
      method: 'PATCH',
      data: {'action': approve ? 'approve' : 'reject', 'reason': reason},
    );
    final data = Map<String, dynamic>.from(response.data as Map);
    return Map<String, dynamic>.from(data['merchant'] as Map);
  }

  Future<Map<String, dynamic>> reviewMerchantContent({
    required String id,
    required bool approve,
    String reason = '',
  }) async {
    final response = await _apiClient.request(
      '/admin/merchants/$id/content',
      method: 'PATCH',
      data: {'action': approve ? 'approve' : 'reject', 'reason': reason},
    );
    final data = Map<String, dynamic>.from(response.data as Map);
    return Map<String, dynamic>.from(data['merchant'] as Map);
  }

  Future<Map<String, dynamic>> reviewServicePromotion({
    required String merchantId,
    required String serviceId,
    required bool approve,
    String reason = '',
  }) async {
    final response = await _apiClient.request(
      '/admin/merchants/$merchantId/services/$serviceId/promotion',
      method: 'PATCH',
      data: {'action': approve ? 'approve' : 'reject', 'reason': reason},
    );
    final data = Map<String, dynamic>.from(response.data as Map);
    return Map<String, dynamic>.from(data['merchant'] as Map);
  }

  Future<Map<String, dynamic>> updateMerchantFeatured({
    required String id,
    required bool isFeatured,
  }) async {
    final response = await _apiClient.request(
      '/admin/merchants/$id/featured',
      method: 'PATCH',
      data: {'isFeatured': isFeatured},
    );
    final data = Map<String, dynamic>.from(response.data as Map);
    return Map<String, dynamic>.from(data['merchant'] as Map);
  }

  Future<Map<String, dynamic>> updateMerchantPublishStatus({
    required String id,
    required bool online,
  }) async {
    final response = await _apiClient.request(
      '/admin/merchants/$id/publish',
      method: 'PATCH',
      data: {'action': online ? 'online' : 'offline'},
    );
    final data = Map<String, dynamic>.from(response.data as Map);
    return Map<String, dynamic>.from(data['merchant'] as Map);
  }

  Future<List<Map<String, dynamic>>> fetchUsers() async {
    final data = await _apiClient.requestAllPages('/admin/users');
    return data.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  Future<Map<String, dynamic>> reviewUserAvatar({
    required String id,
    required bool approve,
    String reason = '',
  }) async {
    final response = await _apiClient.request(
      '/admin/users/$id/avatar',
      method: 'PATCH',
      data: {'action': approve ? 'approve' : 'reject', 'reason': reason},
    );
    final data = Map<String, dynamic>.from(response.data as Map);
    return Map<String, dynamic>.from(data['user'] as Map);
  }

  Future<List<BookingOrder>> fetchBookings() async {
    final data = await _apiClient.requestAllPages('/admin/bookings');
    return data
        .map(
          (item) =>
              BookingOrder.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<List<BookingOrder>> fetchNewBookings(String before) async {
    final orders = <BookingOrder>[];
    for (var page = 1; ; page++) {
      final response = await _apiClient.request(
        '/admin/new-bookings',
        queryParameters: {'before': before, 'page': page, 'limit': 100},
      );
      final items = response.data as List;
      orders.addAll(
        items.map(
          (item) =>
              BookingOrder.fromJson(Map<String, dynamic>.from(item as Map)),
        ),
      );
      final total = int.tryParse(response.headers.value('x-total-count') ?? '');
      if (items.length < 100 || (total != null && orders.length >= total)) {
        return orders;
      }
    }
  }

  Future<void> markNewBookingsViewed(String before) async {
    await _apiClient.request(
      '/admin/new-bookings/viewed',
      method: 'POST',
      data: {'before': before},
    );
  }

  Future<List<Map<String, dynamic>>> fetchUserImages() async {
    final data = await _apiClient.requestAllPages(
      '/admin/user-images',
      useTotal: false,
    );
    return data.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  Future<List<Map<String, dynamic>>> fetchUserComplaints() async {
    final data = await _apiClient.requestAllPages('/admin/complaints');
    return data.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  Future<void> handleUserComplaint(
    String bookingId,
    String response, {
    String? decision,
  }) async {
    await _apiClient.request(
      '/admin/complaints/${Uri.encodeComponent(bookingId)}',
      method: 'PATCH',
      data: {'response': response, 'decision': ?decision},
    );
  }

  Future<List<Map<String, dynamic>>> fetchBookingAppeals() async {
    final data = await _apiClient.requestAllPages('/admin/booking-appeals');
    return data.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  Future<void> handleBookingAppeal(
    String bookingId,
    String response, {
    required String decision,
  }) async {
    await _apiClient.request(
      '/admin/booking-appeals/$bookingId',
      method: 'PATCH',
      data: {'response': response, 'decision': decision},
    );
  }

  /// 小程序首页推荐模块（「你可能喜欢」）是否显示。
  Future<bool> fetchHomeRecommendationsEnabled() async {
    final response = await _apiClient.request('/admin/home-recommendations');
    return (response.data as Map)['enabled'] != false;
  }

  Future<bool> saveHomeRecommendationsEnabled(bool enabled) async {
    final response = await _apiClient.request(
      '/admin/home-recommendations',
      method: 'PATCH',
      data: {'enabled': enabled},
    );
    return (response.data as Map)['enabled'] != false;
  }

  Future<List<Map<String, dynamic>>> fetchSalonPosts() async {
    final data = await _apiClient.requestAllPages('/admin/salon-posts');
    return data.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  Future<void> manageSalonPost({
    required String id,
    required String action,
  }) async {
    await _apiClient.request(
      '/admin/salon-posts/$id',
      method: 'PATCH',
      data: {'action': action},
    );
  }

  Future<List<Map<String, dynamic>>> fetchSupportMessages() async {
    final data = await _apiClient.requestAllPages('/admin/support-messages');
    return data.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  Future<void> manageUserImage({
    required String bookingId,
    required String type,
    required String action,
  }) async {
    await _apiClient.request(
      '/admin/user-images',
      method: 'PATCH',
      data: {'bookingId': bookingId, 'type': type, 'action': action},
    );
  }
}
