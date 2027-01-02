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

/-- Where the run `id` is there and open, whatever run has that id is open. -/
theorem only_open (c : ConversationSoFar) (h : KeysApart c) (run : Run) (hr : run ∈ c.runs)
    (id : String) (hk : key run = some id)
    (ho : c.runs.has (some id) (fun run => run.state = .«open») = true) : run.state = .«open» := by
  simp only [List.has, reduceCtorEq, false_or, decide_eq_true_eq, List.any_eq_true] at ho
  obtain ⟨its, hits, hkey, hstate⟩ := ho
  rw [apart_unique _ h.2 run its hr hits (hk.trans hkey.symm)]
  simpa using hstate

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

/-- **No two turns of a conversation have one id, and no two of its runs.** -/
theorem keys_apart (id : String) (log : List Event) (c : ConversationSoFar)
    (h : conversationState id log = some c) : KeysApart c :=
  keys_apart_after_all log _ c (by simp [KeysApart, Apart]) h

/-- **A run that is over stays exactly as it was,** whatever comes after it, as long as the
conversation can be read. -/
theorem over_run_stays (id : String) (log more : List Event) (c c' : ConversationSoFar)
    (h : conversationState id log = some c) (h' : conversationState id (log ++ more) = some c')
    (r : Run) (hr : r ∈ c.runs) (hs : r.state ≠ .«open») : r ∈ c'.runs := by
  unfold conversationState at h h'
  rw [List.foldlM_append] at h'
  simp only [Option.bind_eq_bind, h, Option.bind_some] at h'
  exact over_after_all more c c' (keys_apart id log c h) h' r hr hs

theorem prior_after (c c' : ConversationSoFar) (e : Event) (he : changeConversation c e = some c')
    (h : ∀ before turn after, c.turns = before ++ turn :: after → ∀ prior,
      turn.priorTurnId = some prior → ∃ t ∈ before, t.turnId = prior) :
    ∀ before turn after, c'.turns = before ++ turn :: after → ∀ prior,
      turn.priorTurnId = some prior → ∃ t ∈ before, t.turnId = prior := by
  unfold changeConversation at he
  split at he <;> simp only [guard_then, Option.some.injEq] at he
  · obtain ⟨_, hprior, _, rfl⟩ := he
    intro before turn after ht prior hp
    rcases List.eq_nil_or_concat after with rfl | ⟨between, last, rfl⟩
    · obtain ⟨rfl, hturn⟩ := List.append_inj' ht rfl
      simp only [List.cons.injEq, and_true] at hturn
      subst hturn
      simp only at hp
      simpa [hp, List.has, key] using hprior
    · exact h before turn between
        (List.append_inj' (ht.trans (by simp : _ = (before ++ turn :: between) ++ [last])) rfl).1
        prior hp
  · exact he ▸ h
  · obtain ⟨_, _, rfl⟩ := he; exact h
  · obtain ⟨_, _, rfl⟩ := he; exact h
  · obtain ⟨_, _, rfl⟩ := he; exact h
  · obtain ⟨_, rfl⟩ := he; exact h

/-- **A turn comes after one that was there before it,** or begins the conversation. -/
theorem after_one_there (id : String) (log : List Event) (c : ConversationSoFar)
    (h : conversationState id log = some c) (before after : List ConversationTurn)
    (turn : ConversationTurn) (ht : c.turns = before ++ turn :: after) (prior : String)
    (hp : turn.priorTurnId = some prior) : ∃ t ∈ before, t.turnId = prior := by
  suffices g : ∀ d : ConversationSoFar,
      (∀ before turn after, d.turns = before ++ turn :: after → ∀ prior,
        turn.priorTurnId = some prior → ∃ t ∈ before, t.turnId = prior) →
      log.foldlM changeConversation d = some c → ∃ t ∈ before, t.turnId = prior from
    g _ (by simp) h
  clear h
  induction log with
  | nil => intro d hd he; simp at he; exact hd before turn after (he ▸ ht) prior hp
  | cons e log ih =>
    intro d hd he
    simp only [List.foldlM_cons, Option.bind_eq_bind, Option.bind_eq_some_iff] at he
    obtain ⟨d', hd', he⟩ := he
    exact ih d' (prior_after d d' e hd' hd) he

/-- How many turns are the answer of each run, and that each answer is of a run that is there. -/
def AnsweredOnce (c : ConversationSoFar) : Prop :=
  (∀ run ∈ c.runs,
    c.turns.countP (·.runId = some run.runId) = if run.state = .answered then 1 else 0) ∧
  ∀ turn ∈ c.turns, ∀ id, turn.runId = some id → ∃ run ∈ c.runs, run.runId = id

/-- So it is still where the turns are as they were, and the run that changes was open and comes to no
answer by it. -/
theorem answered_change (c : ConversationSoFar) (hk : KeysApart c) (h : AnsweredOnce c) (id : String)
    (f : Run → Run) (hf : ∀ run, (f run).runId = run.runId)
    (hs : ∀ run : Run, run.state = .«open» → (f run).state ≠ .answered)
    (ho : c.runs.has (some id) (fun run => run.state = .«open») = true) :
    AnsweredOnce { c with runs := c.runs.change (some id) f } := by
  constructor
  · intro run hr
    simp only [List.change, reduceCtorEq, ite_false] at hr
    obtain ⟨its, hits, rfl⟩ := List.mem_map.mp hr
    split
    · rename_i hkey
      have hopen := only_open c hk its hits id hkey ho
      simpa [hf, hs its hopen, hopen] using h.1 its hits
    · exact h.1 its hits
  · intro turn ht its hits
    have there : its ∈ c.runs.map (·.runId) := by simpa using h.2 turn ht its hits
    rw [← change_map c.runs (some id) f (·.runId) hf] at there
    simpa using there

theorem answered_after (c c' : ConversationSoFar) (e : Event) (hk : KeysApart c) (h : AnsweredOnce c)
    (he : changeConversation c e = some c') : AnsweredOnce c' := by
  unfold changeConversation at he
  split at he <;> simp only [guard_then, Option.some.injEq] at he
  · rename_i p _
    obtain ⟨_, _, hrun, rfl⟩ := he
    constructor
    · intro run hr
      dsimp only at hr ⊢
      unfold List.change at hr
      split at hr
      · rename_i hnone
        simpa [List.countP_append, hnone] using h.1 run hr
      · obtain ⟨its, hits, rfl⟩ := List.mem_map.mp hr
        split
        · rename_i hkey
          have hkey : p.runId = some its.runId := hkey.symm
          have hopen := only_open c hk its hits its.runId rfl (hkey ▸ hrun)
          have := h.1 its hits
          simp only [hopen, reduceCtorEq, ite_false] at this
          simp [List.countP_append, hkey, this]
        · rename_i hkey
          have hkey : p.runId ≠ some its.runId := fun x => hkey x.symm
          simpa [List.countP_append, hkey] using h.1 its hits
    · intro turn ht id hid
      have there : id ∈ c.runs.map (·.runId) := by
        rcases List.mem_append.mp ht with ht | ht
        · simpa using h.2 turn ht id hid
        · rw [List.mem_singleton.mp ht] at hid
          simp only at hid
          rw [hid] at hrun
          simp only [List.has, reduceCtorEq, false_or, decide_eq_true_eq, List.any_eq_true] at hrun
          obtain ⟨run, hr, hkey, _⟩ := hrun
          exact List.mem_map.mpr ⟨run, hr, Option.some.inj hkey⟩
      rw [← change_map c.runs p.runId (fun run =>
        { run with state := .answered, ended := e.timestamp }) (·.runId) (fun _ => rfl)] at there
      simpa using there
  · exact he ▸ h
  · rename_i p _
    obtain ⟨hnew, _, rfl⟩ := he
    have hnew : ∀ run ∈ c.runs, run.runId ≠ p.runId := by simpa [List.hasNone, key] using hnew
    constructor
    · intro run hr
      rcases List.mem_append.mp hr with hr | hr
      · exact h.1 run hr
      · rw [List.mem_singleton.mp hr]
        simp only [reduceCtorEq, ite_false, List.countP_eq_zero, decide_eq_true_eq]
        intro turn ht hid
        obtain ⟨run, hr, same⟩ := h.2 turn ht _ hid
        exact hnew run hr same
    · intro turn ht id hid
      obtain ⟨run, hr, same⟩ := h.2 turn ht id hid
      exact ⟨run, List.mem_append_left _ hr, same⟩
  · obtain ⟨hopen, _, rfl⟩ := he
    exact answered_change c hk h _ _ (fun _ => rfl) (fun _ hs => by simp [hs]) hopen
  · obtain ⟨hopen, _, rfl⟩ := he
    exact answered_change c hk h _ _ (fun _ => rfl) (fun _ hs => by simp [hs]) hopen
  · rename_i p _
    obtain ⟨hopen, rfl⟩ := he
    exact answered_change c hk h _ _ (fun _ => rfl) (fun _ _ => by cases p.outcome <;> simp) hopen

/-- **A run that was answered has one turn as its answer, and any other run has none.** -/
theorem answered_once (id : String) (log : List Event) (c : ConversationSoFar)
    (h : conversationState id log = some c) (run : Run) (hr : run ∈ c.runs) :
    c.turns.countP (·.runId = some run.runId) = if run.state = .answered then 1 else 0 := by
  suffices g : ∀ d : ConversationSoFar, KeysApart d → AnsweredOnce d →
      log.foldlM changeConversation d = some c → AnsweredOnce c from
    (g _ (by simp [KeysApart, Apart]) (by simp [AnsweredOnce]) h).1 run hr
  clear h
  induction log with
  | nil => intro d _ hd he; simp at he; exact he ▸ hd
  | cons e log ih =>
    intro d hk hd he
    simp only [List.foldlM_cons, Option.bind_eq_bind, Option.bind_eq_some_iff] at he
    obtain ⟨d', hd', he⟩ := he
    exact ih d' (keys_apart_after d d' e hk hd') (answered_after d d' e hk hd hd') he

end Xynolog.Conversation
