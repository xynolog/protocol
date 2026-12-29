import Xynolog.EventRules.Principal

/-! What is so of what principals are called, whatever the log. -/

namespace Xynolog.Principal

theorem insert_in_order {α : Type} (l : ByKey α) (k : String) (a : α)
    (h : l.entries.Pairwise (·.1 < ·.1)) : (l.insert k a).entries.Pairwise (·.1 < ·.1) := by
  unfold ByKey.insert
  simp only [List.pairwise_append, List.pairwise_cons, List.mem_filter, List.mem_cons,
    decide_eq_true_eq]
  refine ⟨h.filter _, ⟨fun _ hb => hb.2, h.filter _⟩, ?_⟩
  rintro x ⟨_, hx⟩ y (rfl | ⟨_, hy⟩)
  · exact hx
  · exact Std.lt_trans hx hy

/-- Whatever the log, the profiles are in the order of the DIDs, and each DID has one. -/
theorem profiles_in_order (log : List Event) :
    (profilesState log).profiles.entries.Pairwise (·.1 < ·.1) := by
  suffices h : ∀ k : Profiles, k.profiles.entries.Pairwise (·.1 < ·.1) →
      (log.foldl changeProfiles k).profiles.entries.Pairwise (·.1 < ·.1) from
    h _ (by simp)
  induction log with
  | nil => intro k h; exact h
  | cons e log ih =>
    intro k h; apply ih; unfold changeProfiles; split
    exact insert_in_order _ _ _ h

end Xynolog.Principal
