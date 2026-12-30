import Xynolog.Accepts.Cases
import Xynolog.Cases
import Xynolog.Control.Cases
import Xynolog.Steward.Cases
import Xynolog.Steward.Rules

/-! `lake exe check ../specs/src`: what Lean is given, held to the cases `make generate` prints.

- Each event is the same once it is read as its type and written again.
- The functions come to what archivist/event-rule-cases.json says of each log, and to what
  archivist/example-cases.json says of each stream of the example knowledge base.
- What is worked out from the states is too: a conversation's title and what its agents are called,
  and the example's storage-uri entries.
- `accept` comes to what archivist/ask-cases.json and archivist/lean-ask-cases.json say of each
  command, whose events and commands are the same written again too.
- Each DID of principals/kind-cases.json stands for an agent of the kind it says.
- The Steward's rules, and the definitions of their words, are steward/rules.json's, and by them and
  the cases' own, what is lacking in each record of steward/rule-cases.json is what it says. Where the text of each media type of
  media-types/cases.json comes from is what is said there.
- What is seen of each step of control/sequence-cases.json and control/lean-sequence-cases.json is what
  the control API's steps come to. -/

open Lean (Json ToJson FromJson toJson fromJson?)
open Xynolog

/-- What of the Steward's tables is otherwise than here, and how many cases there are. -/
def steward (specs : System.FilePath) : IO (List String × Nat) := do
  let read (file : String) : IO Json := do IO.ofExcept (Json.parse (← IO.FS.readFile (specs / file)))
  let table ← read "steward/rules.json"
  let cases ← read "steward/rule-cases.json"
  let registry ← read "media-types/registry.json"
  let types ← read "media-types/cases.json"
  let words ← read "steward/words.json"
  IO.ofExcept do
    let here := Steward.rules.map (·.rule)
    let same := (← table.getObjValAs? (List StewardDefinition) "definitions") = Steward.definitions ∧
      (← table.getObjValAs? (List StewardRule) "rules") = here ∧
      (← table.getObjValAs? Nat "pauseAfterCount") = Steward.pauseAfterCount
    let definitions := Steward.definitions ++
      (← cases.getObjValAs? (List StewardDefinition) "definitions")
    let rules := here ++ (← cases.getObjValAs? (List StewardRule) "rules")
    let sources ← Steward.sourcesOf registry
    let cases ← cases.getObjValAs? (List StewardRuleCase) "cases"
    return ((if same then [] else ["steward/rules.json is not what Lean writes: see lean/README.md"]) ++
      (Steward.beyond (← Steward.takesOf words) definitions rules).map
        (s!"steward: {·} is not about one resource and what it holds") ++
      (← (← types.getObjValAs? (List Json) "textSource").mapM (Steward.sourceDiffers sources)).filterMap
        id ++
      cases.filterMap (Steward.differs sources definitions rules), cases.length)

def main (arguments : List String) : IO UInt32 := do
  let [specs] := arguments
    | IO.eprintln "usage: check SPECS, where SPECS is specs/src as make generate prints it"
      return 2
  let each {α : Type} (file : String) (read : Json → Except String α) : IO (List α) := do
    (← cases specs file).mapM fun j => IO.ofExcept (read j)
  let ruled ← each "archivist/event-rule-cases.json" ruleCase
  let examples ← each "archivist/example-cases.json" exampleCase
  let kinds ← each "principals/kind-cases.json" kindCase
  let there ← IO.ofExcept (Accepts.resources (← listed specs "archivist/ask-cases.json" "resources"))
  let asked := (← ["archivist/ask-cases.json", "archivist/lean-ask-cases.json"].mapM
    (each · Accepts.case_)).flatten
  let come ← (ruled :: examples.map (·.1)).mapM fun logs => IO.ofExcept (comeTo logs)
  let (lacking, records) ← steward specs
  let (tables, sequences) ← Control.printed specs
    ["control/sequence-cases.json", "control/lean-sequence-cases.json"]
  let held := come.flatten ++ asked.map (Accepts.held there) ++ examples.flatMap (·.2) ++ kinds
  let differ := held.filterMap differs ++ lacking ++ sequences.filterMap (Control.differs tables)
  differ.forM (IO.eprintln ·)
  if differ.isEmpty then
    let logs := ruled ++ examples.flatMap (·.1)
    let events := (logs.map (·.events.length)).sum
    IO.println s!"{events} events are the same written again, {logs.length} logs come to what they \
      should, and so do the example's storage-uri entries and the agents of {kinds.length} DIDs, \
      {asked.length} commands are recorded or refused as they should be, the Steward's rules lack in \
      {records} records what they should, and {sequences.length} sequences of the control API's go as \
      they should"
    return 0
  IO.eprintln s!"{differ.length} differ"
  return 1
