import Xynolog.Control.Turns
import Xynolog.Proofs.Control.Calls

/-! What is so of the launcher's control server after any steps that can happen. LAUNCHER-CONTROL.md shows
each theorem here whose comment begins in bold. -/

namespace Xynolog.Control

/-- The server after `steps`, or none where one of them can't happen. -/
def Server.after (s : Server) (steps : List Step) : Option Server := steps.foldlM Server.step s

/-- The operations that began, in the order they were given the turn. -/
def begun (steps : List Step) : List Nat := steps.flatMap fun
  | .begin n => [n]
  | _ => []

theorem guard_then {α : Type} (p : Prop) [Decidable p] (f : Unit → Option α) (x : α) :
    ((guard p : Option Unit) >>= f) = some x ↔ p ∧ f () = some x := by
  by_cases h : p <;> simp [guard, h, failure]

theorem runs_iff {s : Server} {n : Nat} : s.runs n = true ↔
    ∃ h, s.work[n]? = some (.runs h) := by
  unfold Server.runs
  cases s.work[n]? with
  | none => simp
  | some w => cases w <;> simp [Work.isRunning]

theorem runs_lt {s : Server} {n : Nat} (h : s.runs n = true) : n < s.work.length := by
  obtain ⟨_, h⟩ := runs_iff.mp h
  exact (List.getElem?_eq_some_iff.mp h).1

/-- What `set` leaves at `m`. -/
theorem set_at {l : List Work} {n : Nat} (h : n < l.length) (w : Work) (m : Nat) :
    (l.set n w)[m]? = if n = m then some w else l[m]? := by
  by_cases e : n = m
  · subst e; simp [h]
  · simp [List.getElem?_set_ne e, e]

/-- A step does with the calls nothing but what can be done with them. -/
theorem carried_cancel (s : Server) (n : Nat) :
    (s.cancel n).calls = s.calls.answer n (.cancelled (mayStillRun := !(s.work[n]? = some .waits))) := by
  unfold Server.cancel; split <;> simp_all

theorem carried_cancels (l : List Nat) (s : Server) :
    ∃ done, (l.foldl Server.cancel s).calls = s.calls.after done := by
  induction l generalizing s with
  | nil => exact ⟨[], rfl⟩
  | cons n l ih =>
    obtain ⟨done, h⟩ := ih (s.cancel n)
    exact ⟨.answer n (.cancelled (!(s.work[n]? = some .waits))) :: done, by
      rw [List.foldl_cons, h, carried_cancel]; rfl⟩

theorem carried_step {s t : Server} (step : Step) (h : s.step step = some t) :
    ∃ done, t.calls = s.calls.after done := by
  cases step <;> simp only [Server.step, guard_then] at h
  case ask id _ =>
    obtain ⟨_, h⟩ := h
    split at h <;> simp at h <;> subst h <;> exact ⟨[.ask id], rfl⟩
  case cancel id =>
    obtain ⟨_, h⟩ := h
    split at h <;> simp at h <;> subst h
    · exact ⟨[.answer _ _], carried_cancel ..⟩
    · exact ⟨[], rfl⟩
  case close => obtain ⟨_, h⟩ := h; simp at h; subst h; exact carried_cancels ..
  case begin => obtain ⟨_, h⟩ := h; simp at h; subst h; exact ⟨[], rfl⟩
  case tell n => obtain ⟨_, h⟩ := h; simp at h; subst h; exact ⟨[.tell n], rfl⟩
  case giveUpTurn => obtain ⟨_, h⟩ := h; simp at h; subst h; exact ⟨[], rfl⟩
  case finish n => obtain ⟨_, h⟩ := h; simp at h; subst h; exact ⟨[.answer n .ended], rfl⟩

/-! ### What holds after any steps -/

structure Kept (had : List Nat) (s : Server) : Prop where
  sound : Sound s.calls
  size : s.calls.calls.length = s.work.length
  one : ∀ m n : Nat, s.work[m]? = some (.runs true) → s.work[n]? = some (.runs true) → m = n
  order : had.Pairwise (· < ·)
  had_lt : ∀ n ∈ had, n < s.work.length
  /-- Who has had the turn came before who waits for it. -/
  before : ∀ m n : Nat, m ∈ had → s.work[n]? = some .waits → m < n
  waits_open : ∀ n : Nat, s.work[n]? = some .waits → s.calls.isAnswered n = false
  open_goes : ∀ n : Nat, n < s.work.length → s.calls.isAnswered n = false →
    s.work[n]? = some .waits ∨ s.runs n = true
  told : ∀ n id mayStillRun, .answered n id (.cancelled mayStillRun) ∈ s.calls.lines →
    (mayStillRun = false ↔ s.work[n]? = some .never)
  closed : s.closed = true → ∀ n : Nat, n < s.work.length → s.calls.isAnswered n = true

