import Printed.Control
import Xynolog.Control.Turns

/-! The sequences that `make generate` prints, as Lean reads them, and what is seen of each step. -/

namespace Xynolog.Control
open Lean (Json toJson)

/-! ### What the printed tables say -/

/-- The methods, and the errors that say a request is refused, or cancelled. -/
structure Tables where
  methods : List ControlMethod
  refused : Json
  cancelled : (mayStillRun : Bool) → Json

/-- The one of `rows` whose `member` is `value`. -/
def rowOf (rows : Json) (member value : String) : Except String Json := do
  match (← rows.getArr?).toList.filter fun row => (row.getObjValAs? String member).toOption = some value with
  | [row] => return row
  | _ => throw s!"not one has the {member} {value}"

/-- By control/methods.json, control/rpc-codes.json and errors/codes.json. -/
def tablesOf (methods rpcCodes codes : Json) : Except String Tables := do
  let invalid ← rowOf (← rpcCodes.getObjVal? "codes") "name" "invalid-request"
  let code := "control.cancelled"
  let cancelled ← rowOf (← (← codes.getObjVal? "control").getObjVal? "codes") "code" code
  let rpc ← cancelled.getObjVal? "rpc"
  let retryable ← cancelled.getObjVal? "retryable"
  return {
    methods := ← methods.getObjValAs? _ "methods"
    refused := Json.mkObj [("code", ← invalid.getObjVal? "number")]
    cancelled := fun mayStillRun => Json.mkObj [("code", rpc), ("data", Json.mkObj [
      ("code", code), ("retryable", retryable), ("mayStillRun", mayStillRun)])] }

/-! ### What is seen -/

inductive Seen where
  | begins (n : Nat)
  | sends (line : Line)
  | exits

/-- What is seen, as a case has it: nothing, of the client's own line. -/
def Seen.write (tables : Tables) : Seen → Except String (Option Json)
  | .begins n => return some (Json.mkObj [("what", "begins"), ("operation", n)])
  | .sends (.asked ..) => return none
  | .sends (.told _ id) => return some (Json.mkObj [("what", "told"), ("id", ← Json.parse id)])
  | .sends (.answered _ id .ended) => return some (Json.mkObj [("what", "result"),
      ("answer", Json.mkObj [("id", ← Json.parse id), ("result", true)])])
  | .sends (.answered _ id (.cancelled mayStillRun)) => return some (Json.mkObj [("what", "error"),
      ("answer", Json.mkObj [("id", ← Json.parse id), ("error", tables.cancelled mayStillRun)])])
  | .sends .refused => return some (Json.mkObj [("what", "error"),
      ("answer", Json.mkObj [("id", .null), ("error", tables.refused)])])
  | .exits => return some (Json.mkObj [("what", "exits")])

/-- The server after a step, once the operation that is next has begun, and what is seen of that. None
where the step can't happen, or two would be next. -/
def Server.drive (s : Server) (step : Step) : Option (Server × List Seen) := do
  let t ← s.step step
  let t ← match (List.range t.work.length).filter t.isNext with
    | [] => some t
    | [n] => t.step (.begin n)
    | _ => none
  let begins := (List.range t.work.length).filter fun n => t.runs n && !s.runs n
  let sends := t.calls.lines.drop s.calls.lines.length
  let exits := if t.exits && !s.exits then [.exits] else []
  return (t, begins.map .begins ++ sends.map .sends ++ exits)

/-! ### A case -/

/-- A server, and the method of each request that it took. -/
structure Driven where
  server : Server := {}
  methods : List ControlMethod := []

/-- What the client sends. An id is told apart by its JSON. Where a request is refused, its method isn't
looked at. -/
def Driven.read (d : Driven) (tables : Tables) (line : String) : Except String (Step × List ControlMethod) := do
  let message ← Json.parse line
  let name ← message.getObjValAs? String "method"
  if name = "notifications/cancelled" then
    return (.cancel (← message.getObjValAs? Cancelled "params").requestId.text, [])
  let id := (← message.getObjValAs? Raw "id").text
  if (d.server.calls.inFlight id).isSome then return (.ask id false, [])
  match tables.methods.find? (·.name = name) with
  | some method => return (.ask id method.exclusive, [method])
  | none => throw s!"no method is {name}"

/-- What happens, and the method of the request it is, if it is one that is taken. -/
def Driven.stepOf (d : Driven) (tables : Tables) : ControlDoes → Except String (Step × List ControlMethod)
  | .controlLine does => d.read tables does.line
  | .controlClose _ => return (.close, [])
  | .controlTell does => do
    let some method := d.methods[does.operation]? | throw s!"there is no operation {does.operation}"
    if !method.sends.contains "notifications/progress" then
      throw s!"{method.name} says nothing of itself"
    return (.tell does.operation, [])
  | .controlGiveUpTurn does => do
    let some method := d.methods[does.operation]? | throw s!"there is no operation {does.operation}"
    if !method.givesUpTurn then throw s!"{method.name} doesn't give up its turn"
    return (.giveUpTurn does.operation, [])
  | .controlFinish does => return (.finish does.operation, [])

/-- What is seen of each step that the client and the operations take from `d` on. -/
def seen (tables : Tables) (d : Driven) : List ControlDoes → Except String (List (List Json))
  | [] => return []
  | does :: steps => do
    let (step, taken) ← d.stepOf tables does
    let some (server, now) := d.server.drive step
      | throw s!"this can't happen: {(toJson does).compress}"
    let now ← now.filterMapM (·.write tables)
    return now :: (← seen tables { server, methods := d.methods ++ taken } steps)

structure Case where
  why : String
  does : List ControlDoes
  seen : List (List Json)

def case_ (j : Json) : Except String Case := do
  let steps ← j.getObjValAs? (List Json) "steps"
  return {
    why := ← j.getObjValAs? _ "why"
    does := ← steps.mapM (·.getObjValAs? _ "does")
    seen := ← steps.mapM (·.getObjValAs? _ "seen") }

/-- What is seen of a step is in no order. -/
def inAnyOrder (seen : List (List Json)) : List (List String) :=
  seen.map fun now => (now.map Json.compress).mergeSort

/-- What is seen of a case, where that is something else than it says. -/
def differs (tables : Tables) (case : Case) : Option String :=
  match seen tables {} case.does with
  | .error why => some s!"{case.why}\n  {why}"
  | .ok here =>
    if inAnyOrder here = inAnyOrder case.seen then none
    else some s!"{case.why}\n  here  {(toJson here).compress}\n  there {(toJson case.seen).compress}"

/-- A printed table. -/
def tableOf (specs : System.FilePath) (file : String) : IO Json := do
  IO.ofExcept (Json.parse (← IO.FS.readFile (specs / file)))

def rowsOf (specs : System.FilePath) (file : String) : IO (List Json) := do
  IO.ofExcept ((← tableOf specs file).getObjValAs? _ "cases")

/-- What the tables say, and the cases of `files`. -/
def printed (specs : System.FilePath) (files : List String) : IO (Tables × List Case) := do
  let tables ← IO.ofExcept (tablesOf (← tableOf specs "control/methods.json")
    (← tableOf specs "control/rpc-codes.json") (← tableOf specs "errors/codes.json"))
  let cases ← files.mapM fun file => do IO.ofExcept ((← rowsOf specs file).mapM case_)
  return (tables, cases.flatten)

end Xynolog.Control
