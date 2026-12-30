import Xynolog.Cases
import Xynolog.Accepts.Conversation

/-! The cases of what is asked, as Lean reads them, and what `accept` comes to on each. -/

open Lean (Json ToJson FromJson toJson fromJson?)

namespace Xynolog.Accepts

/-- A case of archivist/ask-cases.json. -/
structure Case where
  what : String
  events : List Json
  asked : Json
  to : Json

def case_ (j : Json) : Except String Case :=
  return {
    what := ← j.getObjValAs? _ "why", events := ← j.getObjValAs? _ "events"
    asked := ← j.getObjVal? "asked", to := ← j.getObjVal? "comesTo" }

/-- The state of each resource that `events` are of, by its id. -/
def resources (events : List Json) : Except String (List (String × Resource.View)) := do
  let streams ← events.mapM streamOf
  let logs := streams.eraseDups.map fun (kind, id) => {
    what := id, kind, id, to := .null
    events := (events.zip streams).filterMap fun (event, stream) =>
      if stream = (kind, id) then some event else none }
  return (← known logs).resources

/-- The conversation that is asked about. -/
def conversationOf (asked : Json) : Except String String := do
  (← asked.getObjVal? "payload").getObjValAs? _ "conversationId"

open Conversation in
/-- What is asked, and of which record: that with `events` and `resources`. -/
def recordOf (resources : List (String × Resource.View)) (events : List Json) (asked : Json) :
    Except String (Record × Asked Command) := do
  let log : List Event ← events.mapM stored
  let some conversation := conversationState (← conversationOf asked) log
    | throw "the conversation cannot be read"
  let operation ← asked.getObjValAs? String "operation"
  let payload ← asked.getObjVal? "payload"
  let command : Command ← Payloads.read operation payload
  if (whole (Payloads.write command).2).compress ≠ (whole payload).compress then
    throw s!"{operation} is not the same written again"
  return ({ log, conversation, resource := (List.lookup · resources) },
    { sender := ← asked.getObjValAs? _ "userId", ask := command })

open Conversation in
/-- What is recorded or refused, as a case has it. -/
def caseOf : Or (List Recorded) → Json
  | .ok recorded => .mkObj [("recorded", toJson (recorded.map fun event =>
      let (type, payload) := Payloads.write event.payload
      Json.mkObj [("type", type), ("userId", event.userId),
        ("instrument", toJson event.instrument), ("payload", payload)]))]
  | .error refusal =>
    let (name, filled) := refusal.write
    .mkObj [("refusal", name),
      ("filled", .mkObj (filled.map fun (name, text) => (name, toJson text)))]

/-- What comes of what is asked, where the record has `events` and `resources`. -/
def comesTo (resources : List (String × Resource.View)) (events : List Json) (asked : Json) :
    Except String Json := do
  let (record, asked) ← recordOf resources events asked
  return caseOf (Conversation.accept record asked)

def held (resources : List (String × Resource.View)) (asked : Case) : Held :=
  { what := asked.what, here := comesTo resources asked.events asked.asked, there := asked.to }

end Xynolog.Accepts
