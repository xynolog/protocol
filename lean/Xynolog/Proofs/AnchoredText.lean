import Xynolog.Proofs.Display

/-! What is so of a resource's anchored texts, whatever its log. -/

namespace Xynolog.Resource

theorem texts_apart_after (v : View) (e : Event) (h : Apart v.texts) :
    Apart (changeResource v e).texts := by
  unfold changeResource
  simp only [showText_texts]
  split <;> (try split) <;> (try dsimp only) <;> first
    | exact h
    | exact keepLast_apart _ _ h
    | (refine changeWhere_apart _ _ _ ?_ h; intro _; rfl)
    | exact h.sublist (List.Sublist.map _ List.filter_sublist)

/-- **Each content of a resource has one anchored text at most.** -/
theorem one_text (id : String) (log : List Event) : Apart (resourceState id log).texts := by
  suffices h : ∀ v : View, Apart v.texts → Apart (log.foldl changeResource v).texts from
    h _ (by simp [Apart])
  induction log with
  | nil => intro v h; exact h
  | cons e log ih => intro v h; exact ih _ (texts_apart_after v e h)

theorem showText_shows (v : View) (text : Representation)
    (h : text ∈ (showText v).resource.representations) (ht : text.rel = some .anchoredText) :
    ∃ display, (showText v).resource.representations.find? (·.rel = some .display) = some display ∧
      text.contentChecksum = some display.checksum := by
  unfold showText at h ⊢
  dsimp only at h ⊢
  rcases List.mem_append.mp h with h | h
  · simp [ht] at h
  · split at h
    · simp at h
    · rename_i display hd
      exact ⟨display, by rw [List.find?_append, hd]; rfl, by simpa using (List.mem_filter.mp h).2⟩

/-- **The anchored text that a resource shows is of the content its display has.** -/
theorem shows_its_own (id : String) (log : List Event) (text : Representation)
    (h : text ∈ (resourceState id log).resource.representations)
    (ht : text.rel = some .anchoredText) :
    ∃ display, (resourceState id log).resource.representations.find? (·.rel = some .display) =
      some display ∧ text.contentChecksum = some display.checksum := by
  rcases List.eq_nil_or_concat log with rfl | ⟨before, e, rfl⟩
  · simp [resourceState] at h
  · rw [List.concat_eq_append, state_next] at h ⊢
    exact showText_shows _ text h ht

end Xynolog.Resource
