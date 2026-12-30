import Xynolog.Proofs.Accepts

/-! What is so of every conversation that commands made. -/

namespace Xynolog.Conversation

/-- A log of the conversation `id` that commands made: each is asked of the record as it then is,
whatever resources there are, and what it has recorded comes next. A command has one event recorded at
most (`recorded_fits`), so one that a crash cut short left it, or left nothing. -/
inductive Made (id : String) : List Event → Prop where
  | none : Made id []
  | next (r : Record) (asked : Asked Command) (recorded : List Recorded) (one : Recorded) (e : Event) :
      Made id r.log → conversationState id r.log = some r.conversation →
      accept r asked = .ok recorded → one ∈ recorded →
      e.payload = one.payload → e.userId = one.userId → e.instrument = one.instrument →
      Made id (r.log ++ [e])

theorem state_next (id : String) (log : List Event) (c : ConversationSoFar) (e : Event)
    (h : conversationState id log = some c) :
    conversationState id (log ++ [e]) = changeConversation c e := by
  unfold conversationState at h ⊢
  rw [List.foldlM_append]
  simp [h]

/-- **Every conversation that commands made can be read:** each of its events fits. -/
theorem made_is_read (id : String) (log : List Event) (h : Made id log) :
    (conversationState id log).isSome := by
  cases h with
  | none => simp [conversationState]
  | next r asked recorded one e _ hc ha ho hp _ _ =>
    rw [state_next id r.log r.conversation e hc]
    rcases recorded_fits r asked recorded ha with rfl | ⟨its, rfl, fits⟩
    · simp at ho
    · exact fits e (hp.trans (by rw [List.mem_singleton.mp ho]))

/-- **A conversation that commands made begins with a turn.** -/
theorem begins_with_a_turn (id : String) (log : List Event) (h : Made id log) (e : Event)
    (he : log.head? = some e) : ∃ p, e.payload = .yieldTurnAdded p := by
  induction h generalizing e with
  | none => simp at he
  | next r asked recorded one e' _ hc ha ho hp _ _ ih =>
    cases hl : r.log with
    | cons first rest => exact ih e (by simpa [hl] using he)
    | nil =>
      obtain rfl : e' = e := by simpa [hl] using he
      have hempty : r.conversation.turns = [] := by
        rw [hl] at hc
        simp only [conversationState, List.foldlM_nil, Option.pure_def, Option.some.injEq] at hc
        simp [← hc]
      rcases accept_ok r asked recorded ha with ⟨_, rfl⟩ | ⟨_, l, hrule, rfl⟩
      · simp at ho
      obtain ⟨_, hm, rfl⟩ := List.mem_map.mp ho
      cases hq : asked.ask <;> simp only [hq, ruled] at hrule
      case yieldAddTurn q =>
        obtain ⟨_, _, rfl, _⟩ := addTurn_ok r q l hrule
        exact ⟨_, hp.trans (List.mem_singleton.mp hm)⟩
      case markNameConversation q => exact absurd hempty (nameConversation_ok r q l hrule).1
      case conversationStartRun q =>
        obtain ⟨_, _, _, _, hb, _⟩ := startRun_ok r q l hrule; exact absurd hempty hb
      case conversationCallTools q => exact absurd hempty (callTools_ok r q l hrule).2.1
      case conversationReturnTool q => exact absurd hempty (returnTool_ok r q l hrule).2.1
      case conversationEndRun q => exact absurd hempty (endRun_ok r q l hrule).2.1

/-! ### The way back -/

/-- `wayBack`, of a list of turns. -/
def back (turns : List ConversationTurn) (t : Option String) : List String :=
  (turns.foldr (init := (t, [])) fun turn (next, passed) =>
    if some turn.turnId = next then (turn.priorTurnId, turn.turnId :: passed)
    else (next, passed)).2

theorem wayBack_eq (c : ConversationSoFar) (t : Option String) : wayBack c t = back c.turns t := rfl

/-- What is on the way back from a turn is so of a turn that is there. -/
theorem back_there (turns : List ConversationTurn) (t : Option String) (a : String)
    (h : a ∈ back turns t) : ∃ turn ∈ turns, some turn.turnId = t := by
  apply Classical.byContradiction
  intro hno
  have : turns.foldr (init := (t, ([] : List String))) (fun turn (next, passed) =>
      if some turn.turnId = next then (turn.priorTurnId, turn.turnId :: passed)
      else (next, passed)) = (t, []) := by
    clear h
    induction turns with
    | nil => rfl
    | cons turn rest ih =>
      rw [List.foldr_cons, ih (fun ⟨x, hx, hk⟩ => hno ⟨x, List.mem_cons_of_mem _ hx, hk⟩)]
      have : some turn.turnId ≠ t := fun hk => hno ⟨turn, List.mem_cons_self .., hk⟩
      simp [this]
  simp [back, this] at h

