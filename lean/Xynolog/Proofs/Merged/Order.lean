import Xynolog.Merged.Order
import Xynolog.Proofs.Lists
import Xynolog.Proofs.Numbers

/-! What is so of the one order of a log that more than one copy wrote to, and what is not. -/

namespace Xynolog.Merged
variable {α : Type} (saw : Stored α → Stored α → Bool)

/-! ### What is asked of a log -/

/-- No two events of the log have one id. A line may be there twice. -/
def IdsApart (log : List (Stored α)) : Prop := ∀ a ∈ log, ∀ b ∈ log, a.id = b.id → a = b

/-- No event is earlier than one that its copy had, by its time and then by its number. That fails where a
clock was put back, and where a copy whose clock is behind another's goes on from what the other recorded. -/
def NoneEarlier (log : List (Stored α)) : Prop :=
  ∀ a ∈ log, ∀ b ∈ log, saw a b = true → a.id ≠ b.id ∧ noLater b a = true

/-- One copy wrote the log: it had each event before the one it recorded, and neither that one nor any
after. -/
structure OneCopy (log : List (Stored α)) : Prop where
  ids : IdsApart log
  had : log.Pairwise fun a b => saw b a = true ∧ saw a b = false
  itself : ∀ a ∈ log, saw a a = false

/-- No number is missing: where an event has a lower number than another, that one's copy had it, or one that
shares its number. -/
def NoneMissing (log : List (Stored α)) : Prop :=
  ∀ a ∈ log, ∀ b ∈ log, b.metadata.sequenceNumber < a.metadata.sequenceNumber →
    ∃ c ∈ log, saw a c = true ∧ c.metadata.sequenceNumber = b.metadata.sequenceNumber

/-! ### Steps to it -/

theorem noLater_trans (a b c : Stored α) (h : noLater a b = true) (g : noLater b c = true) :
    noLater a c = true := by
  simp only [noLater, decide_eq_true_eq] at *
  rcases h with h | ⟨h1, h⟩ <;> rcases g with g | ⟨g1, g⟩
  · exact .inl (Std.lt_trans h g)
  · exact .inl (g1 ▸ h)
  · exact .inl (h1 ▸ g)
  · refine .inr ⟨h1.trans g1, ?_⟩
    rcases h with h | ⟨h2, h⟩ <;> rcases g with g | ⟨g2, g⟩
    · exact .inl (Nat.lt_trans h g)
    · exact .inl (g2 ▸ h)
    · exact .inl (h2 ▸ g)
    · exact .inr ⟨h2.trans g2, Std.le_trans h g⟩

theorem noLater_total (a b : Stored α) : (noLater a b || noLater b a) = true := by
  simp only [noLater, Bool.or_eq_true, decide_eq_true_eq]
  by_cases h : a.timestamp = b.timestamp
  · rcases Nat.lt_trichotomy a.metadata.sequenceNumber b.metadata.sequenceNumber with n | n | n
    · exact .inl (.inr ⟨h, .inl n⟩)
    · rcases Std.le_total (a := a.id) (b := b.id) with i | i
      · exact .inl (.inr ⟨h, .inr ⟨n, i⟩⟩)
      · exact .inr (.inr ⟨h.symm, .inr ⟨n.symm, i⟩⟩)
    · exact .inr (.inr ⟨h.symm, .inl n⟩)
  · by_cases t : a.timestamp < b.timestamp
    · exact .inl (.inl t)
    · exact .inr (.inl (Std.lt_of_le_of_ne (Std.not_lt.mp t) (Ne.symm h)))

theorem noLater_antisymm (a b : Stored α) (h : noLater a b = true) (g : noLater b a = true) :
    a.id = b.id := by
  simp only [noLater, decide_eq_true_eq] at *
  rcases h with h | ⟨h1, h⟩ <;> rcases g with g | ⟨g1, g⟩
  · exact absurd (Std.lt_trans h g) Std.lt_irrefl
  · exact absurd (g1 ▸ h) Std.lt_irrefl
  · exact absurd (h1 ▸ g) Std.lt_irrefl
  · rcases h with h | ⟨_, h⟩ <;> rcases g with g | ⟨_, g⟩
    · omega
    · omega
    · omega
    · exact Std.le_antisymm h g

theorem IdsApart.part {log part : List (Stored α)} (h : IdsApart log) (sub : ∀ a ∈ part, a ∈ log) :
    IdsApart part := fun a ha b hb => h a (sub a ha) b (sub b hb)

