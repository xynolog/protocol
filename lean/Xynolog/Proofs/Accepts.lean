import Xynolog.Accepts.Conversation
import Xynolog.Proofs.Conversation

/-! What is so of what the Archivist accepts about a conversation, and of every conversation that
commands made. -/

namespace Xynolog.Conversation

/-! ### What each word comes to -/

theorem need_then {α : Type} (b : Bool) (why : Refusal) (f : Unit → Or α) (x : α) :
    (need b why >>= f) = .ok x ↔ b = true ∧ f () = .ok x := by
  cases b <;> simp [need, bind, Except.bind]

theorem then_ok {α β : Type} (a : Or α) (f : α → Or β) (x : β) :
    (a >>= f) = .ok x ↔ ∃ y, a = .ok y ∧ f y = .ok x := by
  cases a <;> simp [bind, Except.bind]

theorem need_ok (b : Bool) (why : Refusal) (u : Unit) : need b why = .ok u ↔ b = true := by
  cases b <;> simp [need]

theorem needTurn_ok (c : ConversationSoFar) (t : Option String) (u : Unit) :
    needTurn c t = .ok u ↔ c.turns.has t = true := by
  cases t <;> simp [needTurn, need_ok, List.has]

theorem needRun_ok (c : ConversationSoFar) (r : String) (run : Run) (h : needRun c r = .ok run) :
    run ∈ c.runs ∧ run.runId = r := by
  unfold needRun at h
  split at h
  · simp at h
  · rename_i found hf
    obtain rfl : found = run := by simpa using h
    exact ⟨List.mem_of_find?_eq_some hf, by simpa using List.find?_some hf⟩

/-- A run that is there is what `has` finds. -/
theorem has_run (c : ConversationSoFar) (run : Run) (id : String) (p : Run → Bool)
    (hr : run ∈ c.runs) (hid : run.runId = id) (hp : p run = true) :
    c.runs.has (some id) p = true := by
  subst hid
  simp only [List.has, reduceCtorEq, false_or, decide_eq_true_eq, List.any_eq_true]
  exact ⟨run, hr, rfl, hp⟩

theorem again_none (l before : List String) (h : l.again before = none) :
    l.Nodup ∧ ∀ a ∈ l, a ∉ before := by
  induction l generalizing before with
  | nil => simp
  | cons a l ih =>
    unfold List.again at h
    split at h
    · simp at h
    · rename_i ha
      obtain ⟨hl, hb⟩ := ih _ h
      refine ⟨List.nodup_cons.mpr ⟨fun hm => hb a hm (List.mem_cons_self ..), hl⟩, ?_⟩
      intro b hm
      rcases List.mem_cons.mp hm with rfl | hm
      · exact ha
      · exact fun h' => hb b hm (List.mem_cons_of_mem _ h')

theorem nodup_some (l : List String) (h : l.Nodup) : (l.map some).Nodup :=
  List.Pairwise.map _ (fun _ _ hne => by simpa using hne) h

theorem needBegun_ok (c : ConversationSoFar) (u : Unit) :
    needBegun c = .ok u ↔ c.turns ≠ [] := by simp [needBegun, need_ok]

theorem needOpen_ok (run : Run) (u : Unit) : needOpen run = .ok u ↔ run.state = .«open» := by
  simp [needOpen, need_ok]

theorem needShown_ok (c : ConversationSoFar) (t : Option String) (a : String) (u : Unit) :
    needShown c t a = .ok u ↔ ∀ s, t = some s → s ∈ wayBack c (some a) := by
  cases t <;> simp [needShown, need_ok]

theorem needContent_ok (r : Record) (id : String) (why : Refusal) (text : ResourceAtChecksum)
    (h : r.needContent id why = .ok text) : text.resourceId = id := by
  unfold Record.needContent at h
  split at h
  · simp at h
  · obtain rfl := Except.ok.inj h; rfl

