import Xynolog.Proofs.Lists
import Xynolog.EventRules.Vocabulary

/-! What is so of the vocabulary, whatever its log. -/

namespace Xynolog.Vocabulary

/-- **The vocabulary has each entity type once, and each tag schema's id once.** -/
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

theorem sorted_mem {α : Type} [Keyed α String] (l : List α) (a : α) :
    List.Mem a (InOrder.sorted l) ↔ a ∈ l :=
  (List.mergeSort_perm l _).mem_iff

/-- **The vocabulary only grows:** whatever comes after, each entity type stays, and each tag schema's
id. -/
theorem only_grows (log more : List Event) :
    List.Subset (α := String) (vocabularyState log).entityTypes
      (vocabularyState (log ++ more)).entityTypes ∧
    List.Subset (List.map (α := TagSchema) (·.id) (vocabularyState log).tagSchemas)
      (List.map (α := TagSchema) (·.id) (vocabularyState (log ++ more)).tagSchemas) := by
  unfold vocabularyState
  rw [List.foldl_append]
  generalize log.foldl changeVocabulary _ = k
  induction more generalizing k with
  | nil => exact ⟨List.Subset.refl _, List.Subset.refl _⟩
  | cons e more ih =>
    have grows := ih (changeVocabulary k e)
    refine ⟨List.Subset.trans ?_ grows.1, List.Subset.trans ?_ grows.2⟩ <;> intro a ha <;>
      unfold changeVocabulary <;> split <;> try exact ha
    · exact (sorted_mem _ _).mpr (keepFirst_keeps _ _ a ha)
    · obtain ⟨schema, hs, rfl⟩ := List.mem_map.mp ha
      obtain ⟨kept, hk, same⟩ := keepLast_keeps _ _ schema hs
      exact List.mem_map.mpr ⟨kept, (sorted_mem _ _).mpr hk, Option.some.inj same⟩

end Xynolog.Vocabulary