theorem answered_of_line {c : Calls} (h : Sound c) {n : Nat} {id : String} {a : Answer}
    (hl : .answered n id a ∈ c.lines) : c.isAnswered n = true := by
  have h1 := h.once n
  have : 0 < c.lines.countP (Line.answers n) :=
    List.countP_pos_iff.mpr ⟨_, hl, by simp [Line.answers]⟩
  cases hx : c.isAnswered n
  · rw [hx] at h1; simp only [Bool.toNat_false] at h1; omega
  · rfl

/-- The lines of an answer are those before it, and perhaps one that says it. -/
theorem lines_answer (c : Calls) (n : Nat) (a : Answer) {line : Line} (h : line ∈ (c.answer n a).lines) :
    line ∈ c.lines ∨ (c.isAnswered n = false ∧ ∃ id, line = .answered n id a) := by
  unfold Calls.answer at h
  split at h
  · rename_i id hc
    rcases List.mem_append.mp h with h | h
    · exact .inl h
    · simp at h
      exact .inr ⟨by simp [Calls.isAnswered, hc], id, h⟩
  · exact .inl h

theorem kept_start : Kept [] {} := by
  constructor <;> simp [sound_start]

theorem kept_cancel {had : List Nat} {s : Server} (h : Kept had s) (n : Nat) (hn : n < s.work.length) :
    Kept had (s.cancel n) := by
  have hans := isAnswered_answer s.calls n
  have hlen := h.size ▸ hn
  unfold Server.cancel
  split
  · rename_i hw
    have hset := set_at hn .never
    refine ⟨sound_answer h.sound _ _, by simp [length_answer, h.size], ?_, h.order,
      by simpa using h.had_lt, ?_, ?_, ?_, ?_, ?_⟩
    · intro a b ha hb
      simp only [hset] at ha hb
      split at ha <;> split at hb <;> first | exact h.one a b ha hb | simp at ha | simp at hb
    · intro a b ha hb
      simp only [hset] at hb
      split at hb
      · simp at hb
      · exact h.before a b ha hb
    · intro m hm
      simp only [hset] at hm
      split at hm
      · simp at hm
      · rename_i e; rw [isAnswered_other _ _ _ _ e]; exact h.waits_open m hm
    · intro m hm ho
      simp only [List.length_set] at hm
      by_cases e : n = m
      · subst e; rw [hans _ hlen] at ho; simp at ho
      · rw [isAnswered_other _ _ _ _ e] at ho
        simpa [Server.runs, hset, e] using h.open_goes m hm ho
    · intro m id b hl
      simp only [hset]
      rcases lines_answer _ _ _ hl with hl | ⟨_, id', e⟩
      · have ha := answered_of_line h.sound hl
        have e : n ≠ m := by rintro rfl; rw [h.waits_open n hw] at ha; simp at ha
        simpa [e] using h.told m id b hl
      · simp at e; obtain ⟨rfl, _, rfl⟩ := e; simp
    · intro hc m hm
      simp only [List.length_set] at hm
      exact isAnswered_stays _ _ _ _ (h.closed hc m hm)
  · rename_i hw
    refine ⟨sound_answer h.sound _ _, by simp [length_answer, h.size], h.one, h.order, h.had_lt,
      h.before, ?_, ?_, ?_, ?_⟩
    · intro m hm
      have e : n ≠ m := by rintro rfl; exact hw hm
      rw [isAnswered_other _ _ _ _ e]; exact h.waits_open m hm
    · intro m hm ho
      by_cases e : n = m
      · subst e; rw [hans _ hlen] at ho; simp at ho
      · rw [isAnswered_other _ _ _ _ e] at ho; exact h.open_goes m hm ho
    · intro m id b hl
      rcases lines_answer _ _ _ hl with hl | ⟨ho, id', e⟩
      · exact h.told m id b hl
      · simp at e; obtain ⟨rfl, _, rfl⟩ := e
        rcases h.open_goes m hn ho with hx | hx
        · exact absurd hx hw
        · obtain ⟨_, hx⟩ := runs_iff.mp hx; simp [hx]
    · intro hc m hm
      exact isAnswered_stays _ _ _ _ (h.closed hc m hm)