/-- What `mapM` comes to has a thing for each, in order. -/
theorem mapM_ok {α β : Type} (f : α → Or β) (g : β → α) (p : β → Prop)
    (hf : ∀ a b, f a = .ok b → g b = a ∧ p b) (l : List α) (m : List β) (h : l.mapM f = .ok m) :
    m.map g = l ∧ ∀ b ∈ m, p b := by
  induction l generalizing m with
  | nil =>
    obtain rfl : [] = m := by simpa [pure, Except.pure] using h
    simp
  | cons a l ih =>
    simp only [List.mapM_cons, then_ok] at h
    obtain ⟨b, hb, bs, hbs, h⟩ := h
    obtain rfl : b :: bs = m := by simpa [pure, Except.pure] using h
    obtain ⟨hg, hp⟩ := hf a b hb
    obtain ⟨hgs, hps⟩ := ih bs hbs
    exact ⟨by simp [hg, hgs], by simpa using ⟨hp, hps⟩⟩

/-! ### What each rule records, and what was so -/

theorem addTurn_ok (r : Record) (q : YieldAddTurnCommand) (l : List Payload)
    (h : addTurn r q = .ok l) : ∃ message : ResourceAtChecksum, message.resourceId = q.resourceId ∧
      l = [.yieldTurnAdded {
        conversationId := q.conversationId, turnId := q.turnId, priorTurnId := q.priorTurnId
        message := message, runId := q.runId }] ∧
      r.conversation.turns.hasNone (some q.turnId) = true ∧
      r.conversation.turns.has q.priorTurnId = true ∧
      ∀ id, q.runId = some id → ∃ run ∈ r.conversation.runs, run.runId = id ∧
        run.state = .«open» ∧ run.answersTurnId ∈ wayBack r.conversation q.priorTurnId := by
  unfold addTurn at h
  simp only [then_ok, need_ok, needTurn_ok] at h
  obtain ⟨_, hnew, message, hm, _, hprior, h⟩ := h
  refine ⟨message, needContent_ok _ _ _ _ hm, ?_⟩
  split at h
  · rename_i id hid
    simp only [then_ok, need_ok, needOpen_ok, decide_eq_true_eq] at h
    obtain ⟨run, hrun, _, hopen, _, hway, h⟩ := h
    obtain ⟨hmem, hrid⟩ := needRun_ok _ _ _ hrun
    refine ⟨(Except.ok.inj h).symm, hnew, hprior, ?_⟩
    intro id' hid'
    obtain rfl : id = id' := Option.some.inj (hid.symm.trans hid')
    exact ⟨run, hmem, hrid, hopen, hway⟩
  · rename_i hno
    exact ⟨(Except.ok.inj h).symm, hnew, hprior, fun id hid => absurd hid (hno id)⟩

theorem nameConversation_ok (r : Record) (q : MarkNameConversationCommand) (l : List Payload)
    (h : nameConversation r q = .ok l) : r.conversation.turns ≠ [] ∧
      (l = [] ∨ l = [.markConversationNamed {
        conversationId := q.conversationId, name := q.name }]) := by
  unfold nameConversation at h
  simp only [then_ok, needBegun_ok] at h
  obtain ⟨_, hb, h⟩ := h
  refine ⟨hb, ?_⟩
  split at h
  · exact .inl (Except.ok.inj h).symm
  · exact .inr (Except.ok.inj h).symm

