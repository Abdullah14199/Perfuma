import '../../domain/entities/product_entity.dart';

/// Free, offline, rule-based advisor that answers common questions about a
/// product in Arabic or English. Used when the Claude API is unavailable
/// (no key / no credits / no internet) so the chatbot always works.
class ProductLocalAdvisor {
  final ProductEntity product;
  ProductLocalAdvisor(this.product);

  static final _arabicChars = RegExp(r'[؀-ۿ]');

  String answer(String question) {
    final q = question.toLowerCase();
    final isArabic = _arabicChars.hasMatch(question);

    // Checked before season: "بالليل"/"الصبح"/"سهرة" are more specific than "امتى"
    if (_matches(q, const [
      'الصبح', 'صباح', 'نهار', 'بالليل', 'ليل', 'مساء', 'سهرة', 'سهره',
      'حفلات','مناسبات', 'حفلة', 'حفله', 'بارتي', 'شغل', 'جامعة', 'خروجة', 'خروجه', 'مناسبة',
      'morning', 'night', 'evening', 'party', 'midnight', 'daytime',
      'office', 'work', 'occasion', 'date'
    ])) {
      return _bestTimeAnswer(isArabic);
    }
    if (_matches(q, const [
      'امتى', 'امتي', 'متى', 'الوقت', 'موسم', 'فصل', 'صيف', 'شتا', 'شتاء',
      'ربيع', 'خريف', 'when', 'season', 'summer', 'winter', 'time'
    ])) {
      return _seasonAnswer(isArabic);
    }
    // Checked before strength: duration words like "ثبات"/"last" belong here
    if (_matches(q, const [
      'يدوم', 'بيقعد', 'يقعد', 'بيدوم', 'ثبات', 'ساعة', 'ساعه', 'ساعات',
      'قد ايه', 'قد إيه', 'مدة', 'مده',
      'how long', 'hours', 'longevity', 'last', 'duration', 'stay'
    ])) {
      return _longevityAnswer(isArabic);
    }
    if (_matches(q, const [
      'قوي', 'قوى', 'خفيف', 'فواح', 'ثابت', 'فوحان', 'تخين', 'تقيل',
      'strong', 'light', 'strength', 'intensity', 'sillage', 'projection'
    ])) {
      return _strengthAnswer(isArabic);
    }
    if (_matches(q, const [
      'بيتكون', 'نوتات', 'نوته', 'نوتة', 'مكونات', 'ريحه', 'ريحة', 'رائحة', 'روائح',
      'notes', 'note', 'ingredients', 'smell', 'scent', 'accords'
    ])) {
      return _notesAnswer(isArabic);
    }
    if (_matches(q, const [
      'كام', 'بكام', 'سعر', 'تمن', 'ثمن', 'price', 'cost', 'much', 'expensive'
    ])) {
      return _priceAnswer(isArabic);
    }
    if (_matches(q, const [
      'حجم', 'مل', 'زجاجة', 'عبوة', 'size', 'volume', 'ml', 'bottle', 'big', 'small'
    ])) {
      return _volumeAnswer(isArabic);
    }
    if (_matches(q, const [
      'لمين', 'رجالي', 'حريمي', 'نسائي', 'رجال', 'نساء', 'بنات', 'ولا بنت',
      'gender', 'men', 'women', 'man', 'woman', 'unisex', 'who'
    ])) {
      return _genderAnswer(isArabic);
    }
    if (_matches(q, const [
      'متوفر', 'متاح', 'موجود', 'اشتري', 'اطلب', 'stock', 'available', 'buy', 'order'
    ])) {
      return _stockAnswer(isArabic);
    }
    if (_matches(q, const [
      'تقييم', 'كويس', 'حلو', 'رأي', 'اراء', 'آراء', 'rating', 'review', 'good', 'opinion'
    ])) {
      return _ratingAnswer(isArabic);
    }
    if (_matches(q, const [
      'ماركة', 'براند', 'شركة', 'صنع', 'brand', 'made', 'company'
    ])) {
      return _brandAnswer(isArabic);
    }
    if (_matches(q, const [
      'ايه', 'إيه', 'وصف', 'معلومات', 'كلمني', 'قولي', 'عرفني',
      'what', 'describe', 'tell', 'about', 'info', 'details'
    ])) {
      return _descriptionAnswer(isArabic);
    }
    if (_matches(q, const [
      'مرحبا', 'هلا', 'السلام', 'ازيك', 'صباح', 'مساء',
      'hello', 'hi', 'hey', 'salam'
    ])) {
      return isArabic
          ? 'أهلاً بيك! اسألني أي حاجة عن ${product.name} — السعر، الموسم المناسب، الحجم، أو التقييم.'
          : 'Hello! Ask me anything about ${product.name} — price, best season, size, or rating.';
    }

    // Question mentions the perfume/product but didn't match an intent →
    // give a short summary + hint at what can be asked
    if (_isAboutPerfume(q)) {
      return isArabic
          ? '${product.name} من ${product.brand} — عطر ${product.category} مناسب لـ${_genderAr()} في ${_seasonAr()}. '
              'ممكن تسألني عن السعر، الحجم، التقييم، أو أي تفاصيل تانية.'
          : '${product.name} by ${product.brand} is a ${product.category} fragrance for ${product.gender.toLowerCase()}, best in ${product.season.toLowerCase()}. '
              'You can ask me about the price, size, rating, or any other details.';
    }

    // Off-topic question → politely refuse
    return isArabic ? 'لا استطيع الرد عن هذا' : "I can't answer about it";
  }

