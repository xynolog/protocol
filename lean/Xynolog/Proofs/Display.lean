import Xynolog.Proofs.Resource
set_option linter.unusedSectionVars false

/-! When a resource has one display at most. -/

namespace Xynolog.Resource

abbrev AnchoredText := KeyedBy Representation (·.contentChecksum)

def isDisplay (r : Representation) : Bool := r.rel = some .display
def displays (v : View) : Nat := v.resource.representations.countP isDisplay
def TextsAreTexts (v : View) : Prop := ∀ t ∈ v.texts, t.rel = some .anchoredText

/-- The event makes no display: it is no making of a resource, and adds no file as a display. -/
def MakesNoDisplay (e : Event) : Prop := match e.payload with
  | .yieldCreated _ | .yieldCloned _ => False
  | .yieldRepresentationAdded p => p.representation.rel ≠ some .display
  | _ => True

theorem showText_texts (v : View) : (showText v).texts = v.texts := rfl

theorem showText_displays (v : View) (h : TextsAreTexts v) :
    displays (showText v) = displays v := by
  unfold displays showText
  simp only [List.countP_append, List.countP_filter]
  have none_shown : ∀ l : List Representation, (∀ t ∈ l, t.rel = some .anchoredText) →
      l.countP isDisplay = 0 := by
    intro l hl; rw [List.countP_eq_zero]; intro t ht; simp [isDisplay, hl t ht]
  rw [none_shown]
  · simp only [Nat.add_zero]
    apply List.countP_congr
    intro r _
    simp only [isDisplay, Bool.and_eq_true, decide_eq_true_eq]
    exact ⟨fun x => x.1, fun x => ⟨x, by simp [x]⟩⟩
  · intro t ht
    split at ht
    · simp at ht
    · exact h t (List.mem_filter.mp ht).1

theorem countP_map_same (l : List Representation) (f : Representation → Representation)
    (hf : ∀ r, (f r).rel = r.rel) : (l.map f).countP isDisplay = l.countP isDisplay := by
  rw [List.countP_map]; apply List.countP_congr; intro r _; simp [isDisplay, hf]

theorem changeWhere_texts (l : List AnchoredText) (p : AnchoredText → Bool)
    (f : AnchoredText → AnchoredText) (hf : ∀ t, (f t).rel = t.rel)
    (h : ∀ t ∈ l, t.rel = some .anchoredText) :
    ∀ t ∈ l.changeWhere p f, t.rel = some .anchoredText := by
  intro t ht
  obtain ⟨u, hu, e⟩ := List.mem_map.mp ht
  by_cases hp : p u = true
  · rw [ite_eq_left hp] at e; exact e ▸ (hf u).trans (h u hu)
  · rw [ite_eq_right hp] at e; exact e ▸ h u hu

theorem keepLast_texts (l : List AnchoredText) (a : AnchoredText)
    (ha : a.rel = some .anchoredText) (h : ∀ t ∈ l, t.rel = some .anchoredText) :
    ∀ t ∈ l.keepLast a, t.rel = some .anchoredText := by
  intro t ht
  unfold List.keepLast at ht
  split at ht
  · exact h t ht
  · split at ht
    · obtain ⟨u, hu, e⟩ := List.mem_map.mp ht
      by_cases hk : key u = key a
      · rw [ite_eq_left hk] at e; exact e ▸ ha
      · rw [ite_eq_right hk] at e; exact e ▸ h u hu
    · rcases List.mem_append.mp ht with ht | ht
      · exact h t ht
      · rw [List.mem_singleton.mp ht]; exact ha

theorem texts_after (v : View) (e : Event) (h : TextsAreTexts v) :
    TextsAreTexts (changeResource v e) := by
  unfold changeResource TextsAreTexts
  simp only [showText_texts]
  split <;> (try split) <;> (try dsimp only) <;> first
    | exact h
    | (rename_i hr; exact keepLast_texts _ _ hr h)
    | exact changeWhere_texts _ _ _ (fun _ => rfl) h
    | (intro t ht; exact h t (List.mem_filter.mp ht).1)

theorem displays_after (v : View) (e : Event) (h : TextsAreTexts v) (he : MakesNoDisplay e) :
    displays (changeResource v e) ≤ displays v := by
  have ht := texts_after v e h
  unfold changeResource at ht ⊢
  dsimp only at ht ⊢
  rw [showText_displays]
  case h => exact ht
  clear ht
  unfold MakesNoDisplay at he
  split <;> rename_i hp <;> simp only [hp] at he
  case h_5 =>
    split
    · exact Nat.le_refl _
    · unfold displays List.keepFirst
      dsimp only
      split
      · exact Nat.le_refl _
      · simp [List.countP_append, isDisplay, he]
  all_goals unfold displays
  all_goals dsimp only
  all_goals first
    | exact Nat.le_refl _
    | (apply Nat.le_of_eq; refine countP_map_same _ _ ?_; intro r; split <;> rfl)
    | (unfold List.remove; split; exact Nat.le_refl _; exact List.filter_sublist.countP_le)

theorem one_display_at_first (v : View) (e : Event) (hr : v.resource.representations = [])
    (hv : TextsAreTexts v) : displays (changeResource v e) ≤ 1 := by
  have ht := texts_after v e hv
  unfold changeResource at ht ⊢
  dsimp only at ht ⊢
  rw [showText_displays]
  case h => exact ht
  clear ht
  unfold displays
  split
  case h_5 =>
    split
    · simp [hr]
    · dsimp only
      rw [hr]
      unfold List.keepFirst
      split <;> simp [List.countP_cons]
      split <;> simp
  all_goals dsimp only
  all_goals rw [hr]
  all_goals first
    | (simp only [List.nil_append, List.countP_cons, List.countP_nil]; split <;> simp)
    | simp [List.changeWhere, List.remove]

theorem displays_after_all (rest : List Event) (v : View) (hr : ∀ e ∈ rest, MakesNoDisplay e)
    (hv : TextsAreTexts v) : displays (rest.foldl changeResource v) ≤ displays v := by
  induction rest generalizing v with
  | nil => exact Nat.le_refl _
  | cons e rest ih =>
    exact Nat.le_trans (ih _ (fun x hx => hr x (List.mem_cons_of_mem _ hx)) (texts_after v e hv))
      (displays_after v e hv (hr e List.mem_cons_self))

/-- **A resource has one display at most, if only its first event makes one.** -/
theorem one_display (id : String) (first : Event) (rest : List Event)
    (h : ∀ e ∈ rest, MakesNoDisplay e) : displays (resourceState id (first :: rest)) ≤ 1 := by
  unfold resourceState
  rw [List.foldl_cons]
  refine Nat.le_trans (displays_after_all rest _ h (texts_after _ first ?_))
    (one_display_at_first _ first rfl ?_)
  all_goals intro t ht; simp at ht

end Xynolog.Resource
