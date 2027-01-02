import Printed.Events

/-! What is so of the numbers of a log's events, of whatever kind its stream is. -/

namespace Xynolog

def Stored.number {α : Type} (e : Stored α) : Nat := e.metadata.sequenceNumber

/-- What can be read of a log that one copy of the knowledge base wrote. What a command records takes
the numbers after the last that can be read, and a crash may leave any of it. A line may come to be one
that can't be read. -/
inductive Numbered {α : Type} : List (Stored α) → Prop where
  | none : Numbered []
  | next (log recorded left : List (Stored α)) : Numbered log →
      recorded.map (·.number) =
        List.range' ((log.getLast?.map (·.number)).getD 0 + 1) recorded.length →
      left.Sublist recorded → Numbered (log ++ left)
  | unread (log read : List (Stored α)) : Numbered log → read.Sublist log → Numbered read

theorem up_to_last {α : Type} (log : List (Stored α)) (h : log.Pairwise (·.number < ·.number))
    (e : Stored α) (he : e ∈ log) : e.number ≤ (log.getLast?.map (·.number)).getD 0 := by
  obtain ⟨before, last, rfl⟩ : ∃ before last, log = before ++ [last] :=
    ⟨_, _, (List.dropLast_concat_getLast (List.ne_nil_of_mem he)).symm⟩
  simp only [List.getLast?_concat, Option.map_some, Option.getD_some]
  rcases List.mem_append.mp he with he | he
  · exact Nat.le_of_lt ((List.pairwise_append.mp h).2.2 e he last (by simp))
  · simp at he; simp [he]

/-- **In a log that one copy of the knowledge base wrote, each event has a higher number than those
before it,** whichever of a command's events a crash left, and whichever lines can't be read. -/
theorem numbers_rise {α : Type} (log : List (Stored α)) (h : Numbered log) :
    log.Pairwise (·.number < ·.number) := by
  induction h with
  | none => exact .nil
  | next log recorded left _ hr hl ih =>
    refine List.pairwise_append.mpr ⟨ih, ?_, ?_⟩
    · refine List.Pairwise.sublist hl (List.pairwise_map.mp ?_)
      rw [hr]
      exact List.pairwise_lt_range'
    · intro a ha b hb
      have := up_to_last log ih a ha
      have : b.number ∈ recorded.map (·.number) := List.mem_map_of_mem (hl.subset hb)
      rw [hr, List.mem_range'] at this
      omega
  | unread log read _ hr ih => exact ih.sublist hr

end Xynolog
