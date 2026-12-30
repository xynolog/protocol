import Xynolog.Steward.Cases
import Xynolog.Steward.Rules

/-! What is lacking by a rule of the Steward's is each case it does not hold of, and no other. -/

namespace Xynolog.Steward

section
variable [Known] {definitions : List StewardDefinition} {rule : StewardRule} {r : String} {c : Content}

/-- The order of a rule's parts says nothing. -/
theorem says_perm {other : StewardRule} (parts : rule.where.Perm other.where)
    (holds : rule.holds.word = other.holds.word) :
    says definitions rule ↔ says definitions other := by
  simp [says, isAbout, Steward.holds, parts.mem_iff, holds]

/-- No definition has a fact say something else. -/
theorem isSo_fact {word : String} {fact : StewardFact} (is : Words.words.lookup word = some fact) :
    isSo r c definitions word ↔ factIsSo r c fact := by
  unfold isSo; simp [is]

theorem mem_pairs (h : content r c) : (r, c) ∈ pairs := by
  obtain ⟨a, mem, rfl, holds⟩ := h
  simp only [pairs, List.mem_flatMap, List.mem_map, List.mem_eraseDups, List.mem_filterMap]
  exact ⟨a, mem, c, ⟨a, mem, holds⟩, rfl⟩

/-- What is worked out to be lacking is just what lacks: of a resource and a content that the rule is
about, each of which what must hold does not. -/
theorem mem_lacking (of_ : isOfContent rule) :
    (r, c) ∈ lacking definitions rule ↔ lacks definitions rule r c := by
  simp only [lacking, List.mem_filter, decide_eq_true_eq, and_iff_right_iff_imp]
  intro h
  simp only [isOfContent, List.any_eq_true, decide_eq_true_eq] at of_
  obtain ⟨part, mem, not, word⟩ := of_
  have := h.1 part mem
  simp only [partIsSo, not, word] at this
  exact mem_pairs ((isSo_fact (word := "content") (fact := .content) (by decide)).1 (by simpa using this))

/-- Nothing is lacking by a rule where the rule holds, and only there. -/
theorem lacking_eq_nil (of_ : isOfContent rule) :
    lacking definitions rule = [] ↔ says definitions rule := by
  constructor
  · intro none r c about
    refine Decidable.byContradiction fun no => ?_
    have := (mem_lacking of_).2 ⟨about, no⟩
    simp [none] at this
  · intro holds
    refine List.eq_nil_iff_forall_not_mem.2 fun (r, c) mem => ?_
    have := (mem_lacking of_).1 mem
    exact this.2 (holds r c this.1)

end

/-- What the Steward has of a word that is defined says what is written of it. -/
theorem definitions_read (known : Known) :
    ∀ word ∈ defined, ∀ r c,
      isSo r c definitions.reverse word.definition.word ↔ word.written known r c := by
  simp [defined, definitions, isSo, partIsSo, factIsSo, Words.words, List.lookup, textual_iff, text_iff]

/-- So a Steward that asks for all that is lacking, and for nothing else, is done where each of its
rules holds as it is written, and only there. -/
theorem rules_hold (known : Known) :
    (∀ stated ∈ rules, lacking definitions stated.rule = []) ↔ ∀ stated ∈ rules, stated.written known := by
  refine forall₂_congr fun stated mem => ?_
  rw [← stated.read known]
  exact lacking_eq_nil (by revert mem stated; simp [rules, isOfContent, Implication.asks])

end Xynolog.Steward
