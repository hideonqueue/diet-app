/// What is usually in each starter food, used for allergy, diet and health
/// alerts (see services/dietary_checker.dart).
///
/// IMPORTANT: these describe the TYPICAL hawker version of each dish. Recipes
/// differ between stalls, so the app always tells users to check with the
/// stall when they have a serious allergy.
///
/// Tags:
///   Allergens: peanut, treeNut, shellfish, fish, egg, dairy, soy, gluten, sesame
///   Meat:      pork, lard, beef, chicken, duck, mutton, meat (meat of some kind)
///   Health:    highSodium, highSugar
///   Other:     coconut, varies (ingredients change a lot between stalls)
///
/// Foods not in this list (for example ones added from an AI estimate) get
/// their tags from words in their name instead (see [tagsFromName]).
const Map<String, Set<String>> foodTags = {
  'Chicken rice': {'chicken', 'soy', 'sesame', 'highSodium'},
  'Nasi lemak': {'chicken', 'fish', 'egg', 'peanut', 'shellfish', 'coconut', 'highSodium'},
  'Laksa': {'shellfish', 'fish', 'egg', 'soy', 'coconut', 'highSodium'},
  'Char kway teow': {'pork', 'lard', 'shellfish', 'fish', 'egg', 'soy', 'gluten', 'highSodium'},
  'Bak chor mee': {'pork', 'fish', 'gluten', 'soy', 'highSodium'},
  'Wanton noodles': {'pork', 'egg', 'gluten', 'soy', 'sesame', 'highSodium'},
  'Mee goreng': {'meat', 'egg', 'shellfish', 'gluten', 'soy', 'highSodium'},
  'Roti prata (plain)': {'gluten', 'dairy'},
  'Kaya toast': {'gluten', 'egg', 'dairy', 'coconut', 'highSugar'},
  'Soft-boiled egg': {'egg', 'soy'},
  'Teh tarik': {'dairy', 'highSugar'},
  'Kopi (with milk and sugar)': {'dairy'},
  'White rice': {},
  'Brown rice': {},
  'Roasted chicken rice': {'chicken', 'soy', 'sesame', 'highSodium'},
  'Duck rice': {'duck', 'soy', 'highSodium'},
  'Char siew rice': {'pork', 'soy', 'highSodium'},
  'Chicken biryani': {'chicken', 'dairy', 'treeNut'},
  'Economy rice (1 meat, 2 veg)': {'meat', 'soy', 'highSodium', 'varies'},
  'Egg fried rice': {'egg', 'soy'},
  'Chicken porridge': {'chicken', 'soy', 'sesame'},
  'Hokkien mee': {'pork', 'lard', 'shellfish', 'egg', 'gluten', 'highSodium'},
  'Mee rebus': {'shellfish', 'egg', 'peanut', 'gluten', 'soy', 'highSodium'},
  'Mee siam': {'shellfish', 'egg', 'peanut', 'soy', 'highSodium'},
  'Lor mee': {'pork', 'fish', 'egg', 'gluten', 'soy', 'highSodium'},
  'Fishball noodles (soup)': {'fish', 'gluten', 'soy', 'highSodium'},
  'Prawn noodle soup': {'shellfish', 'pork', 'gluten', 'highSodium'},
  'Beef hor fun': {'beef', 'egg', 'soy', 'highSodium'},
  'Ban mian': {'pork', 'fish', 'egg', 'gluten', 'soy', 'highSodium'},
  'Yong tau foo (soup, with noodles)': {'fish', 'soy', 'gluten', 'highSodium', 'varies'},
  'Instant noodles': {'gluten', 'soy', 'highSodium'},
  'Spaghetti bolognese': {'beef', 'gluten', 'dairy'},
  'Bak kut teh': {'pork', 'soy', 'highSodium'},
  'Sliced fish bee hoon soup': {'fish', 'dairy', 'highSodium'},
  'Roti prata (egg)': {'gluten', 'egg', 'dairy'},
  'Roti john': {'meat', 'gluten', 'egg', 'highSodium'},
  'Murtabak (chicken)': {'chicken', 'gluten', 'egg', 'dairy'},
  'Toast with butter': {'gluten', 'dairy'},
  'Oatmeal (cooked)': {'gluten'},
  'White bread': {'gluten', 'soy'},
  'Hard-boiled egg': {'egg'},
  'Fried egg': {'egg'},
  'Curry puff': {'chicken', 'gluten', 'egg'},
  'Popiah': {'gluten', 'egg', 'peanut', 'shellfish', 'soy'},
  'Chicken satay (with sauce)': {'chicken', 'peanut', 'highSodium', 'highSugar'},
  'Chwee kueh': {'soy'},
  'Ondeh ondeh': {'coconut', 'highSugar'},
  'Ang ku kueh': {'peanut', 'highSugar'},
  'Spring roll (vegetable)': {'gluten', 'soy'},
  'Pineapple tart': {'gluten', 'dairy', 'egg', 'highSugar'},
  'Potato chips': {'highSodium'},
  'Chicken curry': {'chicken', 'coconut'},
  'Sweet and sour pork': {'pork', 'gluten', 'egg', 'highSugar'},
  'Chicken cutlet': {'chicken', 'gluten', 'egg'},
  'Grilled chicken breast': {'chicken'},
  'Steamed fish': {'fish', 'soy'},
  'Sambal stingray': {'fish', 'shellfish', 'highSodium'},
  'Tofu (firm)': {'soy'},
  'Stir-fried vegetables': {'shellfish', 'soy'},
  'Sambal kangkong': {'shellfish', 'highSodium'},
  'Mixed salad (no dressing)': {},
  'Apple': {},
  'Banana': {},
  'Orange': {},
  'Papaya': {},
  'Watermelon': {},
  'Mango': {},
  'Pineapple': {},
  'Kopi O (with sugar)': {},
  'Kopi O kosong (no sugar)': {},
  'Teh (with milk and sugar)': {'dairy'},
  'Teh O (with sugar)': {},
  'Milo (hot)': {'dairy', 'gluten', 'highSugar'},
  'Milo dinosaur': {'dairy', 'gluten', 'highSugar'},
  'Soya bean milk (with sugar)': {'soy', 'highSugar'},
  'Sugarcane juice': {'highSugar'},
  'Bubble milk tea': {'dairy', 'highSugar'},
  'Iced lemon tea': {'highSugar'},
  'Orange juice': {'highSugar'},
  'Canned soft drink': {'highSugar'},
  'Milk (full cream)': {'dairy'},
  'Chendol': {'coconut', 'highSugar'},
  'Ice kachang': {'dairy', 'peanut', 'highSugar'},
  'Bubur cha cha': {'coconut', 'highSugar'},
  'Tau huay (soybean pudding)': {'soy', 'highSugar'},
  'Ice cream': {'dairy', 'egg', 'highSugar'},
  'Plain yogurt': {'dairy'},
  'Cheeseburger': {'beef', 'dairy', 'gluten', 'sesame'},
  'French fries (small)': {'highSodium'},
  'Pizza slice': {'gluten', 'dairy', 'varies'},
  'Fried chicken drumstick': {'chicken', 'gluten'},
  'Salmon sushi (nigiri)': {'fish'},
};