theorem length_cancel (s : Server) (n : Nat) : (s.cancel n).work.length = s.work.length := by
  unfold Server.cancel; split <;> simp

theorem length_cancels (l : List Nat) (s : Server) :
    (l.foldl Server.cancel s).work.length = s.work.length := by
  induction l generalizing s with
  | nil => rfl
  | cons n l ih => rw [List.foldl_cons, ih, length_cancel]

theorem answered_cancel (s : Server) (m n : Nat) (h : n < s.calls.calls.length)
    (hd : m = n ∨ s.calls.isAnswered n = true) : (s.cancel m).calls.isAnswered n = true := by
  rw [carried_cancel]
  rcases hd with rfl | hd
  · exact isAnswered_answer _ _ _ h
  · exact isAnswered_stays _ _ _ _ hd

theorem kept_cancels {had : List Nat} (l : List Nat) {s : Server} (h : Kept had s)
    (hl : ∀ n ∈ l, n < s.work.length) : Kept had (l.foldl Server.cancel s) ∧
      ∀ n, n < s.work.length → n ∈ l ∨ s.calls.isAnswered n = true →
        (l.foldl Server.cancel s).calls.isAnswered n = true := by
  induction l generalizing s with
  | nil => exact ⟨h, by simp⟩
  | cons m l ih =>
    have h' := kept_cancel h m (hl m (List.mem_cons_self ..))
    have := ih h' (by intro n hn; rw [length_cancel]; exact hl n (List.mem_cons_of_mem _ hn))
    refine ⟨this.1, ?_⟩
    intro n hn hd
    refine this.2 n (by rw [length_cancel]; exact hn) ?_
    have hlen := h.size ▸ hn
    rcases hd with hd | hd
    · rcases List.mem_cons.mp hd with e | e
      · exact .inr (answered_cancel s m n hlen (.inl e.symm))
      · exact .inl e
    · exact .inr (answered_cancel s m n hlen (.inr hd))