theorem apart_nodup {l : List (Stored α)} (h : Apart l) : l.Nodup :=
  List.Pairwise.of_map _ (fun _ _ h e => h (congrArg key e)) h

/-- What `byClock` has before it sorts: the first of each id, after those of `had`. -/
theorem once (log had : List (Stored α)) (apart : Apart had) :
    Apart (log.foldl List.keepFirst had) ∧
    (∀ a ∈ log.foldl List.keepFirst had, a ∈ had ∨ a ∈ log) ∧
    ∀ a, a ∈ had ∨ a ∈ log → ∃ b ∈ log.foldl List.keepFirst had, b.id = a.id := by
  induction log generalizing had with
  | nil => exact ⟨apart, fun a h => .inl h, fun a h => ⟨a, by simpa using h, rfl⟩⟩
  | cons x log ih =>
    obtain ⟨h1, h2, h3⟩ := ih (had.keepFirst x) (keepFirst_apart had x apart)
    refine ⟨h1, fun a ha => ?_, fun a ha => ?_⟩
    · rcases h2 a ha with h | h
      · unfold List.keepFirst at h
        split at h
        · exact .inl h
        · rcases List.mem_append.mp h with h | h
          · exact .inl h
          · exact .inr (by simp_all)
      · exact .inr (List.mem_cons_of_mem _ h)
    · rcases ha with h | h
      · exact h3 a (.inl (keepFirst_keeps had x a h))
      · rcases List.mem_cons.mp h with rfl | h
        · obtain ⟨b, hb, e⟩ := List.any_eq_true.mp (any_keepFirst had a)
          obtain ⟨c, hc, i⟩ := h3 b (.inl hb)
          exact ⟨c, hc, i.trans (by simpa [key] using e)⟩
        · exact h3 a (.inr h)

theorem byClock_apart (log : List (Stored α)) : Apart (byClock log) :=
  ((List.mergeSort_perm _ _).map key).nodup_iff.mpr (once log [] .nil).1

theorem byClock_from (log : List (Stored α)) (a : Stored α) (h : a ∈ byClock log) : a ∈ log := by
  simpa using (once log [] .nil).2.1 a ((List.mergeSort_perm _ _).mem_iff.mp h)

theorem byClock_mem (log : List (Stored α)) (ids : IdsApart log) (a : Stored α) :
    a ∈ byClock log ↔ a ∈ log := by
  refine ⟨byClock_from log a, fun h => ?_⟩
  obtain ⟨b, hb, e⟩ := (once log [] .nil).2.2 a (.inr h)
  have hb := (List.mergeSort_perm _ noLater).mem_iff.mpr hb
  exact ids b (byClock_from log b hb) a h e ▸ hb

theorem byClock_sorted (log : List (Stored α)) : (byClock log).Pairwise fun a b => noLater a b = true :=
  List.pairwise_mergeSort noLater_trans noLater_total _

/-- Two lists of the same events, each once and by the clock, are one. -/
theorem sorted_same (l m : List (Stored α)) (hl : Apart l) (hm : Apart m)
    (sl : l.Pairwise fun a b => noLater a b = true) (sm : m.Pairwise fun a b => noLater a b = true)
    (same : ∀ a, a ∈ l ↔ a ∈ m) : l = m :=
  List.Perm.eq_of_pairwise
    (fun a b ha hb h g =>
      apart_unique l hl a b ha ((same b).mpr hb) (congrArg some (noLater_antisymm a b h g))) sl sm
    ((List.perm_ext_iff_of_nodup (apart_nodup hl) (apart_nodup hm)).mpr same)

theorem remove_key (l : List (Stored α)) (a : Stored α) :
    l.remove (key a) = l.filter fun b => key b ≠ key a := by
  simp [List.remove, key]

theorem mem_remove (l : List (Stored α)) (a b : Stored α) :
    b ∈ l.remove (key a) ↔ b ∈ l ∧ b.id ≠ a.id := by
  rw [remove_key, List.mem_filter]; simp [key]

theorem remove_shorter (l : List (Stored α)) (a : Stored α) (h : a ∈ l) :
    (l.remove (key a)).length < l.length := by
  rw [remove_key, List.length_filter_lt_length_iff_exists]
  exact ⟨a, h, by simp⟩