/-- A turn that is added is on no way back that there was. -/
theorem back_kept (turns : List ConversationTurn) (new : ConversationTurn) (t : Option String)
    (a : String) (hnew : ∀ turn ∈ turns, turn.turnId ≠ new.turnId) (h : a ∈ back turns t) :
    a ∈ back (turns ++ [new]) t := by
  obtain ⟨turn, ht, hk⟩ := back_there turns t a h
  have : some new.turnId ≠ t := fun hk' => hnew turn ht (Option.some.inj (hk.trans hk'.symm))
  simpa [back, List.foldr_append, this] using h

/-! ### What is so of the turns and the runs that commands made -/

/-- **An answer comes after its question:** a turn that a run made has the turn that the run answers on
its way back. -/
def AnswersComeAfter (c : ConversationSoFar) : Prop :=
  ∀ turn ∈ c.turns, ∀ id, turn.runId = some id →
    ∃ run ∈ c.runs, run.runId = id ∧ run.answersTurnId ∈ wayBack c turn.priorTurnId

/-- **A run is shown only what is on the way back** from the turn it answers: that turn, or one before
it on its branch. So is what the calls are shown from. -/
def ShownFromTheWayBack (c : ConversationSoFar) : Prop :=
  ∀ run ∈ c.runs, run.shownFromTurnId ∈ wayBack c (some run.answersTurnId) ∧
    ∀ t, run.callsShownFromTurnId = some t → t ∈ wayBack c (some run.answersTurnId)

/-- What no later event changes of a run: which it is, what it answers and where it is shown from. -/
def Run.fixed (run : Run) : String × String × String × Option String :=
  (run.runId, run.answersTurnId, run.shownFromTurnId, run.callsShownFromTurnId)

theorem change_fixed (runs : List Run) (k : Option String) (f : Run → Run)
    (hf : ∀ run, (f run).fixed = run.fixed) : (runs.change k f).map Run.fixed = runs.map Run.fixed := by
  unfold List.change
  split
  · rfl
  · rw [List.map_map]
    apply List.map_congr_left
    intro run _
    simp only [Function.comp]
    split
    · exact hf run
    · rfl

