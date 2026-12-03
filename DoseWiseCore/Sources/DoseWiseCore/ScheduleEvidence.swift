public enum ScheduleEvidence {
  public static func frequencies(in labelText: String) -> Set<DoseFrequency> {
    let text = padded(labelText)
    let everyFewHours =
      /\b(?:every|q|toutes les|aux|chaque) \d+(?: (?:to|or|a|ou))?(?: \d+)? (?:hours?|hrs?|h|heures?)\b/
    let stated = Set(frequencyPhrases.filter { contains(text, $0.value) }.keys)
      .union(text.contains(everyFewHours) ? [.everyFewHours] : [])
    return stated.isEmpty && contains(text, dailyPhrases) ? [.onceDaily] : stated
  }

  public static func mealTimings(in labelText: String) -> Set<MealTiming> {
    let text = padded(labelText)
    return Set(mealPhrases.filter { contains(text, $0.value) }.keys)
  }

  private static func padded(_ text: String) -> String {
    " \(LabelNormalizer.normalize(text)) "
  }

  private static func contains(_ text: String, _ phrases: [String]) -> Bool {
    phrases.contains { text.contains(" \($0) ") }
  }

  private static func normalized(_ table: [String]) -> [String] {
    table.map(LabelNormalizer.normalize)
  }

  private static let frequencyPhrases: [DoseFrequency: [String]] = [
    .onceDaily: normalized([
      "once daily", "once a day", "once per day", "once every day", "one time daily",
      "one time a day", "1 time daily", "1 time a day", "1 time per day", "q.d.", "qd", "od",
      "une fois par jour", "1 fois par jour",
    ]),
    .twiceDaily: normalized([
      "twice daily", "twice a day", "twice per day", "two times daily", "two times a day",
      "2 times daily", "2 times a day", "2 times per day", "morning and evening",
      "morning and night", "b.i.d.", "bid", "deux fois par jour", "2 fois par jour",
      "matin et soir",
    ]),
    .threeTimesDaily: normalized([
      "three times daily", "three times a day", "three times per day", "3 times daily",
      "3 times a day", "3 times per day", "t.i.d.", "tid", "trois fois par jour",
      "3 fois par jour",
    ]),
    .fourTimesDaily: normalized([
      "four times daily", "four times a day", "four times per day", "4 times daily",
      "4 times a day", "4 times per day", "q.i.d.", "qid", "quatre fois par jour",
      "4 fois par jour",
    ]),
    .weekly: normalized([
      "once a week", "once weekly", "once per week", "one time a week", "1 time a week",
      "1 time per week", "weekly", "every week", "each week", "une fois par semaine",
      "1 fois par semaine", "chaque semaine", "toutes les semaines",
    ]),
    .asNeeded: normalized([
      "as needed", "when needed", "if needed", "as required", "when required", "p.r.n.", "prn",
      "au besoin", "si besoin", "si nécessaire", "lorsque nécessaire",
    ]),
  ]

  private static let dailyPhrases = normalized([
    "daily", "every day", "each day", "a day", "per day", "every morning", "each morning",
    "in the morning", "every evening", "in the evening", "every night", "at night", "at bedtime",
    "q.h.s.", "qhs", "par jour", "chaque jour", "tous les jours", "le matin", "le soir",
    "au coucher",
  ])

  private static let mealPhrases: [MealTiming: [String]] = [
    .withFood: normalized([
      "with food", "with meals", "with a meal", "with breakfast", "with lunch", "with dinner",
      "with supper", "avec de la nourriture", "avec nourriture", "avec des aliments",
      "avec les repas", "avec un repas", "avec le repas", "aux repas", "en mangeant",
      "pendant le repas", "pendant les repas",
    ]),
    .beforeFood: normalized([
      "before food", "before meals", "before a meal", "before eating", "before breakfast",
      "before lunch", "before dinner", "before supper", "avant les repas", "avant le repas",
      "avant un repas", "avant de manger", "avant le déjeuner", "avant le dîner",
      "avant le souper",
    ]),
    .afterFood: normalized([
      "after food", "after meals", "after a meal", "after eating", "after breakfast",
      "after lunch", "after dinner", "after supper", "après les repas", "après le repas",
      "après un repas", "après avoir mangé", "après le déjeuner", "après le dîner",
      "après le souper",
    ]),
    .onEmptyStomach: normalized(["empty stomach", "estomac vide", "à jeun"]),
  ]
}
