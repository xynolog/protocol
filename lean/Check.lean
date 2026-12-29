import Xynolog.EventRules.Resource
import Xynolog.EventRules.Vocabulary
import Xynolog.EventRules.Principal
import Xynolog.EventRules.Conversation

/-! `lake exe check ../specs/src`: what Lean is given, held to the cases `make generate` prints.

- Each event is the same once it is read as its type and written again.
- The functions come to what archivist/event-rule-cases.json says of each log, and to what
  archivist/example-cases.json says of each stream of the example knowledge base. -/

open Lean (Json ToJson FromJson toJson fromJson?)
open Xynolog

/-- A printed table of the Archivist's. -/
def table (specs : System.FilePath) (file : String) : IO Json := do
  IO.ofExcept (Json.parse (← IO.FS.readFile (specs / "archivist" / file)))

/-! ### What is compared -/

/-- `j` without the members that `isLeftOut` of what they are in, and without one that is `null`,
which is how Lean writes one that is absent. -/
partial def leaving (isLeftOut : Json → String → Bool) (j : Json) : Json :=
  match j with
  | .arr items => .arr (items.map (leaving isLeftOut))
  | .obj members => Json.mkObj ((members.toList.filter fun (member, value) =>
      !value.isNull && !isLeftOut j member).map fun (member, value) =>
        (member, leaving isLeftOut value))
  | j => j

/-- An event, all of it. -/
def whole : Json → Json := leaving fun _ _ => false

/-- What a log comes to, but for what an agent is called, which no event says. -/
def compared : Json → Json := leaving fun j member =>
  member == "name" && (fromJson? j : Except String Agent).isOk

def at_ (member : String) (f : Json → Json) (j : Json) : Json :=
  match j.getObjVal? member with
  | .ok value => j.setObjVal! member (f value)
  | .error _ => j

def without (member : String) : Json → Json
  | .obj members => .obj (members.erase member)
  | j => j

def inAnyOrder : Json → Json
  | .arr items => .arr (items.qsort fun a b => a.compress < b.compress)
  | j => j

/-- A view, whose texts no file holds, and whose representations are in no order that is said. -/
def viewed (j : Json) : Json :=
  at_ "resource" (at_ "representations" inAnyOrder) (without "texts" j)

/-- An event, which is the same written again. -/
def stored [Payloads P] (j : Json) : Except String (Stored P) := do
  let event ← fromJson? j
  let here := (whole (toJson event)).compress
  let there := (whole j).compress
  if here = there then return event
  else throw s!"an event is not the same written again:\n  here  {here}\n  there {there}"

/-- A stream's events, and what it should come to: `null` where its last event does not fit. -/
structure Log where
  what : String
  kind : String
  id : String
  events : List Json
  to : Json

/-- A conversation and its runs, as they are answered: each run's steps are beside it. -/
def answered (id : String) (c : Conversation.ConversationSoFar) : Json :=
  let runs := c.runs.map fun run => (without "steps" (toJson run), toJson run.steps)
  Json.mkObj [
    ("conversation", (toJson c).setObjVal! "runs" (toJson (runs.map (·.1)))),
    ("runs", toJson (runs.map fun (run, steps) =>
      Json.mkObj [("conversationId", id), ("run", run), ("steps", steps)]))]

def comesTo (log : Log) : Except String Json := do
  match log.kind with
  | "resource" =>
    return viewed (toJson (Resource.resourceState log.id
      (← log.events.mapM stored)))
  | "vocabulary" =>
    return toJson (Vocabulary.vocabularyState (← log.events.mapM stored))
  | "principal" =>
    return toJson (Principal.profilesState (← log.events.mapM stored))
  | "conversation" =>
    let events ← log.events.mapM stored
    if log.to.isNull && (Conversation.conversationState log.id events.dropLast).isNone then
      throw "an event before the last does not fit"
    return ((Conversation.conversationState log.id events).map (answered log.id)).getD .null
  | kind => throw s!"no function takes a {kind}'s stream"

def conversationSaid (j : Json) : Except String Json :=
  return Json.mkObj [("conversation", without "title" (← j.getObjVal? "conversation")),
    ("runs", ← j.getObjVal? "runs")]

def vocabularySaid (entityTypes tagSchemas : Json) : Except String Json :=
  return Json.mkObj [("entityTypes", ← entityTypes.getObjVal? "entityTypes"),
    ("tagSchemas", ← tagSchemas.getObjVal? "tagSchemas")]

