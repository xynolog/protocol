import Xynolog.Steward.Lacking

/-! The cases of the Steward's rules that `make generate` prints, as Lean reads them, and what is
lacking in each. -/

namespace Xynolog.Steward
open Lean (Json FromJson toJson fromJson?)

/-- The `textSource` of each media type of media-types/registry.json. -/
def sourcesOf (registry : Json) : Except String (List (String × TextSource)) := do
  (← registry.getObjValAs? (List Json) "mediaTypes").mapM fun row =>
    return (← row.getObjValAs? String "mediaType", ← row.getObjValAs? TextSource "textSource")

/-- Whether each part of the rule is of the one resource and the one content that it is about. A
rule of more is none that is worked out here. -/
def isOfOne (rule : StewardRule) : Bool :=
  match rule.holds with
  | { word := .text, of := [r, c] } =>
    let takes : StewardWord → List String
      | .resource | .archived => [r]
      | .content | .text => [r, c]
      | .textual => [c]
    rule.where.all fun part => part.of = takes part.word
  | _ => false

/-- What is lacking by all of `rules`, in the order of its JSON: a case says it in any. -/
def lackingBy [Known] (rules : List StewardRule) : List StewardRuleCaseLacks :=
  inOrder (rules.flatMap fun rule => (lacking rule).filterMap (asked rule))
where
  inOrder (lacks : List StewardRuleCaseLacks) := lacks.mergeSort fun a b =>
    (toJson a).compress ≤ (toJson b).compress

/-- What a case of media-types/cases.json says of where a media type's text comes from, where that is
something else here. -/
def sourceDiffers (sources : List (String × TextSource)) (case : Json) :
    Except String (Option String) := do
  let format ← case.getObjValAs? String "format"
  let there ← case.getObjValAs? TextSource "textSource"
  let _ : Known := { record := [], sources }
  let here := textSource (baseMediaType format)
  return if here = there then none else some s!"{format}: its text comes from elsewhere than here"

/-- What is lacking in a case's record, where that is something else than the case says. -/
def differs (sources : List (String × TextSource)) (rules : List StewardRule)
    (case : StewardRuleCase) : Option String :=
  let _ : Known := { record := case.record, sources }
  let here := lackingBy rules
  let there := lackingBy.inOrder case.lacks
  if here = there then none
  else some s!"{case.why}:\n  here  {(toJson here).compress}\n  there {(toJson there).compress}"

end Xynolog.Steward
