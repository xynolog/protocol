import Breaks.Control
import Breaks.Near

/-! `lake exe sequences ../specs/src`: whether control/lean-sequence-cases.json is what Lean writes. With
`write` after it, that table is written, as OCaml.

It is for the steps of the control API (Xynolog/Control/) as WriteCases.lean is for the event rules. A
sequence is found near one that is written: with a step more, less or otherwise. -/

open Lean (Json toJson)
open Xynolog Xynolog.Control

/-- What no sequence shows, and why. -/
def unseen : List (String × String) :=
  let itsOwn := "the client sees nothing of a line that is its own"
  let answered := "nothing looks at the `id` of a request that is answered"
  let onlyWhatCan := "it says what can't happen, and a sequence has only what can"
  [
    ("Control.Calls.ask with another `lines` than `c.lines ++ [.asked c.calls.length id]`", itsOwn),
    ("Control.Calls.answer, at `some { id, answered := false }`, with another `id` than `id`", answered)] ++
  ([
    "at `.ask id exclusive`, with `s.closed = false` always so",
    "at `.ask id exclusive`, without `guard (s.closed = false)`",
    "at `.cancel id`, with `s.closed = false` always so",
    "at `.cancel id`, without `guard (s.closed = false)`",
    "at `.close`, with `s.closed = false` always so",
    "at `.close`, without `guard (s.closed = false)`",
    "at `.begin n`, without `guard (s.isNext n)`",
    "at `.tell n`, without `guard (s.runs n)`",
    "at `.giveUpTurn n`, with `s.work[n]? = some (.runs (holdsTurn := true))` always so",
    "at `.giveUpTurn n`, without `guard (s.work[n]? = some (.runs (holdsTurn := true)))`",
    "at `.finish n`, without `guard (s.runs n)`"].map fun where_ =>
      ("Control.Server.step, " ++ where_, onlyWhatCan))

/-- Which of `places` the steps show, broken so. None where they can't happen. -/
def shows (tables : Tables) (places : List Nat) (steps : List ControlDoes) : List Nat :=
  let come (place : Nat) := (@seen ⟨place⟩ tables {} steps).toOption.map inAnyOrder
  match come 0 with
  | none => []
  | right => places.filter fun place => come place != right

/-- The sequences that differ from `steps` in one step, which is one of `all` where it is another. -/
def near (all steps : List ControlDoes) : List (List ControlDoes) :=
  steps.zipIdx.flatMap (fun (_, i) => steps.eraseIdx i :: all.map (steps.set i ·)) ++
    (List.range (steps.length + 1)).flatMap fun i => all.map (steps.insertIdx i ·)

/-- `steps` without what the operation `n` does, where those after it are one place earlier. -/
def withoutOperation (n : Nat) (steps : List ControlDoes) : List ControlDoes :=
  let earlier (m : Nat) := if m > n then m - 1 else m
  steps.filterMap fun
    | .controlTell does => if does.operation = n then none else
        some (.controlTell { does with operation := earlier does.operation })
    | .controlGiveUpTurn does => if does.operation = n then none else
        some (.controlGiveUpTurn { does with operation := earlier does.operation })
    | .controlFinish does => if does.operation = n then none else
        some (.controlFinish { does with operation := earlier does.operation })
    | does => some does

/-- Each sequence that is a little shorter than `steps`. -/
def shorterThan (steps : List ControlDoes) : List (List ControlDoes) :=
  steps.zipIdx.reverse.flatMap fun (_, i) =>
    let less := steps.eraseIdx i
    less :: (List.range steps.length).map (withoutOperation · less)

/-! ### The table -/

def row (tables : Tables) (steps : List ControlDoes) (shown : List Way) : Except String Json := do
  let seen ← @seen ⟨0⟩ tables {} steps
  return Json.mkObj [
    ("why", whyShown shown), ("axioms", toJson (shown.map (·.of_)).eraseDups),
    ("steps", toJson ((steps.zip seen).map fun (does, seen) =>
      Json.mkObj [("does", toJson does), ("seen", toJson seen)]))]