/-- The kind of stream an event is of, and what tells the stream apart. Every principal's adds to
one state. -/
def streamOf (event : Json) : Except String (String × String) := do
  if let .ok id := event.getObjValAs? String "resourceId" then return ("resource", id)
  if let .ok id := (← event.getObjVal? "payload").getObjValAs? String "conversationId" then
    return ("conversation", id)
  return (if (← event.getObjValAs? String "type").startsWith "principal:" then "principal"
    else "vocabulary", "")

/-- A case of archivist/event-rule-cases.json. -/
def ruleCase (j : Json) : Except String Log := do
  let events ← j.getObjValAs? (List Json) "events"
  let some first := events.head? | throw "a case has no event"
  let (kind, id) ← streamOf first
  let to ← j.getObjVal? "comesTo"
  return {
    what := ← j.getObjValAs? _ "why", kind, id, events
    to := ← match kind with
      | "resource" => viewed <$> to.getObjVal? "view"
      | "vocabulary" => do
        vocabularySaid (← to.getObjVal? "entityTypes") (← to.getObjVal? "tagSchemas")
      | _ => if (to.getObjVal? "doesNotFit").isOk then pure .null else conversationSaid to }

/-- The streams of a knowledge base of archivist/example-cases.json. -/
def exampleCase (j : Json) : Except String (List Log) := do
  let files ← (← j.getObjValAs? (List Json) "files").filterMapM fun file => do
    let path ← file.getObjValAs? String "path"
    if !path.endsWith ".jsonl" then return none
    return some (path, ← file.getObjValAs? String "text")
  let lines := (files.mergeSort fun a b => a.1 ≤ b.1).flatMap fun (_, text) =>
    (text.splitOn "\n").filter (· ≠ "")
  let events ← lines.mapM Json.parse
  let streams ← events.mapM streamOf
  let derived ← (← j.getObjValAs? (List Json) "derived").mapM (·.getObjVal? "value")
  let holding (member : String) : Except String Json :=
    match derived.find? fun value => (value.getObjVal? member).isOk with
    | some value => pure value
    | none => throw s!"nothing derived holds {member}"
  let conversations ← j.getObjValAs? (List Json) "conversations"
  streams.eraseDups.mapM fun (kind, id) => do
    let idAt (outer inner : String) (value : Json) : Bool :=
      ((value.getObjVal? outer).toOption.bind fun held =>
        (held.getObjValAs? String inner).toOption) == some id
    let found (all : List Json) (outer inner : String) : Except String Json :=
      match all.find? (idAt outer inner) with
      | some value => pure value
      | none => throw s!"nothing says what {kind} {id} comes to"
    return {
      what := s!"the example's {kind} {id}", kind, id
      events := (events.zip streams).filterMap fun (event, stream) =>
        if stream = (kind, id) then some event else none
      to := ← match kind with
        | "resource" => viewed <$> found derived "resource" "@id"
        | "conversation" => do
          conversationSaid (← found conversations "conversation" "conversationId")
        | "principal" => holding "profiles"
        | _ => do vocabularySaid (← holding "entityTypes") (← holding "tagSchemas") }

def logs (specs : System.FilePath) : IO (List Log) := do
  let cases (file : String) : IO (List Json) := do
    IO.ofExcept ((← table specs file).getObjValAs? (List Json) "cases")
  let rules ← (← cases "event-rule-cases.json").mapM fun j => IO.ofExcept (ruleCase j)
  let examples ← (← cases "example-cases.json").mapM fun j => IO.ofExcept (exampleCase j)
  return rules ++ examples.flatten

def logDiffers (log : Log) : Option String :=
  match comesTo log with
  | .error why => some s!"{log.what}: {why}"
  | .ok here =>
    let here := (compared here).compress
    let there := (compared log.to).compress
    if here = there then none else some s!"{log.what}:\n  here  {here}\n  there {there}"

def main (arguments : List String) : IO UInt32 := do
  let [specs] := arguments
    | IO.eprintln "usage: check SPECS, where SPECS is specs/src as make generate prints it"
      return 2
  let logs ← logs specs
  let differ := logs.filterMap logDiffers
  differ.forM (IO.eprintln ·)
  if differ.isEmpty then
    let events := (logs.map (·.events.length)).sum
    IO.println s!"{events} events are the same written again, and {logs.length} logs come to what \
      they should"
    return 0
  IO.eprintln s!"{differ.length} differ"
  return 1
