import Xynolog.Proofs.Lists
import Xynolog.EventRules.Conversation
set_option linter.unusedSectionVars false

/-! What is so of a conversation, whatever its log. -/

namespace Xynolog.Conversation

theorem guard_then {α : Type} (p : Prop) [Decidable p] (f : Unit → Option α) (x : α) :
    ((guard p : Option Unit) >>= f) = some x ↔ p ∧ f () = some x := by
  by_cases h : p <;> simp [guard, h, failure]

theorem hasNone_apart {α κ : Type} [Keyed α κ] [DecidableEq κ] (l : List α) (a : α) (k : κ)
    (hk : key a = some k) (h : l.hasNone (some k) = true) (hl : Apart l) : Apart (l ++ [a]) := by
  have := keepFirst_apart l a hl
  unfold List.keepFirst at this
  rwa [ite_eq_right (by simpa [List.hasNone, hk] using h)] at this

/-- Every turn of a conversation, and every run, is told apart by its id: of any log. -/
def KeysApart (c : ConversationSoFar) : Prop := Apart c.turns ∧ Apart c.runs

theorem keys_apart_after (c c' : ConversationSoFar) (e : Event) (h : KeysApart c)
    (he : changeConversation c e = some c') : KeysApart c' := by
  obtain ⟨ht, hr⟩ := h
  unfold changeConversation at he
  split at he <;>
    simp only [guard_then, Option.some.injEq] at he
  · obtain ⟨h1, _, _, rfl⟩ := he
    exact ⟨hasNone_apart _ _ _ rfl h1 ht,
      by dsimp only; refine change_apart _ _ _ ?_ hr; intro _; rfl⟩
  · subst he; exact ⟨ht, hr⟩
  · obtain ⟨h1, _, rfl⟩ := he
    exact ⟨ht, hasNone_apart _ _ _ rfl h1 hr⟩
  · obtain ⟨_, _, rfl⟩ := he
    exact ⟨ht, by dsimp only; refine change_apart _ _ _ ?_ hr; intro _; rfl⟩
  · obtain ⟨_, _, rfl⟩ := he
    exact ⟨ht, by dsimp only; refine change_apart _ _ _ ?_ hr; intro _; rfl⟩
  · obtain ⟨_, rfl⟩ := he
    exact ⟨ht, by dsimp only; refine change_apart _ _ _ ?_ hr; intro _; rfl⟩

theorem apart_unique (l : List Run) (h : Apart l) (a b : Run) (ha : a ∈ l) (hb : b ∈ l)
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

/-- A change to an open run touches no run that is over. -/
theorem over_untouched (l : List Run) (hl : Apart l) (k : Option String) (f : Run → Run)
    (ho : l.has k (fun run => run.state = .«open») = true)
    (r : Run) (hr : r ∈ l) (hs : r.state ≠ .«open») : r ∈ l.change k f := by
  unfold List.change
  split
  · exact hr
  · rename_i hk
    refine List.mem_map.mpr ⟨r, hr, ?_⟩
    simp only [List.has, hk, false_or, decide_eq_true_eq, List.any_eq_true] at ho
    obtain ⟨q, hq, hqk, hqs⟩ := ho
    have : key r ≠ k := fun e => hs (by
      have := apart_unique l hl r q hr hq (e.trans hqk.symm)
      rw [this]; simpa using hqs)
    simp [this]

/-- A run that is over is as it was, whatever event comes next. -/
theorem over_after (c c' : ConversationSoFar) (e : Event) (h : KeysApart c)
    (he : changeConversation c e = some c') (r : Run) (hr : r ∈ c.runs)
    (hs : r.state ≠ .«open») :
    r ∈ c'.runs := by
  obtain ⟨_, hl⟩ := h
  unfold changeConversation at he
  split at he <;>
    simp only [guard_then, Option.some.injEq] at he
  · obtain ⟨_, _, h3, rfl⟩ := he; exact over_untouched _ hl _ _ h3 r hr hs
  · subst he; exact hr
  · obtain ⟨_, _, rfl⟩ := he; exact List.mem_append_left _ hr
  · obtain ⟨h1, _, rfl⟩ := he; exact over_untouched _ hl _ _ h1 r hr hs
  · obtain ⟨h1, _, rfl⟩ := he; exact over_untouched _ hl _ _ h1 r hr hs
  · obtain ⟨h1, rfl⟩ := he; exact over_untouched _ hl _ _ h1 r hr hs

theorem keys_apart_after_all (log : List Event) (c c' : ConversationSoFar) (h : KeysApart c)
    (he : log.foldlM changeConversation c = some c') : KeysApart c' := by
  induction log generalizing c with
  | nil => simp at he; exact he ▸ h
  | cons e log ih =>
    simp only [List.foldlM_cons, Option.bind_eq_bind, Option.bind_eq_some_iff] at he
    obtain ⟨d, hd, he⟩ := he
    exact ih d (keys_apart_after c d e h hd) he

theorem over_after_all (log : List Event) (c c' : ConversationSoFar) (h : KeysApart c)
    (he : log.foldlM changeConversation c = some c') (r : Run) (hr : r ∈ c.runs)
    (hs : r.state ≠ .«open») : r ∈ c'.runs := by
  induction log generalizing c with
  | nil => simp at he; exact he ▸ hr
  | cons e log ih =>
    simp only [List.foldlM_cons, Option.bind_eq_bind, Option.bind_eq_some_iff] at he
    obtain ⟨d, hd, he⟩ := he
    exact ih d (keys_apart_after c d e h hd) he (over_after c d e h hd r hr hs)

/-- **No two turns of a conversation have one id, and no two of its runs, whatever its log.** -/
theorem keys_apart (id : String) (log : List Event) (c : ConversationSoFar)
    (h : conversationState id log = some c) : KeysApart c :=
  keys_apart_after_all log _ c (by simp [KeysApart, Apart]) h

/-- **Whatever log a conversation has, and whatever comes after it, a run that is over stays
    exactly as it was,** as long as the conversation can be read. -/
theorem over_run_stays (id : String) (log more : List Event) (c c' : ConversationSoFar)
    (h : conversationState id log = some c) (h' : conversationState id (log ++ more) = some c')
    (r : Run) (hr : r ∈ c.runs) (hs : r.state ≠ .«open») : r ∈ c'.runs := by
  unfold conversationState at h h'
  rw [List.foldlM_append] at h'
  simp only [Option.bind_eq_bind, h, Option.bind_some] at h'
  exact over_after_all more c c' (keys_apart id log c h) h' r hr hs

end Xynolog.Conversation
