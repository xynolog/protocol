import Xynolog.Control.Calls

/-! What is so of the lines about each request, whatever is done, and in whatever order. -/

namespace Xynolog.Control

/-- What is done with the calls. -/
inductive Carry where
  | ask (id : String)
  | tell (n : Nat)
  | answer (n : Nat) (answer : Answer)

def Calls.carry (c : Calls) : Carry → Calls
  | .ask id => c.ask id
  | .tell n => c.tell n
  | .answer n answer => c.answer n answer

def Calls.after (c : Calls) (done : List Carry) : Calls := done.foldl Calls.carry c

/-- Whether the request `n` was answered. -/
def Calls.isAnswered (c : Calls) (n : Nat) : Bool := (c.calls[n]?.map (·.answered)).getD false

/-- The request that a line is about. -/
def Line.about : Line → Option Nat
  | .asked n _ | .told n _ | .answered n .. => some n
  | .refused => none

/-- Whether a line answers the request `n`. -/
def Line.answers (n : Nat) : Line → Bool
  | .answered m .. => m = n
  | _ => false

/-- Whether a line is the launcher's, about the request `n`, under `id`. -/
def Line.says (n : Nat) (id : String) : Line → Prop
  | .told m id' | .answered m id' _ => m = n ∧ id' = id
  | _ => False

/-- The last request of those `lines` that was asked under `id`. -/
def lastAsked (id : String) (lines : List Line) : Option Nat :=
  lines.foldl (init := none) fun last => fun
    | .asked n id' => if id' = id then some n else last
    | _ => last

theorem lastAsked_append (id : String) (lines : List Line) (line : Line) :
    lastAsked id (lines ++ [line]) = match line with
      | .asked n id' => if id' = id then some n else lastAsked id lines
      | _ => lastAsked id lines := by
  simp only [lastAsked, List.foldl_append, List.foldl_cons, List.foldl_nil]

/-! ### What each thing that is done does to what is answered -/

theorem isAnswered_ask (c : Calls) (id : String) (n : Nat) :
    (c.ask id).isAnswered n = c.isAnswered n := by
  unfold Calls.ask Calls.isAnswered
  split
  · rfl
  · rw [List.getElem?_append]
    split
    · rfl
    · rename_i hn
      rw [List.getElem?_eq_none (Nat.le_of_not_lt hn)]
      by_cases e : n - c.calls.length = 0
      · simp [e]
      · rw [List.getElem?_eq_none (by simp; omega)]

theorem calls_tell (c : Calls) (n : Nat) : (c.tell n).calls = c.calls := by
  unfold Calls.tell; split <;> rfl

theorem isAnswered_tell (c : Calls) (m n : Nat) : (c.tell m).isAnswered n = c.isAnswered n := by
  simp [Calls.isAnswered, calls_tell]

theorem length_answer (c : Calls) (n : Nat) (a : Answer) :
    (c.answer n a).calls.length = c.calls.length := by
  unfold Calls.answer; split <;> simp

theorem isAnswered_answer (c : Calls) (n : Nat) (a : Answer) (h : n < c.calls.length) :
    (c.answer n a).isAnswered n = true := by
  unfold Calls.answer
  split
  · simp [Calls.isAnswered, List.getElem?_set_self h]
  · rename_i hc
    simp only [Calls.isAnswered, List.getElem?_eq_getElem h] at *
    cases hx : c.calls[n] with
    | mk id answered => cases answered with
      | true => simp
      | false => exact absurd (by rw [hx]) (hc id)

theorem isAnswered_other (c : Calls) (m n : Nat) (a : Answer) (h : m ≠ n) :
    (c.answer m a).isAnswered n = c.isAnswered n := by
  unfold Calls.answer
  split
  · simp [Calls.isAnswered, List.getElem?_set_ne h]
  · rfl

theorem isAnswered_lt {c : Calls} {n : Nat} (h : c.isAnswered n = true) : n < c.calls.length := by
  apply Classical.byContradiction
  intro hl
  simp [Calls.isAnswered, List.getElem?_eq_none (Nat.le_of_not_lt hl)] at h

