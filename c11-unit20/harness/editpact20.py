"""editpact20.py PACT.json WHAT - Course 11 unit 20: a hand edit of the pact file, one place, asserted to occur exactly once.
  field   the body's key "mealType" becomes "mealKind" (its type rule still names $.mealType)
  name    the body's exact value "name": "Ravi" becomes "Meera"
  value   the body's example "mealType": "VEG" becomes "NON_VEG" (a field the client matches by type)"""
import sys
p, w = sys.argv[1:3]; t = open(p, encoding="utf-8").read()
a, b = {"field": ('"mealType": "VEG"', '"mealKind": "VEG"'), "name": ('"name": "Ravi",\n            "price', '"name": "Meera",\n            "price'),
        "value": ('"mealType": "VEG"', '"mealType": "NON_VEG"')}[w]
if t.count(a) != 1: sys.exit(f"editpact20: anchor count {t.count(a)}")
open(p, "w", encoding="utf-8").write(t.replace(a, b)); print(f"hand edit '{w}': one place changed in the pact file")