/// Words in a food's name that suggest a tag. Used for foods that are not
/// in [foodTags], and to understand the "other foods to avoid" text.
const Map<String, List<String>> tagKeywords = {
  'pork': ['pork', 'char siew', 'char siu', 'bak kut', 'bak chor', 'siew yoke', 'bacon', 'ham', 'lap cheong', 'luncheon'],
  'lard': ['lard'],
  'beef': ['beef', 'burger'],
  'chicken': ['chicken', 'ayam'],
  'duck': ['duck'],
  'mutton': ['mutton', 'lamb', 'kambing'],
  'shellfish': ['prawn', 'shrimp', 'crab', 'cockle', 'lala', 'clam', 'oyster', 'squid', 'sotong', 'lobster', 'mussel', 'scallop', 'shellfish', 'belacan', 'hae bee', 'har cheong'],
  'fish': ['fish', 'salmon', 'tuna', 'ikan', 'stingray', 'otah', 'anchov', 'bilis', 'sardine', 'cod', 'mackerel'],
  'egg': ['egg', 'omelette', 'kaya', 'mayo'],
  'dairy': ['milk', 'cheese', 'butter', 'cream', 'yogurt', 'yoghurt', 'ghee', 'dairy', 'lactose'],
  'peanut': ['peanut', 'satay', 'groundnut'],
  'treeNut': ['cashew', 'almond', 'walnut', 'pistachio', 'hazelnut', 'pecan', 'tree nut', 'macadamia'],
  'soy': ['soy', 'soya', 'tofu', 'tau kwa', 'tau pok', 'tempeh', 'edamame', 'tau huay'],
  'gluten': ['bread', 'toast', 'noodle', 'mee', 'pasta', 'spaghetti', 'prata', 'roti', 'bun', 'wheat', 'gluten', 'flour', 'pizza'],
  'sesame': ['sesame'],
};

/// Tags guessed from words in [name], e.g. "Chilli crab" -> {shellfish}.
Set<String> tagsFromName(String name) {
  // "eggplant" is a vegetable, not egg.
  final lower = name.toLowerCase().replaceAll('eggplant', 'brinjal');
  bool has(String word) =>
      RegExp('\\b${RegExp.escape(word)}').hasMatch(lower);
  return {
    for (final entry in tagKeywords.entries)
      if (entry.value.any(has)) entry.key,
  };
}

/// The tags for a food: the hand-checked list for starter foods, otherwise
/// a guess from the name.
Set<String> tagsForFood(String name) => foodTags[name] ?? tagsFromName(name);
