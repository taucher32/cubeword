import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Play Store değerlendirme penceresini oyuncunun iyi bir anında, seyrek ister.
/// Pencerenin gerçekten gösterilip gösterilmeyeceğine Play'in kendi kotası karar verir.
class ReviewService {
  static const String _lastAskKey = 'review_last_ask_ms';
  static const Duration _cooldown = Duration(days: 30);

  static Future<void> maybeRequest() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now().millisecondsSinceEpoch;
      final last = prefs.getInt(_lastAskKey) ?? 0;
      if (now - last < _cooldown.inMilliseconds) return;

      final review = InAppReview.instance;
      if (!await review.isAvailable()) return;
      await prefs.setInt(_lastAskKey, now);
      await review.requestReview();
    } catch (_) {
      // Değerlendirme isteği oyunu asla bozmamalı (plugin yok, Play Store yok vb.)
    }
  }
}
