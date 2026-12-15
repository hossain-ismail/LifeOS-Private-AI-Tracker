import 'meal.dart';

/// A food that ships with the app.
class BuiltInFood {
  const BuiltInFood(this.key, this.en, this.bn, [this.tags = const {}]);

  final String key;
  final String en;
  final String bn;
  final Set<FoodTag> tags;
}

/// A starter list of common foods (many of them Bangladeshi) with what kind
/// of food each is. The user can still type any other food.
abstract class FoodDictionary {
  static const List<BuiltInFood> all = [
    BuiltInFood('rice', 'Rice', 'ভাত', {FoodTag.highCarb}),
    BuiltInFood('dal', 'Dal', 'ডাল'),
    BuiltInFood('roti', 'Roti', 'রুটি', {FoodTag.highCarb}),
    BuiltInFood('paratha', 'Paratha', 'পরোটা', {
      FoodTag.fried,
      FoodTag.highCarb,
    }),
    BuiltInFood('khichuri', 'Khichuri', 'খিচুড়ি', {FoodTag.highCarb}),
    BuiltInFood('biryani', 'Biryani', 'বিরিয়ানি', {
      FoodTag.highSalt,
      FoodTag.highCarb,
      FoodTag.spicy,
    }),
    BuiltInFood('tehari', 'Tehari', 'তেহারি', {
      FoodTag.highSalt,
      FoodTag.highCarb,
      FoodTag.spicy,
    }),
    BuiltInFood('beef', 'Beef', 'গরুর মাংস', {FoodTag.redMeat, FoodTag.spicy}),
    BuiltInFood('mutton', 'Mutton', 'খাসির মাংস', {
      FoodTag.redMeat,
      FoodTag.spicy,
    }),
    BuiltInFood('chicken', 'Chicken', 'মুরগির মাংস', {FoodTag.spicy}),
    BuiltInFood('hilsa', 'Hilsa fish', 'ইলিশ মাছ'),
    BuiltInFood('fish', 'Fish', 'মাছ'),
    BuiltInFood('egg', 'Egg', 'ডিম'),
    BuiltInFood('vegetables', 'Vegetables', 'সবজি'),
    BuiltInFood('bhorta', 'Bhorta', 'ভর্তা', {FoodTag.spicy, FoodTag.highSalt}),
    BuiltInFood('pickle', 'Pickle', 'আচার', {FoodTag.highSalt, FoodTag.spicy}),
    BuiltInFood('chanachur', 'Chanachur', 'চানাচুর', {
      FoodTag.highSalt,
      FoodTag.fried,
    }),
    BuiltInFood('muri', 'Puffed rice', 'মুড়ি', {FoodTag.highCarb}),
    BuiltInFood('fuchka', 'Fuchka', 'ফুচকা', {FoodTag.spicy, FoodTag.highSalt}),
    BuiltInFood('singara', 'Singara', 'সিঙ্গারা', {FoodTag.fried}),
    BuiltInFood('sweets', 'Sweets', 'মিষ্টি', {FoodTag.highSugar}),
    BuiltInFood('sugar_tea', 'Tea with sugar', 'চিনি-চা', {
      FoodTag.highSugar,
      FoodTag.caffeine,
    }),
    BuiltInFood('tea', 'Tea', 'চা', {FoodTag.caffeine}),
    BuiltInFood('coffee', 'Coffee', 'কফি', {FoodTag.caffeine}),
    BuiltInFood('soft_drink', 'Soft drink', 'কোমল পানীয়', {
      FoodTag.highSugar,
      FoodTag.caffeine,
    }),
    BuiltInFood('milk', 'Milk', 'দুধ', {FoodTag.dairy}),
    BuiltInFood('yogurt', 'Yogurt', 'দই', {FoodTag.dairy}),
    BuiltInFood('fruit', 'Fruit', 'ফল'),
    BuiltInFood('banana', 'Banana', 'কলা'),
    BuiltInFood('mango', 'Mango', 'আম', {FoodTag.highSugar}),
    BuiltInFood('pitha', 'Pitha', 'পিঠা', {
      FoodTag.highSugar,
      FoodTag.highCarb,
    }),
    BuiltInFood('noodles', 'Noodles', 'নুডলস', {
      FoodTag.highCarb,
      FoodTag.highSalt,
    }),
    BuiltInFood('burger', 'Burger', 'বার্গার', {
      FoodTag.fried,
      FoodTag.highSalt,
    }),
    BuiltInFood('pizza', 'Pizza', 'পিৎজা', {FoodTag.highSalt, FoodTag.dairy}),
    BuiltInFood('french_fries', 'French fries', 'ফ্রেঞ্চ ফ্রাই', {
      FoodTag.fried,
      FoodTag.highSalt,
    }),
    BuiltInFood('fried_chicken', 'Fried chicken', 'ফ্রায়েড চিকেন', {
      FoodTag.fried,
      FoodTag.highSalt,
    }),
    BuiltInFood('bread', 'Bread', 'পাউরুটি', {FoodTag.highCarb}),
    BuiltInFood('biscuit', 'Biscuit', 'বিস্কুট', {FoodTag.highSugar}),
    BuiltInFood('chocolate', 'Chocolate', 'চকলেট', {
      FoodTag.highSugar,
      FoodTag.caffeine,
    }),
    BuiltInFood('ice_cream', 'Ice cream', 'আইসক্রিম', {
      FoodTag.highSugar,
      FoodTag.dairy,
    }),
    BuiltInFood('juice', 'Juice', 'জুস', {FoodTag.highSugar}),
    BuiltInFood('oats', 'Oats', 'ওটস', {FoodTag.highCarb}),
    BuiltInFood('salad', 'Salad', 'সালাদ'),
  ];

  static BuiltInFood? byKey(String? key) {
    if (key == null) return null;
    for (final f in all) {
      if (f.key == key) return f;
    }
    return null;
  }

  /// Foods whose English or Bengali name contains [query] (capitals ignored),
  /// in list order. An empty query matches nothing.
  static List<BuiltInFood> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return [
      for (final f in all)
        if (f.en.toLowerCase().contains(q) || f.bn.contains(q)) f,
    ];
  }
}
