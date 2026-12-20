// Allergies and medical conditions the app checks every food against
// (see services/dietary_checker.dart).

/// Common food allergens. Each one is a tag in data/food_tags.dart.
enum Allergen { peanut, treeNut, shellfish, fish, egg, dairy, soy, gluten, sesame }

extension AllergenLabel on Allergen {
  String get label => switch (this) {
        Allergen.peanut => 'Peanuts',
        Allergen.treeNut => 'Tree nuts',
        Allergen.shellfish => 'Shellfish',
        Allergen.fish => 'Fish',
        Allergen.egg => 'Egg',
        Allergen.dairy => 'Milk / dairy',
        Allergen.soy => 'Soy',
        Allergen.gluten => 'Gluten / wheat',
        Allergen.sesame => 'Sesame',
      };

  /// Short words used in alerts, e.g. "Contains shellfish".
  String get shortLabel => switch (this) {
        Allergen.peanut => 'peanuts',
        Allergen.treeNut => 'tree nuts',
        Allergen.shellfish => 'shellfish',
        Allergen.fish => 'fish',
        Allergen.egg => 'egg',
        Allergen.dairy => 'dairy',
        Allergen.soy => 'soy',
        Allergen.gluten => 'gluten',
        Allergen.sesame => 'sesame',
      };
}

/// Health conditions that change which foods are a good idea.
enum MedicalCondition { diabetes, highBloodPressure, highCholesterol, kidneyDisease }

extension MedicalConditionLabel on MedicalCondition {
  String get label => switch (this) {
        MedicalCondition.diabetes => 'Diabetes / pre-diabetes',
        MedicalCondition.highBloodPressure => 'High blood pressure',
        MedicalCondition.highCholesterol => 'High cholesterol',
        MedicalCondition.kidneyDisease => 'Kidney disease',
      };
}

/// Stores a set of enum values as "a,b,c" text in SQLite.
String encodeEnumSet<T extends Enum>(Iterable<T> values) =>
    values.map((v) => v.name).join(',');

/// Reads "a,b,c" text back. Unknown names are skipped, so removing an enum
/// value later never breaks an old profile.
Set<T> decodeEnumSet<T extends Enum>(Object? text, List<T> all) {
  if (text is! String || text.trim().isEmpty) return <T>{};
  final byName = {for (final v in all) v.name: v};
  return {
    for (final part in text.split(','))
      if (byName[part.trim()] != null) byName[part.trim()]!,
  };
}
