import Xynolog.Proofs.Lists
import Xynolog.EventRules.Vocabulary

/-! What is so of the vocabulary, whatever its log. -/

namespace Xynolog.Vocabulary

/-- Whatever its log, a vocabulary has each entity type once and each tag schema's id once. -/
theorem vocabulary_apart (log : List Event) :
    Apart (α := String) (vocabularyState log).entityTypes ∧
      Apart (α := TagSchema) (vocabularyState log).tagSchemas := by
  suffices h : ∀ k : Vocabulary,
      Apart (α := String) k.entityTypes ∧ Apart (α := TagSchema) k.tagSchemas →
      Apart (α := String) (log.foldl changeVocabulary k).entityTypes ∧
      Apart (α := TagSchema) (log.foldl changeVocabulary k).tagSchemas from h _ (by simp [Apart])
  induction log with
  | nil => intro k h; exact h
  | cons e log ih =>
    intro k h; apply ih; unfold changeVocabulary; split
    · exact ⟨sorted_apart _ (keepFirst_apart _ _ h.1), h.2⟩
    · exact ⟨h.1, sorted_apart _ (keepLast_apart _ _ h.2)⟩

end Xynolog.Vocabulary
