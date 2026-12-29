import Xynolog.Cases

/-! `lake exe check ../specs/src`: what Lean is given, held to the cases `make generate` prints.

- Each event is the same once it is read as its type and written again.
- The functions come to what archivist/event-rule-cases.json says of each log, and to what
  archivist/example-cases.json says of each stream of the example knowledge base.
- What is worked out from the states is too: a conversation's title and what its agents are called,
  and the example's storage-uri entries.
- Each DID of principals/kind-cases.json stands for an agent of the kind it says. -/

open Lean (Json ToJson FromJson toJson fromJson?)
open Xynolog

def main (arguments : List String) : IO UInt32 := do
  let [specs] := arguments
    | IO.eprintln "usage: check SPECS, where SPECS is specs/src as make generate prints it"
      return 2
  let each {α : Type} (file : String) (read : Json → Except String α) : IO (List α) := do
    (← cases specs file).mapM fun j => IO.ofExcept (read j)
  let ruled ← each "archivist/event-rule-cases.json" ruleCase
  let examples ← each "archivist/example-cases.json" exampleCase
  let kinds ← each "principals/kind-cases.json" kindCase
  let come ← (ruled :: examples.map (·.1)).mapM fun logs => IO.ofExcept (comeTo logs)
  let differ := (come.flatten ++ examples.flatMap (·.2) ++ kinds).filterMap differs
  differ.forM (IO.eprintln ·)
  if differ.isEmpty then
    let logs := ruled ++ examples.flatMap (·.1)
    let events := (logs.map (·.events.length)).sum
    IO.println s!"{events} events are the same written again, {logs.length} logs come to what they \
      should, and so do the example's storage-uri entries and the agents of {kinds.length} DIDs"
    return 0
  IO.eprintln s!"{differ.length} differ"
  return 1