theorem isAnswered_stays (c : Calls) (m n : Nat) (a : Answer) (h : c.isAnswered n = true) :
    (c.answer m a).isAnswered n = true := by
  by_cases e : m = n
  · subst e; exact isAnswered_answer c m a (isAnswered_lt h)
  · rw [isAnswered_other c m n a e]; exact h

theorem not_inFlight {c : Calls} {id : String} (h : (c.inFlight id).isSome = false) {n : Nat} {call : Call}
    (hc : c.calls[n]? = some call) (ho : call.answered = false) : call.id ≠ id := by
  intro e
  have hm := List.mem_of_getElem? hc
  simp only [Calls.inFlight, List.findIdx?_isSome, List.any_eq_false] at h
  exact h call hm (by simp [e, ho])

theorem inFlight_open {c : Calls} {id : String} {n : Nat} (h : c.inFlight id = some n) :
    c.calls[n]? = some { id := id, answered := false } := by
  simp only [Calls.inFlight, List.findIdx?_eq_some_iff_getElem, decide_eq_true_eq] at h
  obtain ⟨hl, ⟨hid, ha⟩, _⟩ := h
  rw [List.getElem?_eq_getElem hl]
  cases hx : c.calls[n] with
  | mk i a => simp_all

/-! ### What holds after any of it -/

structure Sound (c : Calls) : Prop where
  open_is_last : ∀ n call, c.calls[n]? = some call → call.answered = false →
    lastAsked call.id c.lines = some n
  once : ∀ n, c.lines.countP (Line.answers n) = (c.isAnswered n).toNat
  read_right : ∀ before line rest, c.lines = before ++ [line] ++ rest →
    ∀ n id, line.says n id → lastAsked id before = some n

theorem split_last {α : Type} (all before rest : List α) (last one : α)
    (h : all ++ [last] = before ++ [one] ++ rest) :
    (all = before ∧ last = one) ∨ ∃ rest', all = before ++ [one] ++ rest' := by
  rcases List.eq_nil_or_concat rest with rfl | ⟨rest', y, rfl⟩
  · left
    simp only [List.append_nil] at h
    have := List.append_inj' h rfl
    simp_all
  · right
    rw [List.concat_eq_append, ← List.append_assoc] at h
    exact ⟨rest', (List.append_inj' h rfl).1⟩

theorem read_after {c : Calls} (h : Sound c) (one : Line)
    (hx : ∀ n id, one.says n id → lastAsked id c.lines = some n) :
    ∀ before line rest, c.lines ++ [one] = before ++ [line] ++ rest → ∀ n id, line.says n id →
      lastAsked id before = some n := by
  intro before line rest e n id hl
  rcases split_last _ _ _ _ _ e with ⟨rfl, rfl⟩ | ⟨rest', e'⟩
  · exact hx n id hl
  · exact h.read_right before line rest' e' n id hl

theorem sound_start : Sound {} := by
  constructor <;> simp [Calls.isAnswered]

theorem sound_ask {c : Calls} (h : Sound c) (id : String) : Sound (c.ask id) := by
  have once : ∀ n, (c.ask id).lines.countP (Line.answers n) = ((c.ask id).isAnswered n).toNat := by
    intro n
    rw [isAnswered_ask, ← h.once n]
    unfold Calls.ask
    split <;> simp [List.countP_append, Line.answers]
  refine ⟨?_, once, ?_⟩ <;> unfold Calls.ask <;> split
  · intro n call hc ho
    simpa [lastAsked_append] using h.open_is_last n call hc ho
  · rename_i hf
    simp only [Bool.not_eq_true] at hf
    intro n call hc ho
    simp only [lastAsked_append]
    rw [List.getElem?_append] at hc
    split at hc
    · have := not_inFlight hf hc ho
      simp only [Ne.symm this, ite_false]
      exact h.open_is_last n call hc ho
    · rename_i hn
      have : n = c.calls.length := by
        obtain ⟨hl, _⟩ := List.getElem?_eq_some_iff.mp hc
        simp at hl; omega
      subst this
      simp at hc
      subst hc
      simp
  · exact read_after h _ (by simp [Line.says])
  · exact read_after h _ (by simp [Line.says])

