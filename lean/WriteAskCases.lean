import Breaks.Accepts
import Breaks.Near

/-! `lake exe asks ../specs/src`: whether archivist/lean-ask-cases.json is what Lean writes. With
`write` after it, that table is written, as OCaml.

It is for what the Archivist accepts (Xynolog/Accepts/) as WriteCases.lean is for the event rules. A
case is found near one that is written: with an event more, less or otherwise, or with something else
asked. -/

open Lean (Json toJson)
open Xynolog Xynolog.Accepts

/-- What no case shows, and why. -/
def unseen : List (String × String) := [
  ("List.byValue without `arguments := call.arguments.byValue`",
    "a table has each number written in one way (conformance/ocaml/archivist/conversations.ml sends one \
      written otherwise)"),
  ("Conversation.startRun with `need (c.runs.hasNone q.runId) (.idTaken (kind := \"run\") (id := \
    q.runId))` looked at before `needBegun c`", "a conversation with no turn has no run")]

/-- What is there in every case, by its id. -/
abbrev There := List (String × Resource.View)

/-- Which of `places` the case shows, broken so. None where it can't be asked. -/
def shows (there : There) (places : List Nat) (asked : Case) : List Nat :=
  match recordOf there asked.events asked.asked with
  | .error _ => []
  | .ok (record, ask) =>
    let come (place : Nat) := (caseOf (@Conversation.accept ⟨place⟩ record ask)).compress
    let right := come 0
    places.filter fun place => come place != right

/-! ### Cases near one that is written -/

/-- `asked` with `acts` for its events and `ask` for what is asked, all of its own conversation. -/
def Xynolog.Accepts.Case.of (moments : List Json) (asked : Case) (acts : List Json) (ask : Json) :
    Case :=
  let id := (conversationOf asked.asked).toOption.getD ""
  { asked with
    to := .null
    events := (acts.zip moments).zipIdx.map fun ((act, moment), i) =>
      ofConversation id (placed moment (i + 1) act)
    asked := ofConversation id ask }

/-- The cases that differ from `asked` in one place. `acts` are the events that are done in any case,
and `asks` what is asked in any. -/
def near (moments acts asks : List Json) (asked : Case) : List Case :=
  let own := asked.events.map act
  let alike (typed : Json → Option String) (all : List Json) (one : Json) :=
    all.filter fun other => typed other == typed one
  let operation (ask : Json) := (ask.getObjValAs? String "operation").toOption
  let changed := own.zipIdx.flatMap fun (one, i) =>
    own.eraseIdx i :: (lessOf one ++ otherwise (alike typeOf acts one) one).map (own.set i ·)
  let more := (List.range (own.length + 1)).flatMap fun i => acts.map (own.insertIdx i ·)
  (lessOf asked.asked ++ otherwise (alike operation asks asked.asked) asked.asked ++ asks).map
    (asked.of moments own ·) ++ (changed ++ more).map (asked.of moments · asked.asked)

/-- Each case that is a little shorter than `asked`. -/
def shorterThan (moments : List Json) (asked : Case) : List Case :=
  let own := asked.events.map act
  (own.zipIdx.reverse.map (own.eraseIdx ·.2) ++
    own.zipIdx.flatMap fun (one, i) => (lessOf one).map (own.set i ·)).map
      (asked.of moments · asked.asked) ++
    (lessOf (at_ "payload" (without "conversationId") asked.asked)).map (asked.of moments own ·)

/-! ### The table -/

/-- The case `number` of the table, in a conversation of its own, and what comes of it. -/
def row (there : There) (moments : List Json) (number : Nat) (asked : Case) (shown : List Way) :
    Except String Json := do
  let asked := { asked with asked := ofConversation s!"by-lean-{number}" asked.asked }.of moments
    (asked.events.map act) asked.asked
  let events := asked.events.zipIdx.map fun (event, i) => event.setObjVal! "id" (eventId number i)
  return whole (Json.mkObj [
    ("why", whyShown shown), ("axioms", toJson (shown.map (·.of_)).eraseDups),
    ("events", toJson events), ("asked", asked.asked),
    ("comesTo", ← @comesTo ⟨0⟩ there events asked.asked)])

