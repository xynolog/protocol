import Xynolog.Steward.Words

/-! What a rule lacks in a record: each resource and content that the rule is about and of which what
must hold does not. It is worked out of a rule as the Steward has it, whatever rule that is. A rule
is about one resource and one content, for so are its words. -/

namespace Xynolog.Steward
open Lean (Json toJson)

variable [Known]

/-- Whether a word is so of `r`, and of what it holds. -/
def isSo (r : String) (c : Content) : StewardWord → Prop
  | .resource => resource r
  | .archived => archived r
  | .content => content r c
  | .textual => textual c
  | .text => text r c

/-- Whether a part of what a rule is about is so. -/
def partIsSo (r : String) (c : Content) (part : StewardRuleWhere) : Prop :=
  if part.not = some true then ¬ isSo r c part.word else isSo r c part.word

/-- What a rule says of a record. -/
def says (rule : StewardRule) : Prop :=
  ∀ r c, (∀ part ∈ rule.where, partIsSo r c part) → isSo r c rule.holds.word

/-- Whether the rule is about `r` and `c`, and what must hold of them does not. -/
def lacks (rule : StewardRule) (r : String) (c : Content) : Prop :=
  (∀ part ∈ rule.where, partIsSo r c part) ∧ ¬ isSo r c rule.holds.word

instance {word : StewardWord} : Decidable (isSo r c word) := by unfold isSo; split <;> infer_instance
instance {part : StewardRuleWhere} : Decidable (partIsSo r c part) := by unfold partIsSo; infer_instance
instance {rule : StewardRule} : Decidable (lacks rule r c) := by unfold lacks; infer_instance

/-- Each resource of the record, with each content that one of them holds. -/
def pairs : List (String × Content) :=
  record.flatMap fun a => (record.filterMap held).eraseDups.map (a.resourceId, ·)

/-- What the rule lacks. -/
def lacking (rule : StewardRule) : List (String × Content) :=
  pairs.filter fun (r, c) => lacks rule r c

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