theorem kept_step {had : List Nat} {s t : Server} (h : Kept had s) (step : Step)
    (hx : s.step step = some t) : Kept (had ++ begun [step]) t := by
  cases step with
  | ask id exclusive =>
    simp only [Server.step, guard_then] at hx
    obtain ⟨hc, hx⟩ := hx
    simp only [begun, List.flatMap_cons, List.flatMap_nil, List.append_nil]
    split at hx
    · rename_i hf
      simp at hx; subst hx
      have he : (s.calls.ask id).calls = s.calls.calls := by simp [Calls.ask, hf]
      have hl : (s.calls.ask id).lines = s.calls.lines ++ [.refused] := by simp [Calls.ask, hf]
      exact ⟨sound_ask h.sound id, by simp only [he]; exact h.size, h.one, h.order, h.had_lt, h.before,
        by simpa only [isAnswered_ask] using h.waits_open,
        by simpa only [isAnswered_ask, Server.runs] using h.open_goes,
        by simpa [hl] using h.told, by intro q; simp [hc] at q⟩
    · rename_i hf
      simp at hx; subst hx
      have he : (s.calls.ask id).calls = s.calls.calls ++ [{ id := id, answered := false }] := by
        simp [Calls.ask, hf]
      have hl : (s.calls.ask id).lines = s.calls.lines ++ [.asked s.calls.calls.length id] := by
        simp [Calls.ask, hf]
      have hsize := h.size
      have hg : ∀ (w : Work) n, (s.work ++ [w])[n]? =
          if n < s.work.length then s.work[n]? else if n = s.work.length then some w else none := by
        intro w n
        rw [List.getElem?_append]
        split
        · rfl
        · split
          · rename_i e; simp [e]
          · simp; omega
      refine ⟨sound_ask h.sound id, by simp [he, hsize], ?_, h.order,
        by intro a ha; have := h.had_lt a ha; simp; omega, ?_, ?_, ?_, ?_,
        by intro q; simp [hc] at q⟩
      · intro a b ha hb
        simp only [hg] at ha hb
        split at ha <;> split at hb
        · exact h.one a b ha hb
        · split at hb <;> cases exclusive <;> simp at hb
        · split at ha <;> cases exclusive <;> simp at ha
        · split at ha <;> cases exclusive <;> simp at ha
      · intro a b ha hb
        simp only [hg] at hb
        split at hb
        · exact h.before a b ha hb
        · rename_i hb'
          exact Nat.lt_of_lt_of_le (h.had_lt a ha) (Nat.le_of_not_lt hb')
      · intro n hn
        rw [isAnswered_ask]
        simp only [hg] at hn
        split at hn
        · exact h.waits_open n hn
        · rename_i hl
          simp [Calls.isAnswered, List.getElem?_eq_none (l := s.calls.calls) (i := n) (by omega)]
      · intro n hn ho
        rw [isAnswered_ask] at ho
        simp only [Server.runs, hg]
        by_cases hl : n < s.work.length
        · simpa [Server.runs, hl] using h.open_goes n hl ho
        · have : n = s.work.length := by simp at hn; omega
          subst this
          cases exclusive <;> simp [Work.isRunning]
      · intro n id' b hm
        rw [hl] at hm
        simp at hm
        have hlt := isAnswered_lt (answered_of_line h.sound hm)
        simp only [hg, hsize ▸ hlt, ite_true]
        exact h.told n id' b hm
  | cancel id =>
    simp only [Server.step, guard_then] at hx
    obtain ⟨_, hx⟩ := hx
    simp only [begun, List.flatMap_cons, List.flatMap_nil, List.append_nil]
    split at hx <;> simp at hx <;> subst hx
    · rename_i n hf
      exact kept_cancel h n (h.size ▸ (List.getElem?_eq_some_iff.mp (inFlight_open hf)).1)
    · exact h
  | close =>
    simp only [Server.step, guard_then] at hx
    obtain ⟨_, hx⟩ := hx
    simp only [begun, List.flatMap_cons, List.flatMap_nil, List.append_nil]
    simp at hx; subst hx
    have hk := kept_cancels (List.range s.work.length) h (by simp)
    exact ⟨hk.1.sound, hk.1.size, hk.1.one, hk.1.order, hk.1.had_lt, hk.1.before, hk.1.waits_open, hk.1.open_goes,
      hk.1.told, by
        intro _ n hn
        simp only [length_cancels] at hn
        exact hk.2 n hn (.inl (by simp [hn]))⟩
  | begin n =>
    simp only [Server.step, guard_then, Server.isNext, decide_eq_true_eq] at hx
    obtain ⟨⟨hq, hno, hfirst⟩, hx⟩ := hx
    simp at hx; subst hx
    have hlt := (List.getElem?_eq_some_iff.mp hq).1
    have hset := set_at hlt (.runs true)
    simp only [begun, List.flatMap_cons, List.flatMap_nil, List.append_nil]
    refine ⟨h.sound, by simp [h.size], ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
    · intro a b ha hb
      simp only [hset] at ha hb
      split at ha <;> split at hb
      · omega
      · exact absurd (List.mem_of_getElem? hb) hno
      · exact absurd (List.mem_of_getElem? ha) hno
      · exact h.one a b ha hb
    · rw [List.pairwise_append]
      exact ⟨h.order, by simp, by intro a ha b hb; simp at hb; subst hb; exact h.before a b ha hq⟩
    · intro a ha
      rcases List.mem_append.mp ha with ha | ha
      · simpa using h.had_lt a ha
      · simp at ha; subst ha; simpa using hlt
    · intro a b ha hb
      simp only [hset] at hb
      split at hb
      · simp at hb
      · rcases List.mem_append.mp ha with ha | ha
        · exact h.before a b ha hb
        · simp at ha; subst ha
          rename_i hne
          have : ¬ b < a := by
            intro hlt'
            exact hfirst (List.mem_of_getElem? (i := b) (by rw [List.getElem?_take]; simp [hlt', hb]))
          omega
    · intro m hm
      simp only [hset] at hm
      split at hm
      · simp at hm
      · exact h.waits_open m hm
    · intro m hm ho
      simp only [List.length_set] at hm
      simp only [Server.runs, hset]
      split
      · simp [Work.isRunning]
      · simpa [Server.runs] using h.open_goes m hm ho
    · intro m id b hl
      have e : n ≠ m := by
        rintro rfl
        have := answered_of_line h.sound hl
        rw [h.waits_open n hq] at this; simp at this
      simpa [hset, e] using h.told m id b hl
    · intro hc m hm
      simp only [List.length_set] at hm
      exact h.closed hc m hm
  | tell n =>
    simp only [Server.step, guard_then] at hx
    obtain ⟨_, hx⟩ := hx
    simp at hx; subst hx
    simp only [begun, List.flatMap_cons, List.flatMap_nil, List.append_nil]
    refine ⟨sound_tell h.sound n, by simp only [calls_tell]; exact h.size, h.one, h.order, h.had_lt,
      h.before,
      by simpa only [isAnswered_tell] using h.waits_open,
      by simpa only [isAnswered_tell, Server.runs] using h.open_goes, ?_,
      by simpa only [isAnswered_tell] using h.closed⟩
    intro m id b hl
    refine h.told m id b ?_
    simp only [Calls.tell] at hl
    split at hl
    · simpa using hl
    · exact hl
  | giveUpTurn n =>
    simp only [Server.step, guard_then] at hx
    obtain ⟨hr, hx⟩ := hx
    simp at hx; subst hx
    have hset := set_at (List.getElem?_eq_some_iff.mp hr).1 (.runs false)
    simp only [begun, List.flatMap_cons, List.flatMap_nil, List.append_nil]
    refine ⟨h.sound, by simp [h.size], ?_, h.order, by simpa using h.had_lt, ?_, ?_, ?_, ?_, ?_⟩
    · intro a b ha hb
      simp only [hset] at ha hb
      split at ha <;> split at hb <;> first | exact h.one a b ha hb | simp at ha | simp at hb
    · intro a b ha hb
      simp only [hset] at hb
      split at hb
      · simp at hb
      · exact h.before a b ha hb
    · intro m hm
      simp only [hset] at hm
      split at hm
      · simp at hm
      · exact h.waits_open m hm
    · intro m hm ho
      simp only [List.length_set] at hm
      simp only [Server.runs, hset]
      split
      · simp [Work.isRunning]
      · simpa [Server.runs] using h.open_goes m hm ho
    · intro m id b hl
      have := h.told m id b hl
      simp only [hset]
      split
      · rename_i e; subst e; simpa [hr] using this
      · exact this
    · intro hc m hm
      simp only [List.length_set] at hm
      exact h.closed hc m hm
  | finish n =>
    simp only [Server.step, guard_then] at hx
    obtain ⟨hr, hx⟩ := hx
    simp at hx; subst hx
    have hlt := runs_lt hr
    have hset := set_at hlt .ended
    obtain ⟨_, hr⟩ := runs_iff.mp hr
    simp only [begun, List.flatMap_cons, List.flatMap_nil, List.append_nil]
    refine ⟨sound_answer h.sound _ _, by simp [length_answer, h.size], ?_, h.order,
      by simpa using h.had_lt, ?_, ?_, ?_, ?_, ?_⟩
    · intro a b ha hb
      simp only [hset] at ha hb
      split at ha
      · simp at ha
      · split at hb
        · simp at hb
        · exact h.one a b ha hb
    · intro a b ha hb
      simp only [hset] at hb
      split at hb
      · simp at hb
      · exact h.before a b ha hb
    · intro m hm
      simp only [hset] at hm
      split at hm
      · simp at hm
      · rename_i e; rw [isAnswered_other _ _ _ _ e]; exact h.waits_open m hm
    · intro m hm ho
      simp only [List.length_set] at hm
      by_cases e : n = m
      · subst e
        rw [isAnswered_answer _ _ _ (h.size ▸ hlt)] at ho; simp at ho
      · rw [isAnswered_other _ _ _ _ e] at ho
        simpa [Server.runs, hset, e] using h.open_goes m hm ho
    · intro m id b hl
      rcases lines_answer _ _ _ hl with hl | ⟨_, _, e⟩
      · have := h.told m id b hl
        simp only [hset]
        split
        · rename_i e; subst e; simpa [hr] using this
        · exact this
      · simp at e
    · intro hc m hm
      simp only [List.length_set] at hm
      exact isAnswered_stays _ _ _ _ (h.closed hc m hm)

theorem kept_after (steps : List Step) {had : List Nat} {s t : Server} (h : Kept had s)
    (hx : s.after steps = some t) : Kept (had ++ begun steps) t := by
  induction steps generalizing had s with
  | nil => simp [Server.after] at hx; subst hx; simpa [begun] using h
  | cons step steps ih =>
    simp only [Server.after, List.foldlM_cons, Option.bind_eq_bind, Option.bind_eq_some_iff] at hx
    obtain ⟨u, hu, hx⟩ := hx
    simpa [begun] using ih (kept_step h step hu) hx

variable {steps more : List Step} {s t u : Server}

theorem kept (h : ({} : Server).after steps = some s) : Kept (begun steps) s := by
  simpa using kept_after steps kept_start h

/-! ### Requests and answers -/

/-- **A request has one answer once it is answered, and none before.** -/
theorem answered_once (h : ({} : Server).after steps = some s) (n : Nat) :
    s.calls.lines.countP (Line.answers n) = (s.calls.isAnswered n).toNat := (kept h).sound.once n

/-- **Once a request is answered, nothing more is said of it,** whatever its operation says. -/
theorem nothing_after_the_answer (n : Nat) (h : s.calls.isAnswered n = true) (hx : s.after more = some t) :
    t.calls.isAnswered n = true ∧
      t.calls.lines.filter (·.about = some n) = s.calls.lines.filter (·.about = some n) := by
  induction more generalizing s with
  | nil => simp [Server.after] at hx; subst hx; exact ⟨h, rfl⟩
  | cons step more ih =>
    simp only [Server.after, List.foldlM_cons, Option.bind_eq_bind, Option.bind_eq_some_iff] at hx
    obtain ⟨u, hu, hx⟩ := hx
    obtain ⟨done, hd⟩ := carried_step step hu
    have now := quiet_after done h
    rw [← hd] at now
    have then_ := ih now.1 hx
    exact ⟨then_.1, then_.2.trans now.2⟩

/-- **What the launcher says of a request it took is about the last one it took under that `id`.** So a
client that uses an `id` again only once it has read the answer can go by the `id` alone. -/
theorem id_is_enough (h : ({} : Server).after steps = some s) (before rest : List Line) (line : Line)
    (hl : s.calls.lines = before ++ [line] ++ rest) (n : Nat) (id : String) (hs : line.says n id) :
    lastAsked id before = some n := (kept h).sound.read_right before line rest hl n id hs

/-! ### Turns -/

/-- **One operation holds the turn at a time.** -/
theorem one_turn (h : ({} : Server).after steps = some s) (m n : Nat)
    (hm : s.work[m]? = some (.runs (holdsTurn := true)))
    (hn : s.work[n]? = some (.runs (holdsTurn := true))) : m = n := (kept h).one m n hm hn

/-- **Turns are given in the order the requests came.** -/
theorem in_order (h : ({} : Server).after steps = some s) : (begun steps).Pairwise (· < ·) :=
  (kept h).order

/-- **A request with no answer yet waits for its turn, or its operation runs.** -/
theorem open_goes_on (h : ({} : Server).after steps = some s) (n : Nat) (hn : n < s.work.length)
    (ho : s.calls.isAnswered n = false) : s.work[n]? = some .waits ∨ s.runs n = true :=
  (kept h).open_goes n hn ho

/-- **Nobody waits for nothing.** Where an operation waits and none holds the turn, one of those that wait
is next. -/
theorem somebody_is_next (hw : .waits ∈ s.work) (hn : .runs (holdsTurn := true) ∉ s.work) :
    ∃ n, s.isNext n = true := by
  have hs : (s.work.findIdx? (· = .waits)).isSome := by
    rw [List.findIdx?_isSome]; simpa using hw
  obtain ⟨n, hf⟩ := Option.isSome_iff_exists.mp hs
  rw [List.findIdx?_eq_some_iff_getElem] at hf
  obtain ⟨hl, he, hb⟩ := hf
  refine ⟨n, ?_⟩
  simp only [Server.isNext, decide_eq_true_eq]
  refine ⟨by rw [List.getElem?_eq_getElem hl]; simpa using he, hn, ?_⟩
  intro hm
  obtain ⟨i, hi, hie⟩ := List.mem_take_iff_getElem.mp hm
  have := hb i (by omega)
  simp [hie] at this

/-! ### What is cancelled -/

/-- What an operation does is left so by a cancellation, but where it waits. -/
theorem work_cancel (m n : Nat) (w : Work) (hw : w ≠ .waits) (h : s.work[n]? = some w) :
    (s.cancel m).work[n]? = some w := by
  unfold Server.cancel; split
  · rename_i hm
    have : m ≠ n := by rintro rfl; rw [h] at hm; exact hw (Option.some.inj hm)
    simpa [List.getElem?_set_ne this] using h
  · exact h

theorem work_cancels (l : List Nat) (n : Nat) (w : Work) (hw : w ≠ .waits) (h : s.work[n]? = some w) :
    (l.foldl Server.cancel s).work[n]? = some w := by
  induction l generalizing s with
  | nil => exact h
  | cons m l ih => exact ih (work_cancel m n w hw h)

/-- An operation that never runs is left so by any step. -/
theorem never_step (step : Step) (n : Nat) (h : s.work[n]? = some .never) (hx : s.step step = some t) :
    t.work[n]? = some .never := by
  have hlt := (List.getElem?_eq_some_iff.mp h).1
  have other : ∀ m w, s.work[m]? ≠ some .never → (s.work.set m w)[n]? = some .never := by
    intro m w hm
    have : m ≠ n := by rintro rfl; exact hm h
    simpa [List.getElem?_set_ne this] using h
  cases step <;> simp only [Server.step, guard_then] at hx
  case ask =>
    obtain ⟨_, hx⟩ := hx
    split at hx <;> simp at hx <;> subst hx
    · exact h
    · simpa [List.getElem?_append_left hlt] using h
  case cancel =>
    obtain ⟨_, hx⟩ := hx
    split at hx <;> simp at hx <;> subst hx
    · exact work_cancel _ _ _ (by simp) h
    · exact h
  case close =>
    obtain ⟨hc, hx⟩ := hx
    simp at hx; subst hx
    exact work_cancels _ _ _ (by simp) h
  case begin m =>
    obtain ⟨hn, hx⟩ := hx
    simp only [Server.isNext, decide_eq_true_eq] at hn
    simp at hx; subst hx; exact other m _ (by simp [hn.1])
  case tell => obtain ⟨_, hx⟩ := hx; simp at hx; subst hx; exact h
  case giveUpTurn m => obtain ⟨hr, hx⟩ := hx; simp at hx; subst hx; exact other m _ (by simp [hr])
  case finish m =>
    obtain ⟨hr, hx⟩ := hx
    obtain ⟨_, hr⟩ := runs_iff.mp hr
    simp at hx; subst hx; exact other m _ (by simp [hr])

/-- **A request that is cancelled as it waits never runs,** whatever comes after. -/
theorem cancelled_as_it_waits (id : String) (n : Nat) (hf : s.calls.inFlight id = some n)
    (hw : s.work[n]? = some .waits) (hx : s.step (.cancel id) = some t) (hm : t.after more = some u) :
    u.work[n]? = some .never := by
  have hlt := (List.getElem?_eq_some_iff.mp hw).1
  have now : t.work[n]? = some .never := by
    simp only [Server.step, guard_then, hf, Option.some.injEq] at hx
    obtain ⟨_, rfl⟩ := hx
    simp only [Server.cancel, hw, ite_true]
    exact List.getElem?_set_self hlt
  clear hx hf hw hlt
  induction more generalizing t with
  | nil => simp [Server.after] at hm; subst hm; exact now
  | cons step more ih =>
    simp only [Server.after, List.foldlM_cons, Option.bind_eq_bind, Option.bind_eq_some_iff] at hm
    obtain ⟨v, hv, hm⟩ := hm
    exact ih hm (never_step step n now hv)

/-- **An operation that runs goes on until it ends, and holds its turn until then or until it gives it
up.** Cancelling its request doesn't stop it, nor does closing the launcher's stdin. -/
theorem runs_to_its_end (step : Step) (n : Nat) (holdsTurn : Bool)
    (hr : s.work[n]? = some (.runs holdsTurn)) (hx : s.step step = some t) (he : step ≠ .finish n) :
    t.runs n = true ∧ (step ≠ .giveUpTurn n → t.work[n]? = some (.runs holdsTurn)) := by
  have still : t.work[n]? = some (.runs holdsTurn) →
      t.runs n = true ∧ (step ≠ .giveUpTurn n → t.work[n]? = some (.runs holdsTurn)) :=
    fun h => ⟨runs_iff.mpr ⟨_, h⟩, fun _ => h⟩
  have hlt := (List.getElem?_eq_some_iff.mp hr).1
  cases step <;> simp only [Server.step, guard_then] at hx
  case ask =>
    obtain ⟨_, hx⟩ := hx
    split at hx <;> simp at hx <;> subst hx
    · exact still hr
    · exact still (by simpa [List.getElem?_append_left hlt] using hr)
  case cancel =>
    obtain ⟨_, hx⟩ := hx
    split at hx <;> simp at hx <;> subst hx
    · exact still (work_cancel _ _ _ (by simp) hr)
    · exact still hr
  case close =>
    obtain ⟨_, hx⟩ := hx
    simp at hx; subst hx
    exact still (work_cancels _ _ _ (by simp) hr)
  case begin m =>
    obtain ⟨hn, hx⟩ := hx
    simp only [Server.isNext, decide_eq_true_eq] at hn
    simp at hx; subst hx
    have : m ≠ n := by rintro rfl; simp [hr] at hn
    exact still (by simpa [List.getElem?_set_ne this] using hr)
  case tell => obtain ⟨_, hx⟩ := hx; simp at hx; subst hx; exact still hr
  case giveUpTurn m =>
    obtain ⟨_, hx⟩ := hx; simp at hx; subst hx
    by_cases hm : m = n
    · subst hm
      exact ⟨runs_iff.mpr ⟨false, List.getElem?_set_self hlt⟩, fun h => absurd rfl h⟩
    · exact still (by simpa [List.getElem?_set_ne hm] using hr)
  case finish m =>
    obtain ⟨_, hx⟩ := hx; simp at hx; subst hx
    have : m ≠ n := by rintro rfl; exact he rfl
    exact still (by simpa [List.getElem?_set_ne this] using hr)

/-- **A cancelled answer says `mayStillRun: false` where the operation never runs, and `true` where it had
begun.** -/
theorem says_if_it_ran (h : ({} : Server).after steps = some s) (n : Nat) (id : String) (mayStillRun : Bool)
    (hl : .answered n id (.cancelled mayStillRun) ∈ s.calls.lines) :
    mayStillRun = false ↔ s.work[n]? = some .never := (kept h).told n id mayStillRun hl

/-! ### The end -/

/-- **Once the launcher reads no more, every request it took has its answer, and none waits.** -/
theorem closing_answers_all (h : ({} : Server).after steps = some s) (hc : s.closed = true) (n : Nat)
    (hn : n < s.work.length) : s.calls.isAnswered n = true ∧ s.work[n]? ≠ some .waits := by
  have ha := (kept h).closed hc n hn
  exact ⟨ha, fun hw => by simp [(kept h).waits_open n hw] at ha⟩

/-- How many operations run. -/
def Server.left (s : Server) : Nat := s.work.countP Work.isRunning

/-- **From then on nothing begins, and the launcher exits when what runs has ended.** No step leaves more
running than before, and an operation that ends leaves one fewer. -/
theorem closing_ends (h : ({} : Server).after steps = some s) (hc : s.closed = true) (step : Step)
    (hx : s.step step = some t) :
    t.left ≤ s.left ∧ (∀ n, step = .finish n → t.left + 1 = s.left) ∧ (t.exits = true ↔ t.left = 0) := by
  have exits : t.closed = true → (t.exits = true ↔ t.left = 0) := by
    intro hc; simp [Server.exits, hc, Server.left, List.countP_eq_zero]
  have swap : ∀ (n : Nat) (was w : Work), s.work[n]? = some was → was.isRunning = true →
      (s.work.set n w).countP Work.isRunning + 1 = s.left + (if w.isRunning then 1 else 0) := by
    intro n was w hn hr
    obtain ⟨hl, he⟩ := List.getElem?_eq_some_iff.mp hn
    have : 0 < s.work.countP Work.isRunning :=
      List.countP_pos_iff.mpr ⟨_, List.getElem_mem hl, by rw [he]; exact hr⟩
    simp only [Server.left, List.countP_set hl, he, hr, ite_true]
    omega
  cases step <;> simp only [Server.step, guard_then] at hx
  case ask => exact absurd hx.1 (by simp [hc])
  case cancel => exact absurd hx.1 (by simp [hc])
  case close => exact absurd hx.1 (by simp [hc])
  case begin n =>
    obtain ⟨hn, _⟩ := hx
    simp only [Server.isNext, decide_eq_true_eq] at hn
    exact absurd hn.1 (closing_answers_all h hc n (List.getElem?_eq_some_iff.mp hn.1).1).2
  case tell =>
    obtain ⟨_, hx⟩ := hx; simp at hx; subst hx
    exact ⟨Nat.le_refl _, by simp, exits hc⟩
  case giveUpTurn n =>
    obtain ⟨hr, hx⟩ := hx; simp at hx; subst hx
    refine ⟨?_, by simp, exits hc⟩
    have := swap n _ (.runs false) hr rfl
    simp only [Work.isRunning, ite_true] at this
    simp only [Server.left] at *; omega
  case finish n =>
    obtain ⟨hr, hx⟩ := hx; simp at hx; subst hx
    obtain ⟨_, hr⟩ := runs_iff.mp hr
    have := swap n _ .ended hr rfl
    simp only [Work.isRunning, Bool.false_eq_true, ite_false, Nat.add_zero] at this
    exact ⟨by simp only [Server.left] at *; omega, fun _ _ => this, exits hc⟩

end Xynolog.Control