  bool _isAboutPerfume(String q) {
    final productWords = const [
      'عطر', 'برفان', 'بيرفيوم', 'برفيوم', 'البرفيوم', 'المنتج', 'ده', 'دي', 'هذا',
      'perfume', 'fragrance', 'scent', 'product', 'this', 'it'
    ];
    if (_matches(q, productWords)) return true;
    // Also match if the question contains the product or brand name
    final name = product.name.toLowerCase();
    final brand = product.brand.toLowerCase();
    return q.contains(name) || q.contains(brand);
  }

  bool _matches(String q, List<String> keywords) =>
      keywords.any((k) => q.contains(k));

  String _bestTimeAnswer(bool ar) {
    final t = product.bestTime.toLowerCase();
    if (ar) {
      switch (t) {
        case 'morning':
          return '${product.name} مثالي للصبح والنهار ☀️ — ريحته منعشة تبدأ بيها يومك.';
        case 'night':
          return '${product.name} مثالي بالليل 🌙 — ريحته أعمق وأنسب للمساء والخروجات الليلية.';
        case 'party':
          return '${product.name} مثالي للسهرات والحفلات 🎉 — عطر مميز يلفت الانتباه في المناسبات.';
        default:
          return '${product.name} مناسب لأي وقت — الصبح، بالليل، أو حتى في السهرات.';
      }
    }
    switch (t) {
      case 'morning':
        return '${product.name} is perfect for mornings and daytime ☀️ — a fresh scent to start your day.';
      case 'night':
        return '${product.name} is perfect for nighttime 🌙 — a deeper scent best for evenings and nights out.';
      case 'party':
        return '${product.name} is perfect for parties 🎉 — a statement scent that stands out at special occasions.';
      default:
        return '${product.name} works any time — morning, night, or even at parties.';
    }
  }

  String _seasonAnswer(bool ar) {
    final s = product.season.toLowerCase();
    if (ar) {
      switch (s) {
        case 'summer':
          return 'ممكن تحطه في الصيف ☀️ — ${product.name} عطر منعش مثالي للجو الحر.';
        case 'winter':
          return 'ممكن تحطه في الشتاء ❄️ — ${product.name} عطر دافئ مثالي للجو البارد.';
        case 'spring':
          return 'ممكن تحطه في الربيع 🌸 — ${product.name} مثالي لجو الربيع المعتدل.';
        case 'autumn':
        case 'fall':
          return 'ممكن تحطه في الخريف 🍂 — ${product.name} مثالي لجو الخريف.';
        default:
          return 'ممكن تحطه في أي وقت من السنة — ${product.name} مناسب لكل الفصول.';
      }
    }
    switch (s) {
      case 'summer':
        return 'You can wear it in summer ☀️ — ${product.name} is a fresh scent perfect for hot weather.';
      case 'winter':
        return 'You can wear it in winter ❄️ — ${product.name} is a warm scent perfect for cold weather.';
      case 'spring':
        return 'You can wear it in spring 🌸 — ${product.name} suits mild spring weather perfectly.';
      case 'autumn':
      case 'fall':
        return 'You can wear it in autumn 🍂 — ${product.name} suits fall weather perfectly.';
      default:
        return 'You can wear it any time of year — ${product.name} works for all seasons.';
    }
  }

  String _longevityAnswer(bool ar) {
    final range = product.longevityRange;
    return ar
        ? '${product.name} بيقعد على الجلد من $range ساعات تقريباً ⏱️ — '
            'بس خد بالك إن المدة بتختلف من شخص لشخص حسب طبيعة البشرة والجو.'
        : '${product.name} lasts about $range hours on skin ⏱️ — '
            'keep in mind it varies from person to person depending on skin type and weather.';
  }

