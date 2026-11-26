/// Sample category tree shown ONLY while the live `fetch_category.php` returns
/// nothing (or cannot be reached). As soon as categories exist on the server,
/// the real ones are used automatically — nothing to switch off.
///
/// Same JSON shape as the API (`pc_*` keys). Ids start with `mock_` so taps on
/// a sample category run a product search by name instead of a category id.
library;

const _tree = <String, Map<String, List<String>>>{
  'Fashion': {
    'Men': ['T-Shirts', 'Shirts', 'Jeans', 'Trousers', 'Kurtas', 'Jackets'],
    'Women': ['Sarees', 'Kurtis', 'Dresses', 'Tops', 'Lehengas', 'Jeans'],
    'Footwear': ['Sneakers', 'Sandals', 'Formal Shoes', 'Heels', 'Slippers'],
    'Accessories': ['Watches', 'Bags', 'Wallets', 'Sunglasses', 'Belts', 'Jewellery'],
  },
  'Mobiles': {
    'Smartphones': ['Android Phones', 'iPhones', '5G Phones', 'Feature Phones'],
    'Mobile Accessories': ['Chargers', 'Power Banks', 'Cases & Covers', 'Screen Guards', 'Cables'],
    'Wearables': ['Smart Watches', 'Fitness Bands', 'Earbuds'],
  },
  'Electronics': {
    'Audio': ['Headphones', 'Bluetooth Speakers', 'Soundbars', 'Earphones'],
    'Computers': ['Laptops', 'Keyboards', 'Mouse', 'Monitors', 'Printers'],
    'Cameras': ['DSLR', 'Action Cameras', 'Tripods', 'Memory Cards'],
  },
  'Beauty': {
    'Makeup': ['Lipstick', 'Foundation', 'Kajal & Eyeliner', 'Nail Polish'],
    'Skin Care': ['Face Wash', 'Moisturiser', 'Sunscreen', 'Serums'],
    'Hair Care': ['Shampoo', 'Hair Oil', 'Conditioner', 'Hair Dryers'],
    'Fragrances': ['Perfumes', 'Deodorants', 'Attar'],
  },
  'Home': {
    'Kitchen': ['Cookware', 'Dinner Sets', 'Storage', 'Water Bottles'],
    'Decor': ['Wall Decor', 'Clocks', 'Showpieces', 'Lighting'],
    'Furnishing': ['Bedsheets', 'Curtains', 'Cushions', 'Towels'],
    'Bath': ['Bathroom Shelves', 'Toothbrush Holders', 'Bath Mats'],
  },
  'Appliances': {
    'Large Appliances': ['Televisions', 'Refrigerators', 'Washing Machines', 'Air Conditioners'],
    'Small Appliances': ['Mixer Grinders', 'Irons', 'Kettles', 'Air Fryers', 'Fans'],
  },
  'Toys': {
    'Kids Toys': ['Soft Toys', 'Remote Control Toys', 'Puzzles', 'Board Games'],
    'Baby Care': ['Diapers', 'Baby Bath', 'Feeding Bottles'],
  },
  'Food & Health': {
    'Health': ['Vitamins', 'Protein Supplements', 'Joint Care', 'Ayurveda'],
    'Grocery': ['Dry Fruits', 'Tea & Coffee', 'Snacks', 'Spices'],
  },
  'Sports & Fitness': {
    'Fitness': ['Yoga Mats', 'Dumbbells', 'Resistance Bands', 'Gym Bags'],
    'Sports': ['Cricket', 'Badminton', 'Football', 'Cycling'],
  },
  'Books & Media': {
    'Books': ['Fiction', 'Self Help', 'Exam Preparation', 'Children Books'],
    'Stationery': ['Notebooks', 'Pens', 'Art Supplies'],
  },
  'Furniture': {
    'Living Room': ['Sofas', 'Coffee Tables', 'TV Units', 'Bean Bags'],
    'Bedroom': ['Beds', 'Wardrobes', 'Mattresses'],
    'Office': ['Office Chairs', 'Study Tables'],
  },
  'Auto Accessories': {
    'Car': ['Car Covers', 'Car Chargers', 'Car Perfumes', 'Seat Covers'],
    'Bike': ['Helmets', 'Bike Covers', 'Riding Gloves'],
  },
};

List<Map<String, dynamic>> mockCategories() {
  final out = <Map<String, dynamic>>[];
  var n = 0;
  Map<String, dynamic> row(String name, String parent) => {
        'pc_id': 'mock_${++n}',
        'pc_p_id': parent,
        'pc_name': name,
        'pc_url': name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-'),
        'pc_status': '1',
        'pc_photo': null,
        'pc_cat_id': null,
        'pc_return': '1',
      };
  _tree.forEach((top, subs) {
    final t = row(top, '0');
    out.add(t);
    subs.forEach((sub, leaves) {
      final s = row(sub, t['pc_id'] as String);
      out.add(s);
      for (final leaf in leaves) {
        out.add(row(leaf, s['pc_id'] as String));
      }
    });
  });
  return out;
}
