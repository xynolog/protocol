import Xynolog.Control.Calls

/-! Whose turn it is among the operations of the launcher's control server, and what becomes of each. -/

namespace Xynolog.Control

/-! LAUNCHER-CONTROL.md shows what follows, as it is here. -/

/-- What a request's operation does. It waits for its turn. It runs, and holds the turn or doesn't. It
has ended. Or it never runs, since its request was cancelled as it waited. -/
inductive Work where
  | waits
  | runs (holdsTurn : Bool)
  | ended
  | never
  deriving DecidableEq

def Work.isRunning : Work → Bool
  | .runs _ => true
  | _ => false

/-- The requests, what the operation of each does, and whether the launcher reads no more. -/
structure Server where
  calls : Calls := {}
  work : List Work := []
  closed : Bool := false
  deriving DecidableEq

/-- What can happen. The client asks, cancels a request, or closes the launcher's stdin, which SIGINT and
SIGTERM do too. An operation begins, says something of itself, gives up its turn, or ends. -/
inductive Step where
  | ask (id : String) (exclusive : Bool)
  | cancel (id : String)
  | close
  | begin (n : Nat)
  | tell (n : Nat)
  | giveUpTurn (n : Nat)
  | finish (n : Nat)

/-- Whether the operation `n` is next: it waits, none holds the turn, and none that came before it
waits. -/
def Server.isNext (s : Server) (n : Nat) : Bool :=
  s.work[n]? = some .waits ∧ .runs (holdsTurn := true) ∉ s.work ∧ .waits ∉ s.work.take n

/-- Whether the operation `n` runs. -/
def Server.runs (s : Server) (n : Nat) : Bool := s.work[n]?.any Work.isRunning

/-- The request `n` is cancelled, and so answered at once. Its operation never runs where it waits, and
goes on where it runs. -/
def Server.cancel (s : Server) (n : Nat) : Server :=
  if s.work[n]? = some .waits then { s with
    calls := s.calls.answer n (.cancelled (mayStillRun := false))
    work := s.work.set n .never }
  else { s with calls := s.calls.answer n (.cancelled (mayStillRun := true)) }

/-- The server after a step, or none where that can't happen. -/
def Server.step (s : Server) : Step → Option Server
  | .ask id exclusive => do
    guard (s.closed = false)
    if (s.calls.inFlight id).isSome then some { s with calls := s.calls.ask id }
    else some { s with
      calls := s.calls.ask id
      work := s.work ++ [if exclusive then .waits else .runs (holdsTurn := false)] }
  | .cancel id => do
    guard (s.closed = false)
    match s.calls.inFlight id with
    | some n => some (s.cancel n)
    | none => some s
  | .close => do
    guard (s.closed = false)
    some { (List.range s.work.length).foldl Server.cancel s with closed := true }
  | .begin n => do
    guard (s.isNext n)
    some { s with work := s.work.set n (.runs (holdsTurn := true)) }
  | .tell n => do
    guard (s.runs n)
    some { s with calls := s.calls.tell n }
  | .giveUpTurn n => do
    guard (s.work[n]? = some (.runs (holdsTurn := true)))
    some { s with work := s.work.set n (.runs (holdsTurn := false)) }
  | .finish n => do
    guard (s.runs n)
    some { s with
      calls := s.calls.answer n .ended
      work := s.work.set n .ended }

/-- Whether the launcher exits: it reads no more, and no operation runs. -/
def Server.exits (s : Server) : Bool := s.closed ∧ ¬ s.work.any Work.isRunning

end Xynolog.Control