/-- An event, and the others, are all there were. -/
theorem cons_remove (l : List (Stored α)) (apart : Apart l) (a : Stored α) (h : a ∈ l) :
    (a :: l.remove (key a)).Perm l := by
  refine (List.perm_ext_iff_of_nodup ?_ (apart_nodup apart)).mpr fun b => ?_
  · exact List.nodup_cons.mpr
      ⟨fun m => ((mem_remove l a a).mp m).2 rfl, apart_nodup (remove_apart l _ apart)⟩
  · rw [List.mem_cons, mem_remove]
    constructor
    · rintro (rfl | h')
      · exact h
      · exact h'.1
    · intro hb
      by_cases e : b.id = a.id
      · exact .inl (apart_unique l apart b a hb h (congrArg some e))
      · exact .inr ⟨hb, e⟩

/-- Removing an event that isn't there changes nothing. -/
theorem remove_absent (l : List (Stored α)) (a : Stored α) (h : ∀ b ∈ l, b.id ≠ a.id) :
    l.remove (key a) = l := by
  rw [remove_key, List.filter_eq_self]
  intro b hb; simpa [key] using h b hb

theorem nextOf_is (left : List (Stored α)) (a : Stored α) (h : nextOf saw left = some a) :
    a ∈ left ∧ ∀ b ∈ left, saw a b = false := by
  refine ⟨List.mem_of_find?_eq_some h, ?_⟩
  simpa using List.find?_some h

theorem nextOf_some (left : List (Stored α)) (a : Stored α) (ha : a ∈ left)
    (free : ∀ b ∈ left, saw a b = false) : ∃ c, nextOf saw left = some c :=
  Option.isSome_iff_exists.mp (List.find?_isSome.mpr ⟨a, ha, by simpa using free⟩)

theorem arrange_next (n : Nat) (left r : List (Stored α)) (ne : left ≠ []) :
    arrange saw (n + 1) left = some r ↔
      ∃ a, nextOf saw left = some a ∧
        ∃ others, arrange saw n (left.remove (key a)) = some others ∧ a :: others = r := by
  cases left with
  | nil => exact absurd rfl ne
  | cons x l => simp [arrange, Option.bind_eq_some_iff]

theorem arrange_perm (n : Nat) (left r : List (Stored α)) (apart : Apart left)
    (h : arrange saw n left = some r) : r.Perm left ∧ r.Pairwise fun a b => saw a b = false := by
  induction n generalizing left r with
  | zero => cases left <;> simp_all [arrange]
  | succ n ih =>
    by_cases ne : left = []
    · subst ne; simp_all [arrange]
    · obtain ⟨a, fa, others, ho, rfl⟩ := (arrange_next saw n left r ne).mp h
      obtain ⟨am, free⟩ := nextOf_is saw left a fa
      obtain ⟨perm, pw⟩ := ih (left.remove (key a)) others (remove_apart left _ apart) ho
      refine ⟨(perm.cons a).trans (cons_remove left apart a am),
        List.pairwise_cons.mpr ⟨fun b hb => ?_, pw⟩⟩
      exact free b ((mem_remove left a b).mp (perm.mem_iff.mp hb)).1

theorem least (l : List (Stored α)) (ne : l ≠ []) :
    ∃ a ∈ l, ∀ b ∈ l, a.metadata.sequenceNumber ≤ b.metadata.sequenceNumber := by
  induction l with
  | nil => exact absurd rfl ne
  | cons x l ih =>
    by_cases e : l = []
    · exact ⟨x, by simp, by simp [e]⟩
    · obtain ⟨a, ha, hl⟩ := ih e
      by_cases c : x.metadata.sequenceNumber ≤ a.metadata.sequenceNumber
      · refine ⟨x, by simp, fun b hb => ?_⟩
        rcases List.mem_cons.mp hb with rfl | hb
        · exact Nat.le_refl _
        · exact Nat.le_trans c (hl b hb)
      · refine ⟨a, List.mem_cons_of_mem _ ha, fun b hb => ?_⟩
        rcases List.mem_cons.mp hb with rfl | hb
        · omega
        · exact hl b hb

theorem arrange_some (n : Nat) (left : List (Stored α)) (enough : left.length ≤ n)
    (lower : ∀ a ∈ left, ∀ b ∈ left, saw a b = true →
      b.metadata.sequenceNumber < a.metadata.sequenceNumber) :
    ∃ r, arrange saw n left = some r := by
  induction n generalizing left with
  | zero => cases left <;> simp_all [arrange]
  | succ n ih =>
    by_cases ne : left = []
    · exact ⟨[], by simp [ne, arrange]⟩
    · obtain ⟨a, ha, hl⟩ := least left ne
      obtain ⟨c, hc⟩ := nextOf_some saw left a ha fun b hb => by
        cases s : saw a b with
        | false => rfl
        | true => have := lower a ha b hb s; have := hl b hb; omega
      have := remove_shorter left c (nextOf_is saw left c hc).1
      obtain ⟨r, hr⟩ := ih (left.remove (key c)) (by omega) fun p hp q hq =>
        lower p ((mem_remove left c p).mp hp).1 q ((mem_remove left c q).mp hq).1
      exact ⟨c :: r, (arrange_next saw n left _ ne).mpr ⟨c, hc, r, hr, rfl⟩⟩

theorem arrange_one (n : Nat) (left log : List (Stored α)) (enough : log.length ≤ n) (perm : left.Perm log)
    (h : OneCopy saw log) : arrange saw n left = some log := by
  induction n generalizing left log with
  | zero => cases log <;> simp_all [arrange]
  | succ n ih =>
    cases log with
    | nil => simp [perm.eq_nil, arrange]
    | cons x log =>
      obtain ⟨hx, rest⟩ := List.pairwise_cons.mp h.had
      have itself := h.itself x (by simp)
      have xl : x ∈ left := perm.mem_iff.mpr (by simp)
      have ne : left ≠ [] := List.ne_nil_of_mem xl
      have only : nextOf saw left = some x := by
        obtain ⟨c, hc⟩ := nextOf_some saw left x xl fun b hb => by
          rcases List.mem_cons.mp (perm.mem_iff.mp hb) with rfl | hb
          · exact itself
          · exact (hx b hb).2
        obtain ⟨cl, free⟩ := nextOf_is saw left c hc
        rcases List.mem_cons.mp (perm.mem_iff.mp cl) with rfl | hm
        · exact hc
        · have := free x xl; simp [(hx c hm).1] at this
      have others : (left.remove (key x)).Perm log := by
        have absent : log.remove (key x) = log := remove_absent log x fun b hb e => by
          have := h.ids b (by simp [hb]) x (by simp) e
          subst this; simp [(hx b hb).1] at itself
        rw [remove_key] at absent ⊢
        refine (perm.filter _).trans (.of_eq ?_)
        rw [List.filter_cons_of_neg (by simp), absent]
      exact (arrange_next saw n left _ ne).mpr ⟨x, only, log,
        ih _ log (by simpa using enough) others
          ⟨h.ids.part fun _ => List.mem_cons_of_mem _, rest, fun a ha => h.itself a (by simp [ha])⟩, rfl⟩

theorem OneCopy.nodup {saw : Stored α → Stored α → Bool} {log : List (Stored α)} (h : OneCopy saw log) :
    log.Nodup := by
  refine List.Pairwise.imp_of_mem ?_ h.had
  rintro a b ha _ ⟨s, _⟩ rfl
  simp [h.itself a ha] at s

theorem arrange_sorted (n : Nat) (left : List (Stored α)) (enough : left.length ≤ n) (apart : Apart left)
    (pw : left.Pairwise fun a b => saw a b = false)
    (itself : ∀ a ∈ left, saw a a = false) : arrange saw n left = some left := by
  induction n generalizing left with
  | zero => cases left <;> simp_all [arrange]
  | succ n ih =>
    cases left with
    | nil => simp [arrange]
    | cons x l =>
      obtain ⟨hx, rest⟩ := List.pairwise_cons.mp pw
      obtain ⟨nx, others_apart⟩ := List.nodup_cons.mp (show (key x :: l.map key).Nodup from apart)
      have first : nextOf saw (x :: l) = some x := by
        unfold nextOf
        rw [List.find?_cons_of_pos]
        simp only [List.all_cons, List.all_eq_true, Bool.and_eq_true, Bool.not_eq_true']
        exact ⟨itself x (by simp), hx⟩
      have others : (x :: l).remove (key x) = l := by
        have absent := remove_absent l x fun b hb e => nx (List.mem_map.mpr ⟨b, hb, congrArg some e⟩)
        rw [remove_key] at absent ⊢
        rw [List.filter_cons_of_neg (by simp), absent]
      refine (arrange_next saw n _ _ (by simp)).mpr ⟨x, first, l, ?_, rfl⟩
      rw [others]
      exact ih l (by simpa using enough) others_apart rest fun a ha => itself a (by simp [ha])

theorem arrange_filter (mine : Stored α → Bool) (n m : Nat) (left r : List (Stored α))
    (apart : Apart left) (enough : (left.filter mine).length ≤ m)
    (closed : ∀ a ∈ left, ∀ b ∈ left, mine a = true → saw a b = true → mine b = true)
    (h : arrange saw n left = some r) : arrange saw m (left.filter mine) = some (r.filter mine) := by
  induction n generalizing left r m with
  | zero => cases left <;> simp_all [arrange]
  | succ n ih =>
    by_cases ne : left = []
    · subst ne; simp_all [arrange]
    · obtain ⟨a, fa, others, ho, rfl⟩ := (arrange_next saw n left r ne).mp h
      have am := (nextOf_is saw left a fa).1
      have sub : ∀ b ∈ left.remove (key a), b ∈ left := fun b hb => ((mem_remove left a b).mp hb).1
      have swap : (left.remove (key a)).filter mine = (left.filter mine).remove (key a) := by
        rw [remove_key, remove_key, List.filter_filter, List.filter_filter]
        congr 1; funext b; exact Bool.and_comm _ _
      have ih := fun m enough => ih m (left.remove (key a)) others (remove_apart left _ apart) enough
        (fun p hp q hq => closed p (sub p hp) q (sub q hq)) ho
      rw [swap] at ih
      by_cases ma : mine a = true
      · have amf : a ∈ left.filter mine := List.mem_filter.mpr ⟨am, ma⟩
        have ff : nextOf saw (left.filter mine) = some a := by
          obtain ⟨free, before, after, split, none_before⟩ := List.find?_eq_some_iff_append.mp fa
          refine List.find?_eq_some_iff_append.mpr ⟨?_, before.filter mine, after.filter mine, ?_, ?_⟩
          · rw [List.all_eq_true] at free ⊢
            exact fun b hb => free b (List.mem_filter.mp hb).1
          · rw [split, List.filter_append, List.filter_cons_of_pos ma]
          · intro c hc
            obtain ⟨hc, mc⟩ := List.mem_filter.mp hc
            have := none_before c hc
            simp only [Bool.not_eq_eq_eq_not, Bool.not_true, List.all_eq_false] at this ⊢
            obtain ⟨b, hb, s⟩ := this
            have cl : c ∈ left := by rw [split]; simp [hc]
            exact ⟨b, List.mem_filter.mpr ⟨hb, closed c cl b hb mc (by simpa using s)⟩, s⟩
        have := remove_shorter _ a amf
        cases m with
        | zero => omega
        | succ m =>
          rw [List.filter_cons_of_pos ma]
          exact (arrange_next saw m _ _ (List.ne_nil_of_mem amf)).mpr ⟨a, ff, _, ih m (by omega), rfl⟩
      · rw [List.filter_cons_of_neg ma]
        have : (left.filter mine).remove (key a) = left.filter mine := remove_absent _ a fun b hb e => by
          obtain ⟨hb, mb⟩ := List.mem_filter.mp hb
          exact ma (apart_unique left apart b a hb am (congrArg some e) ▸ mb)
        rw [this] at ih
        exact ih m enough

/-! ### What is so of the order -/

/-- The order depends on which events there are and what each one's copy had, and on nothing else. So it is
the same whichever copy was merged into which, in whatever steps, and however often. -/
theorem order_of_the_set (log other : List (Stored α)) (ids : IdsApart log)
    (same : ∀ a, a ∈ log ↔ a ∈ other) : order saw log = order saw other := by
  have : byClock log = byClock other := by
    have ids' : IdsApart other := ids.part fun a h => (same a).mpr h
    refine sorted_same _ _ (byClock_apart _) (byClock_apart _) (byClock_sorted _) (byClock_sorted _)
      fun a => ?_
    rw [byClock_mem log ids, byClock_mem other ids', same]
  unfold order; rw [this]

/-- Every event has one place, and none comes before one that its copy had. -/
theorem own_order_holds (log r : List (Stored α)) (ids : IdsApart log) (h : order saw log = some r) :
    r.Nodup ∧ (∀ a, a ∈ r ↔ a ∈ log) ∧ r.Pairwise fun a b => saw a b = false := by
  obtain ⟨perm, pw⟩ := arrange_perm saw _ _ r (byClock_apart _) h
  exact ⟨perm.nodup_iff.mpr (apart_nodup (byClock_apart _)),
    fun a => perm.mem_iff.trans (byClock_mem log ids a), pw⟩

/-- There is an order where each event that a copy had has a lower number than the one it recorded then. -/
theorem there_is_an_order (log : List (Stored α))
    (lower : ∀ a ∈ log, ∀ b ∈ log, saw a b = true → b.metadata.sequenceNumber < a.metadata.sequenceNumber) :
    ∃ r, order saw log = some r := by
  exact arrange_some saw _ _ (Nat.le_refl _) fun a ha b hb =>
    lower a (byClock_from log a ha) b (byClock_from log b hb)

/-- A log that one copy wrote is in the order it was written, whatever its clock did. -/
theorem one_copy (log : List (Stored α)) (h : OneCopy saw log) : order saw log = some log := by
  have perm : (byClock log).Perm log :=
    (List.perm_ext_iff_of_nodup (apart_nodup (byClock_apart _)) h.nodup).mpr (byClock_mem log h.ids)
  exact arrange_one saw _ _ log (Nat.le_of_eq perm.length_eq.symm) perm h

/-- Where no event is earlier than one that its copy had, the order is the clock's. -/
theorem by_the_clock (log : List (Stored α)) (clock : NoneEarlier saw log) :
    order saw log = some (byClock log) := by
  refine arrange_sorted saw _ _ (Nat.le_refl _) (byClock_apart _) ?_ ?_
  · refine List.Pairwise.imp_of_mem ?_ (byClock_sorted log)
    intro a b ha hb before
    cases s : saw a b with
    | false => rfl
    | true =>
      have := clock a (byClock_from log a ha) b (byClock_from log b hb) s
      exact absurd (noLater_antisymm a b before this.2) this.1
  · intro a ha
    have ha := byClock_from log a ha
    cases s : saw a a with
    | false => rfl
    | true => exact absurd rfl (clock a ha a ha s).1

/-- There, too, knowing less of what each copy had gives the same order, as long as what is known is so. -/
theorem knowing_less (less : Stored α → Stored α → Bool) (log : List (Stored α))
    (clock : NoneEarlier saw log) (so : ∀ a ∈ log, ∀ b ∈ log, less a b = true → saw a b = true) :
    order less log = order saw log := by
  rw [by_the_clock saw log clock,
    by_the_clock less log fun a ha b hb s => clock a ha b hb (so a ha b hb s)]

/-- What a copy had is in the same order in the merged log as it was there. `mine` are the events that it had,
and with each of them what that one's copy had. -/
theorem as_its_copy_had_it (log r : List (Stored α)) (ids : IdsApart log) (mine : Stored α → Bool)
    (closed : ∀ a ∈ log, ∀ b ∈ log, mine a = true → saw a b = true → mine b = true)
    (h : order saw log = some r) : order saw (log.filter mine) = some (r.filter mine) := by
  have : byClock (log.filter mine) = (byClock log).filter mine := by
    have ids' : IdsApart (log.filter mine) := ids.part fun a h => (List.mem_filter.mp h).1
    have apart : Apart ((byClock log).filter mine) :=
      (byClock_apart log).sublist (List.filter_sublist.map _)
    refine sorted_same _ _ (byClock_apart _) apart (byClock_sorted _) ((byClock_sorted _).filter _)
      fun a => ?_
    rw [byClock_mem _ ids', List.mem_filter, List.mem_filter, byClock_mem log ids]
  unfold order at h ⊢
  rw [this]
  exact arrange_filter saw mine _ _ _ r (byClock_apart _) (Nat.le_refl _)
    (fun a ha b hb => closed a (byClock_from log a ha) b (byClock_from log b hb)) h

/-- The order reads nothing of an event but its id, its time and its number, besides what its copy had: change
all else in each, and each keeps its place. -/
theorem nothing_else_is_read {β : Type} (f : Stored α → Stored β) (after : Stored β → Stored β → Bool)
    (keeps : ∀ e, (f e).id = e.id ∧ (f e).timestamp = e.timestamp ∧
      (f e).metadata.sequenceNumber = e.metadata.sequenceNumber)
    (same : ∀ a b, after (f a) (f b) = saw a b) (log : List (Stored α)) :
    order after (log.map f) = (order saw log).map (·.map f) := by
  have keyed : ∀ e, key (f e) = key e := fun e => congrArg some (keeps e).1
  have once : ∀ (l had : List (Stored α)),
      (l.map f).foldl List.keepFirst (had.map f) = (l.foldl List.keepFirst had).map f := by
    intro l
    induction l with
    | nil => intro had; rfl
    | cons x l ih =>
      intro had
      have : (had.map f).keepFirst (f x) = (had.keepFirst x).map f := by
        unfold List.keepFirst
        simp only [List.any_map, Function.comp_def, keyed]
        split <;> simp
      rw [List.map_cons, List.foldl_cons, List.foldl_cons, this, ih]
  have clock : byClock (log.map f) = (byClock log).map f := by
    have := once log []
    unfold byClock
    rw [List.map_nil] at this
    rw [this, List.map_mergeSort]
    intro a _ b _
    simp only [noLater, (keeps a).1, (keeps a).2.1, (keeps a).2.2, (keeps b).1, (keeps b).2.1, (keeps b).2.2]
  have step : ∀ (n : Nat) (left : List (Stored α)),
      arrange after n (left.map f) = (arrange saw n left).map (·.map f) := by
    intro n
    induction n with
    | zero => intro left; cases left <;> rfl
    | succ n ih =>
      intro left
      cases left with
      | nil => rfl
      | cons x l =>
        have gone : ∀ a, ((x :: l).map f).remove (key (f a)) = ((x :: l).remove (key a)).map f := by
          intro a
          rw [remove_key, remove_key, List.filter_map]
          simp only [Function.comp_def, keyed]
        have next : nextOf after ((x :: l).map f) = (nextOf saw (x :: l)).map f := by
          unfold nextOf
          rw [List.find?_map]
          simp only [Function.comp_def, List.all_map, same]
        show (nextOf after ((x :: l).map f) >>= fun _ => _) = _
        rw [next]
        cases e : nextOf saw (x :: l) with
        | none => simp only [arrange, e, Option.map_none, Option.bind_eq_bind, Option.bind_none]
        | some a =>
          simp only [Option.map_some, Option.bind_eq_bind, Option.bind_some, gone, ih, arrange, e]
          cases arrange saw n ((x :: l).remove (key a)) <;> simp
  unfold order
  rw [clock, List.length_map, step]

/-! ### And of the order by the log's numbers -/

variable (known : Stored α → Stored α → Bool)

/-- By its numbers, too, the order of a log depends on which events there are, and on nothing else. -/
theorem by_numbers_of_the_set (log other : List (Stored α)) (ids : IdsApart log)
    (same : ∀ a, a ∈ log ↔ a ∈ other) :
    order (byNumbers known log) log = order (byNumbers known other) other := by
  have : byNumbers known log = byNumbers known other := by
    funext a b
    have : numbersApart log b.metadata.sequenceNumber = numbersApart other b.metadata.sequenceNumber := by
      rw [Bool.eq_iff_iff]; simp [numbersApart, same]
    unfold byNumbers; rw [this]
  rw [this]; exact order_of_the_set _ log other ids same

/-- By its numbers a log has an order, as long as what is known besides is only of events with a lower one. -/
theorem by_numbers_there_is_an_order (log : List (Stored α))
    (lower : ∀ a ∈ log, ∀ b ∈ log, known a b = true → b.metadata.sequenceNumber < a.metadata.sequenceNumber) :
    ∃ r, order (byNumbers known log) log = some r := by
  refine there_is_an_order _ log fun a ha b hb s => ?_
  simp only [byNumbers, decide_eq_true_eq] at s
  exact s.elim (·.1) (lower a ha b hb)

/-- Of two things in a list whose every pair is so, either they are one or the pair is, one way round. -/
theorem either {β : Type} (R : β → β → Prop) (l : List β) (h : l.Pairwise R) (a b : β) (ha : a ∈ l)
    (hb : b ∈ l) : a = b ∨ R a b ∨ R b a := by
  induction l with
  | nil => simp at ha
  | cons x l ih =>
    obtain ⟨hx, rest⟩ := List.pairwise_cons.mp h
    rcases List.mem_cons.mp ha with rfl | al <;> rcases List.mem_cons.mp hb with rfl | bl
    · exact .inl rfl
    · exact .inr (.inl (hx b bl))
    · exact .inr (.inr (hx a al))
    · exact ih rest al bl

/-- By its numbers, too, what can be read of a log that one copy wrote is in the order it was written,
whatever its clock did. What is known besides is only of events with a lower one. -/
theorem by_numbers_one_copy (log : List (Stored α)) (ids : IdsApart log) (wrote : Numbered log)
    (lower : ∀ a ∈ log, ∀ b ∈ log, known a b = true → b.metadata.sequenceNumber < a.metadata.sequenceNumber) :
    order (byNumbers known log) log = some log := by
  have rise : log.Pairwise fun a b => a.metadata.sequenceNumber < b.metadata.sequenceNumber :=
    numbers_rise log wrote
  have apart : ∀ n, numbersApart log n = true := by
    intro n
    simp only [numbersApart, List.all_eq_true, decide_eq_true_eq]
    intro a ha b hb _ e
    rcases either _ log rise a b ha hb with rfl | h | h
    · rfl
    · omega
    · omega
  have not_had : ∀ a ∈ log, ∀ b ∈ log, a.metadata.sequenceNumber ≤ b.metadata.sequenceNumber →
      byNumbers known log a b = false := by
    intro a ha b hb h
    cases s : byNumbers known log a b with
    | false => rfl
    | true =>
      simp only [byNumbers, decide_eq_true_eq] at s
      have := s.elim (·.1) (lower a ha b hb)
      omega
  refine one_copy _ log ⟨ids, List.Pairwise.imp_of_mem ?_ rise, fun a ha => not_had a ha a ha (Nat.le_refl _)⟩
  intro a b ha hb h
  exact ⟨by simp [byNumbers, apart, h], not_had a ha b hb (Nat.le_of_lt h)⟩

/-- Where no event is earlier than one that its copy had, and no number is missing, a log's numbers give the
order that knowing all each copy had would give. -/
theorem by_numbers_the_same (log : List (Stored α)) (ids : IdsApart log) (clock : NoneEarlier saw log)
    (none : NoneMissing saw log) (so : ∀ a ∈ log, ∀ b ∈ log, known a b = true → saw a b = true) :
    order (byNumbers known log) log = order saw log := by
  refine knowing_less saw _ log clock fun a ha b hb s => ?_
  simp only [byNumbers, decide_eq_true_eq] at s
  rcases s with ⟨lower, apart⟩ | s
  · obtain ⟨c, hc, had, number⟩ := none a ha b hb lower
    simp only [numbersApart, List.all_eq_true, decide_eq_true_eq] at apart
    exact ids c hc b hb (apart c hc b hb (Nat.le_of_eq number) number) ▸ had
  · exact so a ha b hb s

/-! ### What is not so of the order by numbers, each by a log that shows it -/

def recorded (id timestamp : String) (number : Nat) : Stored Unit :=
  { id, timestamp, userId := "did:web:kb:users:ada", version := 1, metadata := ⟨number⟩, payload := () }

/-- A log that is by the clock already, with each event once. -/
theorem byClock_already (log : List (Stored α)) (once : log.foldl List.keepFirst [] = log)
    (sorted : log.Pairwise fun a b => noLater a b = true) : byClock log = log := by
  unfold byClock; rw [once]; exact List.mergeSort_of_pairwise sorted

def putBack : List (Stored Unit) :=
  [recorded "both1" "t1" 1, recorded "mac3" "t3" 3, recorded "codespace2" "t4" 2, recorded "mac2" "t9" 2]

/-- A copy's own order can be lost, where its clock was put back after the copies parted: here `mac3` comes
before `mac2`, which its copy recorded first. -/
theorem by_numbers_put_back : (order (byNumbers (fun _ _ => false) putBack) putBack).map (·.map (·.id)) =
    some ["both1", "mac3", "codespace2", "mac2"] := by
  unfold order; rw [byClock_already putBack rfl (by decide)]; decide

def missing : List (Stored Unit) :=
  [recorded "both1" "t1" 1, recorded "mac3" "t3" 3, recorded "codespace2" "t4" 2]

/-- Where a number is missing, the numbers can say that a copy had what it had not: here that the copy of
`mac3`, which has no event of number 2, had the other's. By the clock `mac3` comes first. -/
theorem by_numbers_missing : (order (byNumbers (fun _ _ => false) missing) missing).map (·.map (·.id)) =
    some ["both1", "codespace2", "mac3"] := by
  unfold order; rw [byClock_already missing rfl (by decide)]; decide

end Xynolog.Merged
