import Xynolog.Lists
set_option linter.unusedSectionVars false

/-! What is so of the list operations, whatever the list and whatever its key. -/

namespace Xynolog
variable {α κ : Type} [Keyed α κ] [DecidableEq κ]

/-- No two things in `l` have one key. -/
def Apart (l : List α) : Prop := (l.map key).Nodup
instance (l : List α) : Decidable (Apart l) := inferInstanceAs (Decidable (List.Nodup _))

/-- Nothing else in such a list has the key of a thing in it. -/
theorem apart_unique (l : List α) (h : Apart l) (a b : α) (ha : a ∈ l) (hb : b ∈ l)
    (hk : key a = key b) : a = b := by
  induction l with
  | nil => simp at ha
  | cons x l ih =>
    simp only [Apart, List.map_cons, List.nodup_cons] at h
    rcases List.mem_cons.mp ha with ea | ha' <;> rcases List.mem_cons.mp hb with eb | hb'
    · rw [ea, eb]
    · exact absurd (List.mem_map.mpr ⟨b, hb', by rw [← hk, ea]⟩) h.1
    · exact absurd (List.mem_map.mpr ⟨a, ha', by rw [hk, eb]⟩) h.1
    · exact ih h.2 ha' hb'

theorem keepFirst_apart (l : List α) (a : α) (h : Apart l) : Apart (l.keepFirst a) := by
  unfold List.keepFirst Apart at *
  split
  · exact h
  · rename_i hn
    simp only [List.any_eq_true, decide_eq_true_eq, not_exists, not_and] at hn
    rw [List.map_append, List.nodup_append]
    refine ⟨h, by simp, ?_⟩
    intro x hx y hy
    simp only [List.map_cons, List.map_nil, List.mem_singleton] at hy
    obtain ⟨b, hb, rfl⟩ := List.mem_map.mp hx
    subst hy
    exact hn b hb

theorem remove_apart (l : List α) (k : Option κ) (h : Apart l) : Apart (l.remove k) := by
  unfold List.remove Apart at *
  split
  · exact h
  · exact h.sublist (List.Sublist.map _ List.filter_sublist)

/-- A change that leaves each thing its key leaves them apart. -/
theorem map_apart (l : List α) (f : α → α) (hf : ∀ a, key (f a) = key a) (h : Apart l) :
    Apart (l.map f) := by
  unfold Apart at *
  rw [List.map_map]
  have : (key ∘ f : α → Option κ) = key := funext hf
  rwa [this]

/-- What a change leaves of each thing, it leaves of the list. -/
theorem change_map {β : Type} (l : List α) (k : Option κ) (f : α → α) (g : α → β)
    (hf : ∀ a, g (f a) = g a) : (l.change k f).map g = l.map g := by
  unfold List.change
  split
  · rfl
  · rw [List.map_map]
    apply List.map_congr_left
    intro a _
    simp only [Function.comp]
    split
    · exact hf a
    · rfl

theorem change_apart (l : List α) (k : Option κ) (f : α → α) (hf : ∀ a, key (f a) = key a)
    (h : Apart l) : Apart (l.change k f) := by
  unfold Apart at *
  rwa [change_map l k f key hf]

theorem changeWhere_apart (l : List α) (p : α → Bool) (f : α → α) (hf : ∀ a, key (f a) = key a)
    (h : Apart l) : Apart (l.changeWhere p f) :=
  map_apart l _ (fun a => by split <;> simp [hf]) h

theorem keepLast_apart (l : List α) (a : α) (h : Apart l) : Apart (l.keepLast a) := by
  unfold List.keepLast
  split
  · exact h
  · split
    · exact map_apart l _ (fun b => by split <;> simp_all) h
    · rename_i hk hn
      have := keepFirst_apart l a h
      unfold List.keepFirst at this
      rwa [ite_eq_right (by simp_all)] at this

theorem keepFirst_keeps (l : List α) (a b : α) (h : b ∈ l) : b ∈ l.keepFirst a := by
  unfold List.keepFirst
  split
  · exact h
  · exact List.mem_append_left _ h

/-- What has the key of a thing in `l` may be another thing. -/
theorem keepLast_keeps (l : List α) (a b : α) (h : b ∈ l) : ∃ c ∈ l.keepLast a, key c = key b := by
  unfold List.keepLast
  split
  · exact ⟨b, h, rfl⟩
  · split
    · exact ⟨_, List.mem_map_of_mem h, by split <;> simp_all⟩
    · exact ⟨b, List.mem_append_left _ h, rfl⟩

theorem keepFirst_held (l : List α) (a : α) (h : l.any (key · = key a) = true) :
    l.keepFirst a = l := by
  unfold List.keepFirst; exact ite_eq_left h

theorem any_keepFirst (l : List α) (a : α) :
    (l.keepFirst a).any (key · = key a) = true := by
  unfold List.keepFirst
  split
  · assumption
  · simp

/-- Added again, a thing changes nothing. -/
theorem keepFirst_twice (l : List α) (a : α) : (l.keepFirst a).keepFirst a = l.keepFirst a :=
  keepFirst_held _ a (any_keepFirst l a)

theorem keepLast_of_same (l : List α) (a : α) (hk : key a ≠ none)
    (h : l.any (key · = key a) = true) (same : ∀ b ∈ l, key b = key a → b = a) :
    l.keepLast a = l := by
  unfold List.keepLast
  rw [ite_eq_right hk, ite_eq_left h]
  conv => rhs; rw [← List.map_id l]
  apply List.map_congr_left
  intro b hb
  by_cases he : key b = key a
  · simp [same b hb he]
  · simp [he]

theorem keepLast_twice (l : List α) (a : α) : (l.keepLast a).keepLast a = l.keepLast a := by
  by_cases hk : key a = none
  · simp [List.keepLast, hk]
  · by_cases hl : l.any (key · = key a) = true
    · have e : l.keepLast a = l.map fun b => if key b = key a then a else b := by
        unfold List.keepLast; rw [ite_eq_right hk, ite_eq_left hl]
      rw [e]
      apply keepLast_of_same _ a hk
      · obtain ⟨b, hb, he⟩ := List.any_eq_true.mp hl
        have he : key b = key a := by simpa using he
        exact List.any_eq_true.mpr ⟨a, List.mem_map.mpr ⟨b, hb, by simp [he]⟩, by simp⟩
      · intro b hb he
        obtain ⟨c, _, rfl⟩ := List.mem_map.mp hb
        by_cases hc : key c = key a
        · simp [hc]
        · simp [hc] at he
    · have e : l.keepLast a = l ++ [a] := by
        unfold List.keepLast; rw [ite_eq_right hk, ite_eq_right hl]
      rw [e]
      apply keepLast_of_same _ a hk (by simp)
      intro b hb he
      rcases List.mem_append.mp hb with hb | hb
      · exact absurd (List.any_eq_true.mpr ⟨b, hb, by simpa using he⟩) hl
      · simpa using hb

theorem sorted_apart [Keyed α String] (l : List α) (h : Apart l) :
    Apart (α := α) (InOrder.sorted l) :=
  (((List.mergeSort_perm l _).map key).nodup_iff).mpr h

/-- What is so at the start, and stays so with each thing that fits, is so at the end. Where everything
fits, `List.foldlRecOn` says it. -/
theorem foldlM_keeps {σ ε : Type} {step : σ → ε → Option σ} {good : σ → Prop} {l : List ε} {s t : σ}
    (hl : l.foldlM step s = some t) (hs : good s)
    (h : ∀ s, good s → ∀ e t, step s e = some t → good t) : good t := by
  induction l generalizing s with
  | nil => simp at hl; exact hl ▸ hs
  | cons e l ih =>
    simp only [List.foldlM_cons, Option.bind_eq_bind, Option.bind_eq_some_iff] at hl
    obtain ⟨d, hd, hl⟩ := hl
    exact ih hl (h s hs e d hd)

end Xynolog