/-- The table, as OCaml's definitions have it. -/
def module (rows : List Json) : Except String String := do
  let rows ← rows.mapM fun row => do
    let text (j : Json) (member : String) := quoted <$> j.getObjValAs? String member
    let asked ← row.getObjVal? "asked"
    let to ← row.getObjVal? "comesTo"
    let comesTo ← if let .ok refusal := text to "refusal" then do
        let filled ← to.getObjVal? "filled"
        let filled ← (filled.getObj?.map (·.toList)).bind (·.mapM fun (name, text) => do
          pure s!"({quoted name}, {quoted (← text.getStr?)})")
        pure s!"Refused \{ refusal = {refusal}; filled = {listOf id filled} }"
      else do
        let recorded ← (← to.getObjValAs? (List Json) "recorded").mapM fun event => do
          let instrument := match event.getObjVal? "instrument" with
            | .ok instrument => s!"Some ({ocaml instrument})"
            | .error _ => "None"
          pure s!"\{ type_ = {← text event "type"}; user_id = {← text event "userId"};
            instrument = {instrument}; payload = {ocaml (← event.getObjVal? "payload")} }"
        pure s!"Recorded \{ recorded = {listOf id recorded} }"
    return s!"\{ why = {← text row "why"};
      axioms = {listOf quoted (← row.getObjValAs? _ "axioms")};
      events = {listOf ocaml (← row.getObjValAs? _ "events")};
      asked = \{ operation = {← text asked "operation"}; user_id = {← text asked "userId"};
        payload = {ocaml (← asked.getObjVal? "payload")} };
      comes_to = {comesTo} }"
  return s!"(* Lean writes this (lean/WriteAskCases.lean), and nobody else does. *)

open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Archivist_lean_ask_cases

let v =
  Author.table \"archivist\" \"lean-ask-cases\" ~stamp
    \{ comment = \"More of what archivist/ask-cases.json has, of the `resources` there, which Lean \
writes of what the Archivist accepts (ARCHIVIST.md § Conversations). Each case is here for a way to be \
wrong that no case by hand notices, and `why` says which. `axioms` names what of Lean's would be wrong.\";
      cases = [{";\n".intercalate rows}] }
"

def main (arguments : List String) : IO UInt32 := do
  let (specs, write) ← match arguments with
    | [specs] => pure (specs, false)
    | [specs, "write"] => pure (specs, true)
    | _ =>
      IO.eprintln "usage: asks SPECS [write], where SPECS is specs/src as make generate prints it"
      return 2
  let file := "archivist/ask-cases.json"
  let there ← IO.ofExcept (resources (← listed specs file "resources"))
  let asked ← IO.ofExcept ((← cases specs file).mapM case_)
  let differ := (asked.map (@held ⟨0⟩ there)).filterMap differs
  if !differ.isEmpty then
    differ.forM (IO.eprintln ·)
    IO.eprintln s!"{differ.length} differ, so nothing is written: see lake exe check"
    return 1
  let shows := shows there
  let all := unnoticed Accepts.ways unseen fun place =>
    asked.any fun asked => !(shows [place] asked).isEmpty
  let moments := (asked.map (·.events.filterMap (·.getObjVal? "timestamp" |>.toOption))).foldl
    (init := []) fun longest moments => if longest.length < moments.length then moments else longest
  let acts := (asked.flatMap (·.events.map act)).eraseDups
  let asks := (asked.map (·.asked)).eraseDups
  let found := find (near moments acts asks) shows (shortest (shorterThan moments)) all.open_ asked
  let left := all.open_.filter fun place => found.all fun asked => (shows [place] asked).isEmpty
  let rows ← IO.ofExcept (((fewest shows all.open_ found).zipIdx 1).mapM fun ((asked, shown), number) =>
    row there moments number asked (all.named shown))
  if write then
    IO.print (← IO.ofExcept (module rows))
    return 0
  let table := "archivist/lean-ask-cases.json"
  if ← all.wrong "case" table left rows (← cases specs table) then return 1
  IO.println s!"Of {Accepts.ways.length} ways to be wrong in one place about what is accepted, \
    {unseen.length} are such that no case shows them; the cases by hand notice {all.noticed unseen}, and \
    the {rows.length} that Lean writes the other {all.open_.length}"
  return 0
