import Breaks.Places
import Printed.Steward

/-! What is lacking by a rule of the Steward's, with a switch at each place, and the cases as that
reads them. A rule is broken too, a part at a time. The cases are all written by hand: where one
of these ways to be wrong is noticed by none, it is said here why no record shows it. -/

variable [Xynolog.Broken]

copied "Xynolog/Steward/Words.lean" "Xynolog/Steward/Lacking.lean" then "Xynolog/Steward/Cases.lean"
  as Xynolog.Steward.ways

namespace Xynolog.Steward
open Lean (Json)

/-- What no record shows, and why. -/
def unseen : List (String × String) :=
  let ownText := "nothing is lacking of a file that is its own text, nor of one that has none"
  let itsContent := "what holds a content is a resource that the record has"
  [
    ("Steward.textual with `textSource c.mediaType = .decode` never so", ownText),
    ("Steward.text with `textSource c.mediaType = .derived` always so", ownText),
    ("Steward.resource with `a.resourceId = r` always so", itsContent),
    ("resource-text without `resource r`", itsContent),
    ("archived-text without `resource x`", itsContent)]

/-- Each way for a rule to be wrong in one part: without it, or with it denied where it is not, and
not where it is. -/
def wrongly (rule : StewardRule) : List (String × StewardRule) :=
  rule.where.zipIdx.flatMap fun (part, i) =>
    let word := ((Words.words.find? (·.2 = part.word)).map (·.1)).getD ""
    let written := " ".intercalate (word :: part.of)
    let turned := { part with not := if part.not = some true then none else some true }
    let (is, wrong) := if part.not = some true then ("¬ " ++ written, written)
      else (written, "¬ " ++ written)
    [ (s!"{rule.name} without `{is}`", { rule with «where» := rule.where.eraseIdx i }),
      (s!"{rule.name} with `{wrong}` for `{is}`", { rule with «where» := rule.where.set i turned }) ]

/-- How many ways there are to be wrong in one place, and which of them no case notices. -/
def unnoticed (rules cases registry types : Json) : Except String (Nat × List String) := do
  let rules := (← rules.getObjValAs? (List StewardRule) "rules") ++
    (← cases.getObjValAs? (List StewardRule) "rules")
  let sources ← sourcesOf registry
  let cases ← cases.getObjValAs? (List StewardRuleCase) "cases"
  let types ← types.getObjValAs? (List Json) "textSource"
  let notices (place : Nat) (rules : List StewardRule) : Bool :=
    let _ : Broken := ⟨place⟩
    (cases.any fun case => (differs sources rules case).isSome) ||
      types.any fun case => (sourceDiffers sources case).toOption != some none
  if notices 0 rules then throw "a case comes to something else: see lake exe check"
  let words := (ways.zipIdx 1).map fun (way, place) => (way.text, notices place rules)
  let parts := rules.flatMap fun rule => (wrongly rule).map fun (says, wrong) =>
    (says, notices 0 (rules.map fun its => if its.name = rule.name then wrong else its))
  let all := words ++ parts
  return (all.length, (all.filter (!·.2)).map (·.1))

end Xynolog.Steward