  String _strengthAnswer(bool ar) {
    final s = product.strength.toLowerCase();
    if (ar) {
      switch (s) {
        case 'strong':
          return '${product.name} عطر قوي وفواح 💪 — ثباته عالي ورائحته واضحة، رشة واحدة تكفي.';
        case 'light':
          return '${product.name} عطر خفيف ولطيف 🌿 — مناسب للاستخدام اليومي ومش مزعج لحد.';
        default:
          return '${product.name} فوحانه متوسط — لا هو تقيل ولا خفيف، مناسب لمعظم المناسبات.';
      }
    }
    switch (s) {
      case 'strong':
        return '${product.name} is a strong, long-lasting fragrance 💪 — high sillage, one spray goes a long way.';
      case 'light':
        return '${product.name} is a light, subtle fragrance 🌿 — perfect for everyday wear without being overpowering.';
      default:
        return '${product.name} has a moderate strength — not too heavy, not too light, great for most occasions.';
    }
  }

  String _notesAnswer(bool ar) {
    final hasNotes = product.topNotes.isNotEmpty ||
        product.middleNotes.isNotEmpty ||
        product.baseNotes.isNotEmpty;
    if (!hasNotes) {
      return ar
          ? 'تفاصيل النوتات مش متسجلة لـ${product.name}، لكن وصفه: ${product.description}'
          : 'Note details aren\'t listed for ${product.name}, but here\'s its description: ${product.description}';
    }
    final parts = <String>[];
    if (ar) {
      if (product.topNotes.isNotEmpty) {
        parts.add('النوتات العليا: ${product.topNotes.join('، ')}');
      }
      if (product.middleNotes.isNotEmpty) {
        parts.add('نوتات القلب: ${product.middleNotes.join('، ')}');
      }
      if (product.baseNotes.isNotEmpty) {
        parts.add('النوتات الأساسية: ${product.baseNotes.join('، ')}');
      }
      return 'مكونات ${product.name}:\n${parts.join('\n')}';
    }
    if (product.topNotes.isNotEmpty) {
      parts.add('Top notes: ${product.topNotes.join(', ')}');
    }
    if (product.middleNotes.isNotEmpty) {
      parts.add('Middle notes: ${product.middleNotes.join(', ')}');
    }
    if (product.baseNotes.isNotEmpty) {
      parts.add('Base notes: ${product.baseNotes.join(', ')}');
    }
    return '${product.name} notes:\n${parts.join('\n')}';
  }

  String _priceAnswer(bool ar) => ar
      ? 'سعر ${product.name} هو ${product.price.toStringAsFixed(0)} جنيه (${product.volume}).'
      : '${product.name} costs LE ${product.price.toStringAsFixed(0)} (${product.volume}).';

  String _volumeAnswer(bool ar) => ar
      ? 'حجم العبوة ${product.volume}.'
      : 'The bottle size is ${product.volume}.';

  String _genderAnswer(bool ar) => ar
      ? '${product.name} مناسب لـ${_genderAr()}.'
      : '${product.name} is made for ${product.gender.toLowerCase() == 'unisex' ? 'everyone (unisex)' : product.gender.toLowerCase()}.';

  String _stockAnswer(bool ar) {
    if (product.inStock) {
      return ar
          ? 'أيوه، ${product.name} متوفر دلوقتي ✅ تقدر تضيفه للسلة على طول.'
          : 'Yes, ${product.name} is in stock ✅ You can add it to your cart right away.';
    }
    return ar
        ? 'للأسف ${product.name} غير متوفر حالياً 😔 جرب تشوف باقي منتجاتنا.'
        : 'Sorry, ${product.name} is currently out of stock 😔 Check out our other products.';
  }

  String _ratingAnswer(bool ar) {
    if (product.rating <= 0) {
      return ar
          ? 'لسه مفيش تقييمات لـ${product.name} — كن أول من يجربه!'
          : 'No ratings yet for ${product.name} — be the first to try it!';
    }
    return ar
        ? 'تقييم ${product.name} هو ${product.rating} من 5 ⭐ بناءً على ${product.reviewCount} تقييم.'
        : '${product.name} is rated ${product.rating}/5 ⭐ based on ${product.reviewCount} reviews.';
  }

  String _brandAnswer(bool ar) => ar
      ? '${product.name} من إنتاج ${product.brand}.'
      : '${product.name} is made by ${product.brand}.';

  String _descriptionAnswer(bool ar) => ar
      ? '${product.name} من ${product.brand}: ${product.description}'
      : '${product.name} by ${product.brand}: ${product.description}';

  String _genderAr() {
    switch (product.gender) {
      case 'Women':
        return 'النساء';
      case 'Men':
        return 'الرجال';
      default:
        return 'الجنسين';
    }
  }

  String _seasonAr() {
    switch (product.season.toLowerCase()) {
      case 'summer':
        return 'الصيف';
      case 'winter':
        return 'الشتاء';
      case 'spring':
        return 'الربيع';
      case 'autumn':
      case 'fall':
        return 'الخريف';
      default:
        return 'كل الفصول';
    }
  }

  String _categoryAr() => product.category;
}