theorem startRun_ok (r : Record) (q : ConversationStartRunCommand) (l : List Payload)
    (h : startRun r q = .ok l) : ∃ texts : List ResourceAtChecksum,
      l = [.conversationRunStarted {
        conversationId := q.conversationId, runId := q.runId, answersTurnId := q.answersTurnId
        given := texts, shownFromTurnId := q.shownFromTurnId
        callsShownFromTurnId := q.callsShownFromTurnId }] ∧
      texts.map (·.resourceId) = q.givenResourceIds ∧
      (∀ text ∈ texts, r.madeAs text.resourceId = some .instructions ∨
        r.madeAs text.resourceId = some .toolDefinitions) ∧
      r.conversation.turns ≠ [] ∧
      r.conversation.runs.hasNone (some q.runId) = true ∧
      r.conversation.turns.has (some q.answersTurnId) = true ∧
      q.shownFromTurnId ∈ wayBack r.conversation (some q.answersTurnId) ∧
      ∀ t, q.callsShownFromTurnId = some t →
        t ∈ wayBack r.conversation (some q.answersTurnId) := by
  unfold startRun at h
  simp only [then_ok, need_ok, needBegun_ok, needTurn_ok, needShown_ok] at h
  obtain ⟨_, hb, _, hnew, _, ha, _, _, _, _, _, hs, _, hc, texts, ht, h⟩ := h
  have ⟨hids, hmade⟩ := mapM_ok _ (·.resourceId)
    (fun text => r.madeAs text.resourceId = some .instructions ∨
      r.madeAs text.resourceId = some .toolDefinitions) (by
      intro id text one
      simp only [then_ok, need_ok, decide_eq_true_eq] at one
      obtain ⟨_, hmade, hcontent⟩ := one
      have := needContent_ok _ _ _ _ hcontent
      exact ⟨this, this ▸ hmade⟩) _ _ ht
  exact ⟨texts, (Except.ok.inj h).symm, hids, hmade, hb, hnew, ha, hs _ rfl, hc⟩

theorem callTools_ok (r : Record) (q : ConversationCallToolsCommand) (l : List Payload)
    (h : callTools r q = .ok l) :
      l = [.conversationToolsCalled {
        conversationId := q.conversationId, runId := q.runId, said := q.said, calls := q.calls }] ∧
      r.conversation.turns ≠ [] ∧
      ∃ run ∈ r.conversation.runs, run.runId = q.runId ∧ run.state = .«open» ∧
        (run.steps.flatMap (·.calls)).takes q.calls = true := by
  unfold callTools at h
  simp only [then_ok, needBegun_ok] at h
  obtain ⟨_, hb, run, hrun, h⟩ := h
  obtain ⟨hmem, hrid⟩ := needRun_ok _ _ _ hrun
  split at h
  · simp [throw, throwThe, MonadExceptOf.throw, bind, Except.bind] at h
  · rename_i hno
    simp only [then_ok, needOpen_ok] at h
    obtain ⟨_, hopen, h⟩ := h
    refine ⟨(Except.ok.inj h).symm, hb, run, hmem, hrid, hopen, ?_⟩
    have := nodup_some _ (again_none _ _ (Option.eq_none_iff_forall_not_mem.mpr hno)).1
    simp only [List.takes, decide_eq_true_eq]
    simpa [key, Function.comp_def] using this

theorem returnTool_ok (r : Record) (q : ConversationReturnToolCommand) (l : List Payload)
    (h : returnTool r q = .ok l) :
      l = [.conversationToolReturned {
        conversationId := q.conversationId, runId := q.runId, callId := q.callId
        outcome := q.outcome, told := q.told }] ∧
      r.conversation.turns ≠ [] ∧
      ∃ run ∈ r.conversation.runs, run.runId = q.runId ∧ run.state = .«open» ∧
        (run.steps.any fun step =>
          step.calls.has (some q.callId) fun call => call.result = none) = true := by
  unfold returnTool at h
  simp only [then_ok, need_ok, needBegun_ok, needOpen_ok] at h
  obtain ⟨_, hb, run, hrun, _, hnone, _, hopen, _, hhas, h⟩ := h
  obtain ⟨hmem, hrid⟩ := needRun_ok _ _ _ hrun
  refine ⟨(Except.ok.inj h).symm, hb, run, hmem, hrid, hopen, ?_⟩
  simp only [decide_eq_true_eq] at hnone
  simp only [List.has, List.hasNone, reduceCtorEq, false_or, decide_eq_true_eq, List.any_eq_true,
    List.mem_flatMap] at hnone hhas ⊢
  rcases hnone with hnone | ⟨call, ⟨step, hs, hc⟩, hk⟩
  · obtain ⟨call, hc, hk, _⟩ := hhas
    exact absurd ⟨call, hc, hk⟩ hnone
  · exact ⟨step, hs, call, hc, hk⟩

