import Printed.Events
import Xynolog.Lists

/-! One order for a log that more than one copy of a knowledge base wrote to, once they are merged with every
line of each kept. No contract says this, and no page shows it.

It is `order`, which goes by what the copy that recorded each event had by then. Where nothing else says what
that was, `byNumbers` does, and a log's order is `order (byNumbers known log) log`. -/

namespace Xynolog.Merged
variable {α : Type}

/-- An event is told apart by its id, so a line that is there twice is one event. -/
instance : Keyed (Stored α) String := ⟨fun e => some e.id⟩

/-- Whether `a` is no later than `b`, by the clock. Of two events of one moment the one with the lower number
is the earlier, and of two that share their number too, the one with the lower id. Each timestamp is written
in the same form, so the earlier of two is the one that is lower as text. -/
def noLater (a b : Stored α) : Bool :=
  a.timestamp < b.timestamp ∨ a.timestamp = b.timestamp ∧
    (a.metadata.sequenceNumber < b.metadata.sequenceNumber ∨
      a.metadata.sequenceNumber = b.metadata.sequenceNumber ∧ a.id ≤ b.id)

/-- The events of a log by the clock, each once. An id is taken to be on one event only: of two lines that
have one id and differ, the first is kept, and so the order of the lines would show. -/
def byClock (log : List (Stored α)) : List (Stored α) := (log.foldl List.keepFirst []).mergeSort noLater

/-! ### The order, given what each event's copy had

`saw a b` is that the copy that recorded `a` had `b` by then. How that is known is not said here. -/

/-- The first of those left whose copy had none of them when it recorded it. There is none where the copy of
each is said to have had one of them. -/
def nextOf (saw : Stored α → Stored α → Bool) (left : List (Stored α)) : Option (Stored α) :=
  left.find? fun a => left.all fun b => !saw a b

/-- Those left, each as its turn comes, or nothing where none is next. It takes at most `n` steps. -/
def arrange (saw : Stored α → Stored α → Bool) : Nat → List (Stored α) → Option (List (Stored α))
  | _, [] => some []
  | 0, _ => none
  | n + 1, left => do
    let a ← nextOf saw left
    let others ← arrange saw n (left.remove (key a))
    some (a :: others)

/-- The one order of a log. -/
def order (saw : Stored α → Stored α → Bool) (log : List (Stored α)) : Option (List (Stored α)) :=
  arrange saw (byClock log).length (byClock log)

/-! ### What a log's numbers say that each event's copy had -/

/-- No two events of the log share a number, up to `n`. -/
def numbersApart (log : List (Stored α)) (n : Nat) : Bool :=
  log.all fun a => log.all fun b =>
    a.metadata.sequenceNumber ≤ n → a.metadata.sequenceNumber = b.metadata.sequenceNumber → a.id = b.id

/-- By a log's numbers, the copy that recorded an event had each event with a lower one, as long as no two
events share a number up to that lower one. `known` is what is known besides: nothing, or for one that it had
what the event names. -/
def byNumbers (known : Stored α → Stored α → Bool) (log : List (Stored α)) (a b : Stored α) : Bool :=
  b.metadata.sequenceNumber < a.metadata.sequenceNumber ∧ numbersApart log b.metadata.sequenceNumber ∨
    known a b

end Xynolog.Merged