theorem sound_tell {c : Calls} (h : Sound c) (n : Nat) : Sound (c.tell n) := by
  unfold Calls.tell
  split
  · rename_i id hc
    refine ⟨?_, ?_, read_after h _ ?_⟩
    · intro m call hm ho
      simpa [lastAsked_append] using h.open_is_last m call hm ho
    · intro m
      simp only [List.countP_append, h.once m]
      simp [Line.answers, Calls.isAnswered]
    · rintro m id' ⟨rfl, rfl⟩
      exact h.open_is_last _ _ hc rfl
  · exact h

theorem sound_answer {c : Calls} (h : Sound c) (n : Nat) (a : Answer) : Sound (c.answer n a) := by
  unfold Calls.answer
  split
  · rename_i id hc
    have hlt : n < c.calls.length := (List.getElem?_eq_some_iff.mp hc).1
    refine ⟨?_, ?_, read_after h _ ?_⟩
    · intro m call hm ho
      simp only [lastAsked_append]
      by_cases e : n = m
      · subst e
        simp [hlt] at hm
        subst hm; simp at ho
      · rw [List.getElem?_set_ne e] at hm
        exact h.open_is_last m call hm ho
    · intro m
      simp only [List.countP_append, h.once m]
      by_cases e : n = m
      · subst e
        simp [Line.answers, Calls.isAnswered, hc, List.getElem?_set_self hlt]
      · simp [Line.answers, Calls.isAnswered, List.getElem?_set_ne e, e]
    · rintro m id' ⟨rfl, rfl⟩
      exact h.open_is_last _ _ hc rfl
  · exact h

theorem sound_carry {c : Calls} (h : Sound c) (one : Carry) : Sound (c.carry one) := by
  cases one
  · exact sound_ask h _
  · exact sound_tell h _
  · exact sound_answer h _ _

theorem sound_after (done : List Carry) {c : Calls} (h : Sound c) : Sound (c.after done) := by
  induction done generalizing c with
  | nil => exact h
  | cons one done ih => exact ih (sound_carry h one)

/-- Whatever is done next, nothing more is said of a request that is answered. -/
theorem quiet_carry {c : Calls} {n : Nat} (h : c.isAnswered n = true) (one : Carry) :
    (c.carry one).isAnswered n = true ∧
      (c.carry one).lines.filter (·.about = some n) = c.lines.filter (·.about = some n) := by
  have hlt := isAnswered_lt h
  have ha : ∀ id, c.calls[n]? ≠ some { id := id, answered := false } := by
    intro id hc; simp [Calls.isAnswered, hc] at h
  cases one with
  | ask id =>
    refine ⟨by simp only [Calls.carry, isAnswered_ask, h], ?_⟩
    simp only [Calls.carry, Calls.ask]
    split
    · simp [Line.about]
    · have : c.calls.length ≠ n := by omega
      simp [Line.about, this]
  | tell m =>
    refine ⟨by simp only [Calls.carry, isAnswered_tell, h], ?_⟩
    simp only [Calls.carry, Calls.tell]
    split
    · rename_i id hm
      have : m ≠ n := by rintro rfl; exact ha id hm
      simp [Line.about, this]
    · rfl
  | answer m a =>
    refine ⟨isAnswered_stays c m n a h, ?_⟩
    simp only [Calls.carry, Calls.answer]
    split
    · rename_i id hm
      have : m ≠ n := by rintro rfl; exact ha id hm
      simp [Line.about, this]
    · rfl

theorem quiet_after (done : List Carry) {c : Calls} {n : Nat} (h : c.isAnswered n = true) :
    (c.after done).isAnswered n = true ∧
      (c.after done).lines.filter (·.about = some n) = c.lines.filter (·.about = some n) := by
  induction done generalizing c with
  | nil => exact ⟨h, rfl⟩
  | cons one done ih =>
    have now := quiet_carry h one
    have then_ := ih now.1
    exact ⟨then_.1, then_.2.trans now.2⟩

end Xynolog.Control
