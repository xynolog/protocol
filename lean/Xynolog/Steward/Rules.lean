import Xynolog.Steward.Read

/-! The Steward's rules, and which words are defined for them. Each is written once, as STEWARD.md
shows it, and what definitions/tables/steward/rules.ml has of it is read off that. -/

namespace Xynolog.Steward

section
variable [Known]

def resourceText : Prop :=
  ∀ r c, resource r ∧ ¬ archived r ∧ content r c ∧ textual c → text r c

end

/-- A definition as the Steward has it, and what it is of `r` and `c` as it is written. -/
structure Defined where
  definition : StewardDefinition
  written : Known → String → Content → Prop

theorem textual_iff [Known] : textual c ↔ decoded c ∨ derived c :=
  ⟨fun | .own _ h => .inl h | .read _ h => .inr h, fun | .inl h => .own _ h | .inr h => .read _ h⟩

theorem text_iff [Known] : text r c ↔ content r c ∧ decoded c ∨ derived c ∧ anchored r c :=
  ⟨fun | .own _ _ h => .inl h | .read _ _ h => .inr h,
    fun | .inl h => .own _ _ h | .inr h => .read _ _ h⟩

/-- The words that are defined, each after those it is made of. -/
def defined : List Defined := [
  { definition := definition% textual, written := fun _ _ c => textual c },
  { definition := definition% text, written := @text }]

/-- What a Steward has of them. -/
def definitions : List StewardDefinition := defined.map (·.definition)

/-- A rule as the Steward has it, and that it says what is written. -/
structure Stated where
  rule : StewardRule
  written : Known → Prop
  read : ∀ known : Known, says definitions rule ↔ written known

/-- The rules, each with the job that makes it so, whom that is for, and when it is asked for again. -/
def rules : List Stated := [
  { rule := (implication% resourceText).asks .yield (some .anchoredText) (for_ := "r")
      { count := 3, everyMs := 24 * 60 * 60 * 1000 }
    written := @resourceText
    read := by
      simp [says, resourceText, isAbout, holds, partIsSo, isSo, factIsSo, Words.words, List.lookup, definitions,
        defined, Implication.asks, textual_iff, text_iff] }]

/-- After how many of a rule's jobs in a row have failed for a passing reason it pauses. -/
def pauseAfterCount : Nat := 3

end Xynolog.Steward