/-- A step of the table, as OCaml's definitions have it: a constructor by its `what`, with what is beside
that. -/
partial def written (j : Json) : Except String String := do
  let what ← j.getObjValAs? String "what"
  let constructor := (what.replace "-" "_").capitalize
  let members := ((← j.getObj?).toList.filter (·.1 ≠ "what"))
  if members.isEmpty then return constructor
  return s!"{constructor} \{ {"; ".intercalate (← members.mapM fun (member, value) =>
    return s!"{member} = {← of member value}")} }"
where
  of (member : String) (value : Json) : Except String String := do
    match member, value with
    | "operation", value => return value.compress
    | "line", value => return quoted (← value.getStr?)
    | "id", value => return ocaml value
    | "answer", value =>
      let id ← value.getObjVal? "id"
      let .ok error := value.getObjVal? "error" | return s!"\{ id = {ocaml id} }"
      let id := if id.isNull then "None" else s!"Some ({ocaml id})"
      return s!"\{ id = {id}; error = \{ code = {(← error.getObjVal? "code").compress};
        data = {← data error} } }"
    | member, _ => throw s!"what {member} is in OCaml isn't said"
  data (error : Json) : Except String String := do
    let .ok data := error.getObjVal? "data" | return "None"
    return s!"Some \{ code = {quoted (← data.getObjValAs? String "code")};
      retryable = {← data.getObjValAs? Bool "retryable"}; fields = None; supported = None;
      may_still_run = Some {← data.getObjValAs? Bool "mayStillRun"} }"

/-- The table, as OCaml's definitions have it. -/
def module (rows : List Json) : Except String String := do
  let rows ← rows.mapM fun row => do
    let steps ← (← row.getObjValAs? (List Json) "steps").mapM fun step => do
      let seen ← (← step.getObjValAs? (List Json) "seen").mapM written
      return s!"\{ does = {← written (← step.getObjVal? "does")}; seen = {listOf id seen} }"
    return s!"\{ why = {quoted (← row.getObjValAs? String "why")};
      axioms = {listOf quoted (← row.getObjValAs? _ "axioms")};
      steps = {listOf id steps} }"
  return s!"(* Lean writes this (lean/WriteSequenceCases.lean), and nobody else does. *)

open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Control_lean_sequence_cases

let v =
  Author.table \"control\" \"lean-sequence-cases\" ~stamp
    \{ comment = \"More of what control/sequence-cases.json has, which Lean writes of the steps of a \
control server (LAUNCHER-CONTROL.md § Requests and turns). Each case is here for a way to be wrong that \
no case by hand notices, and `why` says which. `axioms` names what of Lean's would be wrong.\";
      cases = [{";\n".intercalate rows}] }
"

def main (arguments : List String) : IO UInt32 := do
  let (specs, write) ← match arguments with
    | [specs] => pure (specs, false)
    | [specs, "write"] => pure (specs, true)
    | _ =>
      IO.eprintln "usage: sequences SPECS [write], where SPECS is specs/src as make generate prints it"
      return 2
  let (tables, sequences) ← printed specs ["control/sequence-cases.json"]
  let differ := sequences.filterMap (@differs ⟨0⟩ tables)
  if !differ.isEmpty then
    differ.forM (IO.eprintln ·)
    IO.eprintln s!"{differ.length} differ, so nothing is written: see lake exe check"
    return 1
  let shows := shows tables
  let sequences := sequences.map (·.does)
  let all := unnoticed Control.ways unseen fun place =>
    sequences.any fun steps => !(shows [place] steps).isEmpty
  let near := near (sequences.flatten).eraseDups
  let found := find near shows (shortest shorterThan) all.open_ sequences
  let left := all.open_.filter fun place => found.all fun steps => (shows [place] steps).isEmpty
  let rows ← IO.ofExcept ((fewest shows all.open_ found).mapM fun (steps, shown) =>
    row tables steps (all.named shown))
  if write then
    IO.print (← IO.ofExcept (module rows))
    return 0
  let table := "control/lean-sequence-cases.json"
  if ← all.wrong "sequence" table left rows (← rowsOf specs table) then return 1
  IO.println s!"Of {Control.ways.length} ways to be wrong in one place about a request to the control \
    API, {unseen.length} are such that no sequence shows them; those by hand notice \
    {all.noticed unseen}, and the {rows.length} that Lean writes the other {all.open_.length}"
  return 0
