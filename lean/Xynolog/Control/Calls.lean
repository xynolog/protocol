/-! What goes between a client of the Control API and the launcher about each request, whatever the
request asks for. Whose turn it is comes after: Turns.lean. -/

namespace Xynolog.Control

/-! LAUNCHER-CONTROL.md shows what follows, as it is here. -/

/-- What an answer says: that the operation ended, or that the request was cancelled, and whether its
operation may still run. -/
inductive Answer where
  | ended
  | cancelled (mayStillRun : Bool)
  deriving DecidableEq

/-- A line about the request `n`, of those the launcher took, counted from 0. The line itself has only
the `id`. A request under an `id` that is in flight is not taken, and is `refused` under no `id`. -/
inductive Line where
  | asked (n : Nat) (id : String)
  | told (n : Nat) (id : String)
  | answered (n : Nat) (id : String) (answer : Answer)
  | refused
  deriving DecidableEq

structure Call where
  id : String
  answered : Bool
  deriving DecidableEq

/-- Each request the launcher took, and each line, in the order they came. -/
structure Calls where
  calls : List Call := []
  lines : List Line := []
  deriving DecidableEq

/-- The request in flight under `id`: the launcher took it, and has not answered it. -/
def Calls.inFlight (c : Calls) (id : String) : Option Nat :=
  c.calls.findIdx? fun call => call.id = id ∧ call.answered = false

/-- A request comes. It is refused where one is in flight under its `id`. -/
def Calls.ask (c : Calls) (id : String) : Calls :=
  if (c.inFlight id).isSome then { c with lines := c.lines ++ [.refused] }
  else {
    calls := c.calls ++ [{ id := id, answered := false }]
    lines := c.lines ++ [.asked c.calls.length id] }

/-- The launcher says something of the request `n`: nothing, once it is answered. -/
def Calls.tell (c : Calls) (n : Nat) : Calls :=
  match c.calls[n]? with
  | some { id, answered := false } => { c with lines := c.lines ++ [.told n id] }
  | _ => c

/-- The launcher answers the request `n`, unless it has. -/
def Calls.answer (c : Calls) (n : Nat) (answer : Answer) : Calls :=
  match c.calls[n]? with
  | some { id, answered := false } => {
    calls := c.calls.set n { id := id, answered := true }
    lines := c.lines ++ [.answered n id answer] }
  | _ => c

end Xynolog.Control