theorem of_fixed (runs runs' : List Run) (h : runs'.map Run.fixed = runs.map Run.fixed) (run : Run)
    (hr : run ∈ runs') : ∃ its ∈ runs, its.fixed = run.fixed := by
  have : run.fixed ∈ runs.map Run.fixed := h ▸ List.mem_map_of_mem hr
  simpa using this

/-- Both are so still where the turns are as they were, and so is what is fixed of each run. -/
theorem kept (c c' : ConversationSoFar) (ht : c'.turns = c.turns)
    (hr : c'.runs.map Run.fixed = c.runs.map Run.fixed)
    (h : AnswersComeAfter c ∧ ShownFromTheWayBack c) :
    AnswersComeAfter c' ∧ ShownFromTheWayBack c' := by
  constructor
  · intro turn hm id hid
    obtain ⟨run, hrun, hk, hway⟩ := h.1 turn (ht ▸ hm) id hid
    obtain ⟨its, hits, hf⟩ := of_fixed c'.runs c.runs hr.symm run hrun
    simp only [Run.fixed, Prod.mk.injEq] at hf
    exact ⟨its, hits, hf.1.trans hk, by rw [wayBack_eq, ht, hf.2.1]; exact hway⟩
  · intro run hm
    obtain ⟨its, hits, hf⟩ := of_fixed c.runs c'.runs hr run hm
    simp only [Run.fixed, Prod.mk.injEq] at hf
    obtain ⟨_, ha, hs, hc⟩ := hf
    simp only [wayBack_eq, ht, ← ha, ← hs, ← hc]
    exact h.2 its hits

theorem made_goes_back (id : String) (log : List Event) (h : Made id log) (c : ConversationSoFar)
    (hc : conversationState id log = some c) : AnswersComeAfter c ∧ ShownFromTheWayBack c := by
  induction h generalizing c with
  | none =>
    simp only [conversationState, List.foldlM_nil, Option.pure_def, Option.some.injEq] at hc
    subst hc
    exact ⟨fun _ h => by simp at h, fun _ h => by simp at h⟩
  | next r asked recorded one e _ hbefore ha ho hp _ _ ih =>
    have ih := ih r.conversation hbefore
    rw [state_next id r.log r.conversation e hbefore] at hc
    rcases accept_ok r asked recorded ha with ⟨_, rfl⟩ | ⟨_, l, hrule, rfl⟩
    · simp at ho
    obtain ⟨p, hm, rfl⟩ := List.mem_map.mp ho
    simp only at hp
    cases hq : asked.ask <;> simp only [hq, ruled] at hrule
    case yieldAddTurn q =>
      obtain ⟨message, _, rfl, hnew, hprior, hrun⟩ := addTurn_ok r q l hrule
      rw [List.mem_singleton.mp hm] at hp
      simp only [changeConversation, hp, guard_then, Option.some.injEq] at hc
      obtain ⟨_, _, _, rfl⟩ := hc
      have hnew : ∀ turn ∈ r.conversation.turns, turn.turnId ≠ q.turnId := by
        simpa [List.hasNone, key] using hnew
      have hfixed := change_fixed r.conversation.runs q.runId
        (fun run => { run with state := .answered, ended := e.timestamp }) (fun _ => rfl)
      constructor
      · intro turn hturn id hid
        have : ∃ run ∈ r.conversation.runs, run.runId = id ∧
            run.answersTurnId ∈ wayBack r.conversation turn.priorTurnId := by
          rcases List.mem_append.mp hturn with hold | hadded
          · exact ih.1 turn hold id hid
          · obtain rfl := List.mem_singleton.mp hadded
            obtain ⟨run, hmem, hrid, _, hway⟩ := hrun id hid
            exact ⟨run, hmem, hrid, hway⟩
        obtain ⟨run, hmem, hrid, hway⟩ := this
        obtain ⟨its, hits, hf⟩ := of_fixed _ _ hfixed.symm run hmem
        simp only [Run.fixed, Prod.mk.injEq] at hf
        refine ⟨its, hits, hf.1.trans hrid, ?_⟩
        rw [hf.2.1]
        exact back_kept _ _ _ _ hnew hway
      · intro run hmem
        obtain ⟨its, hits, hf⟩ := of_fixed _ _ hfixed run hmem
        simp only [Run.fixed, Prod.mk.injEq] at hf
        obtain ⟨_, ha, hs, hc⟩ := hf
        rw [← ha, ← hs, ← hc]
        exact ⟨back_kept _ _ _ _ hnew (ih.2 its hits).1,
          fun t ht => back_kept _ _ _ _ hnew ((ih.2 its hits).2 t ht)⟩
    case markNameConversation q =>
      rcases (nameConversation_ok r q l hrule).2 with rfl | rfl
      · simp at hm
      rw [List.mem_singleton.mp hm] at hp
      simp only [changeConversation, hp, Option.some.injEq] at hc
      subst hc
      exact kept r.conversation _ rfl rfl ih
    case conversationStartRun q =>
      obtain ⟨texts, rfl, _, _, _, _, _, hs, hcalls⟩ := startRun_ok r q l hrule
      rw [List.mem_singleton.mp hm] at hp
      simp only [changeConversation, hp, guard_then, Option.some.injEq] at hc
      obtain ⟨_, _, rfl⟩ := hc
      constructor
      · intro turn hturn id hid
        obtain ⟨run, hmem, hk, hway⟩ := ih.1 turn hturn id hid
        exact ⟨run, List.mem_append_left _ hmem, hk, hway⟩
      · intro run hmem
        rcases List.mem_append.mp hmem with hold | hadded
        · exact ih.2 run hold
        · obtain rfl := List.mem_singleton.mp hadded
          exact ⟨hs, hcalls⟩
    case conversationCallTools q =>
      obtain ⟨rfl, _⟩ := callTools_ok r q l hrule
      rw [List.mem_singleton.mp hm] at hp
      simp only [changeConversation, hp, guard_then, Option.some.injEq] at hc
      obtain ⟨_, _, rfl⟩ := hc
      exact kept r.conversation _ rfl (by dsimp only; apply change_fixed; intro _; rfl) ih
    case conversationReturnTool q =>
      obtain ⟨rfl, _⟩ := returnTool_ok r q l hrule
      rw [List.mem_singleton.mp hm] at hp
      simp only [changeConversation, hp, guard_then, Option.some.injEq] at hc
      obtain ⟨_, _, rfl⟩ := hc
      exact kept r.conversation _ rfl (by dsimp only; apply change_fixed; intro _; rfl) ih
    case conversationEndRun q =>
      obtain ⟨rfl, _⟩ := endRun_ok r q l hrule
      rw [List.mem_singleton.mp hm] at hp
      simp only [changeConversation, hp, guard_then, Option.some.injEq] at hc
      obtain ⟨_, rfl⟩ := hc
      exact kept r.conversation _ rfl (by dsimp only; apply change_fixed; intro _; rfl) ih

/-- **In a conversation that commands made, an answer comes after its question:** the turn that a run
answers is on the way back from the one that is its answer. -/
theorem answers_come_after (id : String) (log : List Event) (h : Made id log) (c : ConversationSoFar)
    (hc : conversationState id log = some c) : AnswersComeAfter c :=
  (made_goes_back id log h c hc).1

/-- **In a conversation that commands made, a run is shown only what is on the way back** from the turn it
answers. -/
theorem shown_from_the_way_back (id : String) (log : List Event) (h : Made id log)
    (c : ConversationSoFar) (hc : conversationState id log = some c) : ShownFromTheWayBack c :=
  (made_goes_back id log h c hc).2

end Xynolog.Conversation
