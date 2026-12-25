import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:in_app_review/in_app_review.dart';

/// Opens the rating window of the app store.
abstract interface class ReviewService {
  /// Returns whether the store was asked. The store decides if it shows the
  /// window, and never tells.
  Future<bool> request();
}

class StoreReviewService implements ReviewService {
  const StoreReviewService();

  @override
  Future<bool> request() async {
    if (kIsWeb) return false;
    final review = InAppReview.instance;
    try {
      if (!await review.isAvailable()) return false;
      await review.requestReview();
      return true;
    } on PlatformException catch (e) {
      debugPrint('Cannot ask for a rating: $e');
      return false;
    } on MissingPluginException {
      return false; // Platform without a store.
    }
  }
}
