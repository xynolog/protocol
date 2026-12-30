import Xynolog.Steward.Words

/-! What a rule lacks in a record: each resource and content that the rule is about and of which what
must hold does not. It is worked out of a rule and of the definitions of its words as the Steward has
them, whatever they are. A rule is about one resource and one content, and so are its words. -/

namespace Xynolog.Steward
open Lean (Json toJson)

variable [Known]

/-- Whether a fact is so of `r`, and of what it holds. -/
def factIsSo (r : String) (c : Content) : StewardFact → Prop
  | .resource => resource r
  | .archived => archived r
  | .content => content r c
  | .decoded => decoded c
  | .derived => derived c
  | .anchored => anchored r c

/-- Whether a part is so, where `isSo` says which words are. -/
def partIsSo (isSo : String → Prop) (part : StewardRulePart) : Prop :=
  if part.not = some true then ¬ isSo part.word else isSo part.word

/-- Whether a word is so of `r`, and of what it holds. `defined` has the definitions, the last first:
one is made of the facts, and of what is defined before it. -/
def isSo (r : String) (c : Content) (defined : List StewardDefinition) (word : String) : Prop :=
  match Words.words.lookup word, defined with
  | some fact, _ => factIsSo r c fact
  | none, [] => False
  | none, definition :: before =>
    if definition.word = word then
      ∃ way ∈ definition.ways, ∀ part ∈ way.where, partIsSo (isSo r c before) part
    else isSo r c before word

/-- Whether the rule is about `r` and `c`, by `definitions`, each after those it is made of. -/
def isAbout (definitions : List StewardDefinition) (rule : StewardRule) (r : String) (c : Content) :
    Prop :=
  ∀ part ∈ rule.where, partIsSo (isSo r c definitions.reverse) part

/-- Whether what must hold of `r` and `c` does. -/
def holds (definitions : List StewardDefinition) (rule : StewardRule) (r : String) (c : Content) :
    Prop :=
  isSo r c definitions.reverse rule.holds.word

/-- What a rule says of a record. -/
def says (definitions : List StewardDefinition) (rule : StewardRule) : Prop :=
  ∀ r c, isAbout definitions rule r c → holds definitions rule r c

/-- Whether the rule is about `r` and `c`, and what must hold of them does not. -/
def lacks (definitions : List StewardDefinition) (rule : StewardRule) (r : String) (c : Content) :
    Prop :=
  isAbout definitions rule r c ∧ ¬ holds definitions rule r c

section
variable {definitions : List StewardDefinition} {rule : StewardRule} {part : StewardRulePart}

instance {fact : StewardFact} : Decidable (factIsSo r c fact) := by
  unfold factIsSo; split <;> infer_instance
instance {isSo : String → Prop} [DecidablePred isSo] : Decidable (partIsSo isSo part) := by
  unfold partIsSo; infer_instance
instance isSo.decidable : (defined : List StewardDefinition) → DecidablePred (isSo r c defined)
  | [], word => by unfold isSo; split <;> first | infer_instance | contradiction
  | _ :: before, word => by
    have := isSo.decidable (r := r) (c := c) before
    unfold isSo; split <;> first | infer_instance | (injections; subst_vars; infer_instance)
instance : Decidable (isAbout definitions rule r c) := by unfold isAbout; infer_instance
instance : Decidable (holds definitions rule r c) := by unfold holds; infer_instance
instance : Decidable (lacks definitions rule r c) := by unfold lacks; infer_instance

end

/-- Each resource of the record, with each content that one of them holds. -/
def pairs : List (String × Content) :=
  record.flatMap fun a => (record.filterMap held).eraseDups.map (a.resourceId, ·)

/-- What the rule lacks. -/
def lacking (definitions : List StewardDefinition) (rule : StewardRule) : List (String × Content) :=
  pairs.filter fun (r, c) => lacks definitions rule r c

/-- The job for what a rule lacks, as a case has it. -/
def asked (rule : StewardRule) : String × Content → Option StewardRuleCaseLacks
  | (r, c) => do
    let requester ← creator r
    return {
      rule := rule.name
      requester
      contentChecksum := c.checksum
      job := ⟨(Json.mkObj [
        ("jobType", toJson rule.make.jobType),
        ("resourceId", r),
        ("params", Json.mkObj [("yields", toJson rule.make.yields), ("mediaType", c.mediaType)])
      ]).compress⟩ }

end Xynolog.Steward