theorem endRun_ok (r : Record) (q : ConversationEndRunCommand) (l : List Payload)
    (h : endRun r q = .ok l) :
      l = [.conversationRunEnded {
        conversationId := q.conversationId, runId := q.runId
        outcome := q.outcome, reason := q.reason }] ∧
      r.conversation.turns ≠ [] ∧
      ∃ run ∈ r.conversation.runs, run.runId = q.runId ∧ run.state = .«open» := by
  unfold endRun at h
  simp only [then_ok, needBegun_ok, needOpen_ok] at h
  obtain ⟨_, hb, run, hrun, _, hopen, h⟩ := h
  obtain ⟨hmem, hrid⟩ := needRun_ok _ _ _ hrun
  exact ⟨(Except.ok.inj h).symm, hb, run, hmem, hrid, hopen⟩

/-- What a command would have recorded by its rule. -/
def ruled (r : Record) : Command → Or (List Payload)
  | .yieldAddTurn q => addTurn r q
  | .markNameConversation q => nameConversation r q
  | .conversationStartRun q => startRun r q
  | .conversationCallTools q => callTools r q
  | .conversationReturnTool q => returnTool r q
  | .conversationEndRun q => endRun r q

/-- An event is in the log that the command would have recorded, by whoever asks. -/
def SentBefore (r : Record) (asked : Asked Command) : Prop :=
  ∃ e ∈ r.log, e.userId = asked.sender ∧ asked.ask.says e.payload = true

theorem accept_ok (r : Record) (asked : Asked Command) (recorded : List Recorded)
    (h : accept r asked = .ok recorded) :
    (SentBefore r asked ∧ recorded = []) ∨
    (¬ SentBefore r asked ∧ ∃ l, ruled r asked.ask = .ok l ∧
      recorded = l.map fun payload =>
        { userId := asked.sender, instrument := asked.ask.instrument, payload := payload }) := by
  unfold accept at h
  split at h
  · rename_i hany
    refine .inl ⟨?_, (Except.ok.inj h).symm⟩
    simpa [SentBefore, List.any_eq_true] using hany
  · rename_i hany
    refine .inr ⟨by simpa [SentBefore, List.any_eq_true] using hany, ?_⟩
    cases hq : asked.ask <;> simp only [hq, then_ok] at h <;>
      (obtain ⟨l, hl, h⟩ := h; exact ⟨l, hl, (Except.ok.inj h).symm⟩)

/-! ### What is promised of one command -/

/-- **What is sent again under its id is recorded once,** whatever has been recorded since. A name has
no id, and no event says that one was asked for. -/
theorem sent_again (r : Record) (asked : Asked Command) (h : SentBefore r asked) :
    accept r asked = .ok [] := by
  unfold accept
  rw [ite_eq_left (by simpa [SentBefore, List.any_eq_true] using h)]
  rfl

/-- **Every event is recorded of whoever asked, with what they said they did it with.** -/
theorem recorded_of_who_asks (r : Record) (asked : Asked Command) (recorded : List Recorded)
    (h : accept r asked = .ok recorded) (one : Recorded) (ho : one ∈ recorded) :
    one.userId = asked.sender ∧ one.instrument = asked.ask.instrument := by
  rcases accept_ok r asked recorded h with ⟨_, rfl⟩ | ⟨_, l, _, rfl⟩
  · simp at ho
  · obtain ⟨_, _, rfl⟩ := List.mem_map.mp ho; exact ⟨rfl, rfl⟩

