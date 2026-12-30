import Xynolog.Steward.Lacking

/-! The cases of the Steward's rules that `make generate` prints, as Lean reads them, and what is
lacking in each. -/

namespace Xynolog.Steward
open Lean (Json FromJson toJson fromJson?)

/-- The `textSource` of each media type of media-types/registry.json. -/
def sourcesOf (registry : Json) : Except String (List (String × TextSource)) := do
  (← registry.getObjValAs? (List Json) "mediaTypes").mapM fun row =>
    return (← row.getObjValAs? String "mediaType", ← row.getObjValAs? TextSource "textSource")

/-- What each word takes: the sort of each of its variables, which says too in what order. -/
abbrev Takes := List (String × List String)

/-- The same of each fact, by steward/words.json. -/
def takesOf (words : Json) : Except String Takes := do
  (← words.getObjValAs? (List Json) "facts").mapM fun row =>
    return (← row.getObjValAs? String "word", ← row.getObjValAs? (List String) "of")

/-- Each variable of `parts`, with its sort. -/
def variables (takes : Takes) (parts : List StewardRulePart) : List (String × String) :=
  (parts.flatMap fun part => part.of.zip ((takes.lookup part.word).getD [])).eraseDups

/-- Whether they are one resource and one content, or one of these. What is worked out here gives
every word of a rule, and of a definition, the same two. -/
def isOfOne (variables : List (String × String)) : Bool :=
  (variables.map (·.1)).eraseDups.length = variables.length ∧
    (variables.map (·.2)).eraseDups.length = variables.length

/-- Whether a rule is about what a resource holds, and so about nothing that the record hasn't. -/
def isOfContent (rule : StewardRule) : Bool :=
  rule.where.any fun part => part.not = none ∧ part.word = "content"

/-- Which of the definitions, and of the rules, are not worked out here: one of two resources or two
contents, and a rule that is not about what a resource holds. -/
def beyond (facts : Takes) (definitions : List StewardDefinition) (rules : List StewardRule) :
    List String :=
  let (takes, others) := definitions.foldl (init := (facts, [])) fun (takes, others) definition =>
    let its := variables takes (definition.ways.flatMap (·.where))
    (takes ++ [(definition.word, definition.of.filterMap (its.lookup ·))],
      if isOfOne its then others else others ++ [definition.word])
  others ++ (rules.filter fun rule =>
    !(isOfOne (variables takes ({ rule.holds with } :: rule.where)) && isOfContent rule)).map (·.name)

/-- What is lacking by all of `rules`, in the order of its JSON: a case says it in any. -/
def lackingBy [Known] (definitions : List StewardDefinition) (rules : List StewardRule) :
    List StewardRuleCaseLacks :=
  inOrder (rules.flatMap fun rule => (lacking definitions rule).filterMap (asked rule))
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
def differs (sources : List (String × TextSource)) (definitions : List StewardDefinition)
    (rules : List StewardRule) (case : StewardRuleCase) : Option String :=
  let _ : Known := { record := case.record, sources }
  let here := lackingBy definitions rules
  let there := lackingBy.inOrder case.lacks
  if here = there then none
  else some s!"{case.why}:\n  here  {(toJson here).compress}\n  there {(toJson there).compress}"

end Xynolog.Steward
