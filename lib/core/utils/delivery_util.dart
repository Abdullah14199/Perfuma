class DeliveryUtil {
  static const double cairoFee = 50.0;
  static const double outsideCairoFee = 120.0;

  static const List<String> _cairoKeywords = [
    'cairo', 'القاهرة', 'giza', 'الجيزة', 'heliopolis',
    'nasr city', 'مدينة نصر', 'maadi', 'المعادي',
    'zamalek', 'الزمالك', 'dokki', 'الدقي',
    'mohandessin', 'المهندسين', 'new cairo', 'القاهرة الجديدة',
    'october', 'أكتوبر', 'sheikh zayed', 'الشيخ زايد',
  ];

  static bool isCairo(String address) {
    final addr = address.toLowerCase().trim();
    if (_cairoKeywords.any((k) => addr.contains(k))) return true;
    final m = RegExp(r'^(-?\d+\.?\d*),\s*(-?\d+\.?\d*)$').firstMatch(addr);
    if (m != null) {
      final lat = double.tryParse(m.group(1)!);
      final lng = double.tryParse(m.group(2)!);
      if (lat != null && lng != null) {
        return lat >= 29.75 && lat <= 30.35 && lng >= 30.75 && lng <= 31.75;
      }
    }
    return false;
  }

  static double feeFor(String address) =>
      isCairo(address) ? cairoFee : outsideCairoFee;
}