/-- **A command has one event recorded at most, and that one fits,** so the conversation can still be
read. -/
theorem recorded_fits (r : Record) (asked : Asked Command) (recorded : List Recorded)
    (h : accept r asked = .ok recorded) :
    recorded = [] ∨ ∃ one, recorded = [one] ∧
      ∀ e : Event, e.payload = one.payload → (changeConversation r.conversation e).isSome := by
  rcases accept_ok r asked recorded h with ⟨_, rfl⟩ | ⟨_, l, hl, rfl⟩
  · exact .inl rfl
  cases hq : asked.ask <;> simp only [hq, ruled] at hl
  case yieldAddTurn q =>
    obtain ⟨message, _, rfl, hnew, hprior, hrun⟩ := addTurn_ok r q l hl
    refine .inr ⟨_, rfl, fun e he => ?_⟩
    have ho : r.conversation.runs.has q.runId (fun run => run.state = .«open») = true := by
      cases hid : q.runId with
      | none => simp [List.has]
      | some id =>
        obtain ⟨run, hmem, hrid, hopen, _⟩ := hrun id hid
        exact has_run _ run id _ hmem hrid (by simpa using hopen)
    simp [changeConversation, he, guard, hnew, hprior, ho]
  case markNameConversation q =>
    rcases (nameConversation_ok r q l hl).2 with rfl | rfl
    · exact .inl rfl
    · exact .inr ⟨_, rfl, fun e he => by simp [changeConversation, he]⟩
  case conversationStartRun q =>
    obtain ⟨texts, rfl, _, _, _, hnew, ha, _⟩ := startRun_ok r q l hl
    exact .inr ⟨_, rfl, fun e he => by simp [changeConversation, he, guard, hnew, ha]⟩
  case conversationCallTools q =>
    obtain ⟨rfl, _, run, hmem, hrid, hopen, ht⟩ := callTools_ok r q l hl
    refine .inr ⟨_, rfl, fun e he => ?_⟩
    have h1 := has_run _ run q.runId (fun run : Run => run.state = .«open») hmem hrid
      (by simpa using hopen)
    have h2 := has_run _ run q.runId
      (fun run : Run => (run.steps.flatMap (·.calls)).takes q.calls) hmem hrid ht
    simp [changeConversation, he, guard, h1, h2]
  case conversationReturnTool q =>
    obtain ⟨rfl, _, run, hmem, hrid, hopen, ht⟩ := returnTool_ok r q l hl
    refine .inr ⟨_, rfl, fun e he => ?_⟩
    have h1 := has_run _ run q.runId (fun run : Run => run.state = .«open») hmem hrid
      (by simpa using hopen)
    have h2 := has_run _ run q.runId (fun run : Run => run.steps.any fun step =>
      step.calls.has (some q.callId) fun call => call.result = none) hmem hrid ht
    simp [changeConversation, he, guard, h1, h2]
  case conversationEndRun q =>
    obtain ⟨rfl, _, run, hmem, hrid, hopen⟩ := endRun_ok r q l hl
    refine .inr ⟨_, rfl, fun e he => ?_⟩
    have h1 := has_run _ run q.runId (fun run : Run => run.state = .«open») hmem hrid
      (by simpa using hopen)
    simp [changeConversation, he, guard, h1]

/-- **What is recorded is what was asked,** so a command is known when it is sent again: any but a name. -/
theorem recorded_is_asked (r : Record) (asked : Asked Command) (recorded : List Recorded)
    (h : accept r asked = .ok recorded) (one : Recorded) (ho : one ∈ recorded) :
    asked.ask.says one.payload = true ∨ ∃ q, asked.ask = .markNameConversation q ∧
      one.payload = .markConversationNamed { conversationId := q.conversationId, name := q.name } := by
  rcases accept_ok r asked recorded h with ⟨_, rfl⟩ | ⟨_, l, hl, rfl⟩
  · simp at ho
  obtain ⟨p, hp, rfl⟩ := List.mem_map.mp ho
  cases hq : asked.ask <;> simp only [hq, ruled] at hl
  case yieldAddTurn q =>
    obtain ⟨message, hm, rfl, _⟩ := addTurn_ok r q l hl
    obtain rfl := List.mem_singleton.mp hp
    simp [Command.says, hm]
  case markNameConversation q =>
    rcases (nameConversation_ok r q l hl).2 with rfl | rfl
    · simp at hp
    · obtain rfl := List.mem_singleton.mp hp; exact .inr ⟨q, rfl, rfl⟩
  case conversationStartRun q =>
    obtain ⟨texts, rfl, ht, _⟩ := startRun_ok r q l hl
    obtain rfl := List.mem_singleton.mp hp
    simp [Command.says, ht]
  case conversationCallTools q =>
    obtain ⟨rfl, _⟩ := callTools_ok r q l hl
    obtain rfl := List.mem_singleton.mp hp; simp [Command.says]
  case conversationReturnTool q =>
    obtain ⟨rfl, _⟩ := returnTool_ok r q l hl
    obtain rfl := List.mem_singleton.mp hp; simp [Command.says]
  case conversationEndRun q =>
    obtain ⟨rfl, _⟩ := endRun_ok r q l hl
    obtain rfl := List.mem_singleton.mp hp; simp [Command.says]

