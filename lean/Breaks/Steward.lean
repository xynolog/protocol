import Breaks.Places
import Printed.Steward

/-! What is lacking by a rule of the Steward's, with a switch at each place, and the cases as that
reads them. A rule is broken too, a part at a time, and so is a definition, which can be without one
of its ways as well. The cases are all written by hand: where one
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
  let saidBefore := "each rule says of what it is about that the resource holds it"
  [
    ("Steward.resource with `a.resourceId = r` always so", itsContent),
    ("Steward.decoded with `textSource c.mediaType = .decode` never so", ownText),
    ("textual without its `own`", ownText),
    ("text, at `own`, without `content r c`", saidBefore),
    ("text, at `read`, without `derived c`", "what has a text and is not its own has to be read"),
    ("silent, at `neither`, without `content r c`", saidBefore),
    ("read, at `as-it-is`, without `content b x`", saidBefore),
    ("resource-text without `resource r`", itsContent),
    ("archived-text without `resource x`", itsContent)]

/-- Each way for the parts of `of_` to be wrong in one: without it, or with it denied where it is not,
and not where it is. -/
def wrongParts (of_ : String) (parts : List StewardRulePart) : List (String × List StewardRulePart) :=
  parts.zipIdx.flatMap fun (part, i) =>
    let written := " ".intercalate (part.word :: part.of)
    let turned := { part with not := if part.not = some true then none else some true }
    let (is, wrong) := if part.not = some true then ("¬ " ++ written, written)
      else (written, "¬ " ++ written)
    [ (s!"{of_} without `{is}`", parts.eraseIdx i),
      (s!"{of_} with `{wrong}` for `{is}`", parts.set i turned) ]

def wrongRules (rule : StewardRule) : List (String × StewardRule) :=
  (wrongParts rule.name rule.where).map fun (says, parts) => (says, { rule with «where» := parts })

/-- Each way for a definition to be wrong in one of its ways: without it, or in a part of it. -/
def wrongDefinitions (its : StewardDefinition) : List (String × StewardDefinition) :=
  its.ways.zipIdx.flatMap fun (way, i) =>
    (s!"{its.word} without its `{way.name}`", { its with ways := its.ways.eraseIdx i }) ::
      (wrongParts s!"{its.word}, at `{way.name}`," way.where).map fun (says, parts) =>
        (says, { its with ways := its.ways.set i { way with «where» := parts } })

/-- `all`, each time with one of them wrong. -/
def oneWrong (wrong : α → List (String × α)) (all : List α) : List (String × List α) :=
  all.zipIdx.flatMap fun (its, i) => (wrong its).map fun (says, wrong) => (says, all.set i wrong)

/-- How many ways there are to be wrong in one place, and which of them no case notices. -/
def unnoticed (rules cases registry types : Json) : Except String (Nat × List String) := do
  let both (α : Type) [Lean.FromJson α] (name : String) : Except String (List α) :=
    return (← rules.getObjValAs? (List α) name) ++ (← cases.getObjValAs? (List α) name)
  let definitions ← both StewardDefinition "definitions"
  let rules ← both StewardRule "rules"
  let sources ← sourcesOf registry
  let cases ← cases.getObjValAs? (List StewardRuleCase) "cases"
  let types ← types.getObjValAs? (List Json) "textSource"
  let notices (place : Nat) (definitions : List StewardDefinition) (rules : List StewardRule) : Bool :=
    let _ : Broken := ⟨place⟩
    (cases.any fun case => (differs sources definitions rules case).isSome) ||
      types.any fun case => (sourceDiffers sources case).toOption != some none
  if notices 0 definitions rules then throw "a case comes to something else: see lake exe check"
  let all := (ways.zipIdx 1).map (fun (way, place) => (way.text, notices place definitions rules)) ++
    (oneWrong wrongDefinitions definitions).map (fun (says, wrong) => (says, notices 0 wrong rules)) ++
    (oneWrong wrongRules rules).map fun (says, wrong) => (says, notices 0 definitions wrong)
  return (all.length, (all.filter (!·.2)).map (·.1))

end Xynolog.Steward
