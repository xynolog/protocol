import Xynolog.Steward.Read

/-! The Steward's rules. Each is written once, as STEWARD.md shows it, and what
definitions/tables/steward/rules.ml has of it is read off that. -/

namespace Xynolog.Steward

section
variable [Known]

def resourceText : Prop :=
  ∀ r c, resource r ∧ ¬ archived r ∧ content r c ∧ textual c → text r c

end

/-- A rule as the Steward has it, and that it says what is written. -/
structure Stated where
  rule : StewardRule
  written : Known → Prop
  read : ∀ known : Known, says rule ↔ written known

/-- The rules, each with the job that makes it so, whom that is for, and when it is asked for again. -/
def rules : List Stated := [
  { rule := (implication% resourceText).asks .yield (some .anchoredText) (for_ := "r")
      { count := 3, everyMs := 24 * 60 * 60 * 1000 }
    written := @resourceText
    read := by simp [says, resourceText, partIsSo, isSo, Implication.asks] }]

/-- After how many of a rule's jobs in a row have failed for a passing reason it pauses. -/
def pauseAfterCount : Nat := 3

end Xynolog.Steward