/-- A command, but for the conversation it is about, what it was done with, and how a number in it is
written. -/
def Command.asked : Command → Command
  | .yieldAddTurn q => .yieldAddTurn { q with conversationId := "", instrument := none }
  | .markNameConversation q => .markNameConversation { q with conversationId := "", instrument := none }
  | .conversationStartRun q => .conversationStartRun { q with conversationId := "", instrument := none }
  | .conversationCallTools q =>
    .conversationCallTools { q with conversationId := "", instrument := none, calls := q.calls.byValue }
  | .conversationReturnTool q =>
    .conversationReturnTool { q with conversationId := "", instrument := none }
  | .conversationEndRun q => .conversationEndRun { q with conversationId := "", instrument := none }

/-- **No command is taken for another that was recorded.** Two about one conversation that one event says
are the same, but for what each was done with and how a number in it is written. -/
theorem one_event_one_command (a b : Command) (p : Payload)
    (ha : a.says p = true) (hb : b.says p = true) : a.asked = b.asked := by
  cases p <;> cases a <;> simp only [Command.says, Bool.false_eq_true, decide_eq_true_eq] at ha <;>
    cases b <;> simp only [Command.says, Bool.false_eq_true, decide_eq_true_eq] at hb <;>
    simp_all [Command.asked]

/-- **A run is given only texts that were made to be given:** instructions, or tool definitions. -/
theorem given_were_made_to_be (r : Record) (asked : Asked Command) (recorded : List Recorded)
    (h : accept r asked = .ok recorded) (one : Recorded) (ho : one ∈ recorded)
    (p : RunStartedPayload) (hp : one.payload = .conversationRunStarted p) :
    ∀ text ∈ p.given, r.madeAs text.resourceId = some .instructions ∨
      r.madeAs text.resourceId = some .toolDefinitions := by
  rcases accept_ok r asked recorded h with ⟨_, rfl⟩ | ⟨_, l, hl, rfl⟩
  · simp at ho
  obtain ⟨_, hm, rfl⟩ := List.mem_map.mp ho
  simp only at hp; subst hp
  cases hq : asked.ask <;> simp only [hq, ruled] at hl
  case yieldAddTurn q => obtain ⟨_, _, rfl, _⟩ := addTurn_ok r q l hl; simp at hm
  case markNameConversation q => rcases (nameConversation_ok r q l hl).2 with rfl | rfl <;> simp at hm
  case conversationStartRun q =>
    obtain ⟨texts, rfl, _, hmade, _⟩ := startRun_ok r q l hl
    obtain rfl : p = _ := by simpa using hm
    exact hmade
  case conversationCallTools q => obtain ⟨rfl, _⟩ := callTools_ok r q l hl; simp at hm
  case conversationReturnTool q => obtain ⟨rfl, _⟩ := returnTool_ok r q l hl; simp at hm
  case conversationEndRun q => obtain ⟨rfl, _⟩ := endRun_ok r q l hl; simp at hm

end Xynolog.Conversation
