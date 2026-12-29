import Xynolog.EventRules.Resource
import Xynolog.EventRules.Vocabulary
import Xynolog.EventRules.Principal
import Xynolog.EventRules.Conversation

/-! `lake exe check ../specs/src`: what Lean is given, held to the cases `make generate` prints.

- Each event is the same once it is read as its type and written again.
- The functions come to what archivist/event-rule-cases.json says of each log, and to what
  archivist/example-cases.json says of each stream of the example knowledge base.
- What is worked out from the states is too: a conversation's title and what its agents are called,
  and the example's storage-uri entries.
- Each DID of principals/kind-cases.json stands for an agent of the kind it says. -/

open Lean (Json ToJson FromJson toJson fromJson?)
open Xynolog

/-- The cases of a printed table. -/
def cases (specs : System.FilePath) (file : String) : IO (List Json) := do
  IO.ofExcept ((← IO.ofExcept (Json.parse (← IO.FS.readFile (specs / file)))).getObjValAs? _ "cases")

/-! ### What is compared -/

/-- `j` without a member that is `null`, which is how Lean writes one that is absent. -/
partial def whole : Json → Json
  | .arr items => .arr (items.map whole)
  | .obj members => Json.mkObj ((members.toList.filter fun (_, value) => !value.isNull).map
      fun (member, value) => (member, whole value))
  | j => j

/-- `j` with each agent called what `profiles` has it called. -/
partial def named (profiles : Principal.Profiles) (j : Json) : Json :=
  let called := do
    let _ ← (fromJson? j : Except String Agent).toOption
    profiles.profiles.entries.lookup (← (j.getObjValAs? String "@id").toOption)
  match called, j with
  | some profile, j => j.setObjVal! "name" profile.name
  | none, .arr items => .arr (items.map (named profiles))
  | none, .obj members =>
    Json.mkObj (members.toList.map fun (member, value) => (member, named profiles value))
  | none, j => j

def at_ (member : String) (f : Json → Json) (j : Json) : Json :=
  match j.getObjVal? member with
  | .ok value => j.setObjVal! member (f value)
  | .error _ => j

def inAnyOrder : Json → Json
  | .arr items => .arr (items.qsort fun a b => a.compress < b.compress)
  | j => j

/-- A view, whose representations are in no order that is said. -/
def viewed : Json → Json := at_ "resource" (at_ "representations" inAnyOrder)

def vocabularySaid (entityTypes tagSchemas : Json) : Except String Json :=
  return Json.mkObj [("entityTypes", ← entityTypes.getObjVal? "entityTypes"),
    ("tagSchemas", ← tagSchemas.getObjVal? "tagSchemas")]

/-- An event, which is the same written again. -/
def stored [Payloads P] (j : Json) : Except String (Stored P) := do
  let event ← fromJson? j
  let here := (whole (toJson event)).compress
  let there := (whole j).compress
  if here = there then return event
  else throw s!"an event is not the same written again:\n  here  {here}\n  there {there}"

/-- What is worked out here, and what it should be. -/
structure Held where
  what : String
  here : Except String Json
  there : Json

/-- A stream's events, and what it should come to: `null` where its last event does not fit. -/
structure Log where
  what : String
  kind : String
  id : String
  events : List Json
  to : Json

/-- What the streams of one knowledge base come to that is asked of beside a stream's own. -/
structure Known where
  resources : List (String × Resource.View)
  profiles : Principal.Profiles

def known (logs : List Log) : Except String Known := do
  let of (kind : String) := logs.filter (·.kind = kind)
  return {
    resources := ← (of "resource").mapM fun log =>
      return (log.id, Resource.resourceState log.id (← log.events.mapM stored))
    profiles := Principal.profilesState
      (← ((of "principal").flatMap (·.events)).mapM stored) }

/-- What a conversation is called: its name or, where it has none, the name of the resource that its
first turn's message is. -/
def title (known : Known) (c : Conversation.ConversationSoFar) : Except String String := do
  if let some name := c.name then return name
  let some first := c.turns.head? | throw "a conversation has no name and no turn"
  let some view := known.resources.lookup first.message.resourceId
    | throw s!"no stream is of the message {first.message.resourceId}"
  return view.resource.name

/-- A conversation and its runs, as they are answered: each run's steps are beside it. -/
def answered (known : Known) (id : String) (c : Conversation.ConversationSoFar) :
    Except String Json := do
  let runs : List ConversationRunDetail :=
    c.runs.map fun run => ⟨id, run.toConversationRun, run.steps⟩
  let conversation : Conversation :=
    ⟨c.conversationId, ← title known c, c.name, c.turns, runs.map (·.run)⟩
  return named known.profiles (Json.mkObj [("conversation", toJson conversation), ("runs", toJson runs)])

/-- The storage-uri entries there are: one for the place of each representation of a resource, and
of each of its texts. -/
def entries (known : Known) : List Json :=
  (known.resources.flatMap fun (id, v) =>
    let texts : List Representation := v.texts
    (v.resource.representations ++ texts).filterMap fun file =>
      (place file.storageUri).map fun uri =>
        Json.mkObj [("uri", uri), ("resourceId", id)]).eraseDups

/-- What a log comes to, as Protocol's schemas have it. Each is made here of every member, in order
and with none left out, so Lean refuses this where a schema has one that its state has not. -/
def comesTo (known : Known) (log : Log) : Except String Json := do
  match log.kind with
  | "resource" =>
    let v := Resource.resourceState log.id (← log.events.mapM stored)
    let some last := v.lastSequence | throw "a view is of no event"
    return viewed (toJson (⟨v.resource, v.annotations, last⟩ : ResourceView))
  | "vocabulary" =>
    let k := Vocabulary.vocabularyState (← log.events.mapM stored)
    vocabularySaid (toJson (⟨k.entityTypes⟩ : EntityTypesProjection))
      (toJson (⟨k.tagSchemas⟩ : TagSchemasProjection))
  | "principal" =>
    let k := Principal.profilesState (← log.events.mapM stored)
    return toJson (⟨k.profiles⟩ : ProfilesProjection)
  | "conversation" =>
    let events ← log.events.mapM stored
    if log.to.isNull && (Conversation.conversationState log.id events.dropLast).isNone then
      throw "an event before the last does not fit"
    match Conversation.conversationState log.id events with
    | some c => answered known log.id c
    | none => return .null
  | kind => throw s!"no function takes a {kind}'s stream"

def conversationSaid (j : Json) : Except String Json :=
  return Json.mkObj [("conversation", ← j.getObjVal? "conversation"),
    ("runs", ← j.getObjVal? "runs")]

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

/-- A knowledge base of archivist/example-cases.json: its streams, and of what is derived of them
which resources have a view, and each storage-uri entry. -/
def exampleCase (j : Json) : Except String (List Log × List Held) := do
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
  let logs ← streams.eraseDups.mapM fun (kind, id) => do
    let idAt (outer inner : String) (value : Json) : Bool :=
      ((value.getObjVal? outer).toOption.bind fun held =>
        (held.getObjValAs? String inner).toOption) == some id
    let found (all : List Json) (outer inner : String) : Except String Json :=
      match all.find? (idAt outer inner) with
      | some value => pure value
      | none => throw s!"nothing says what {kind} {id} comes to"
    return ({
      what := s!"the example's {kind} {id}", kind, id
      events := (events.zip streams).filterMap fun (event, stream) =>
        if stream = (kind, id) then some event else none
      to := ← match kind with
        | "resource" => viewed <$> found derived "resource" "@id"
        | "conversation" => do
          conversationSaid (← found conversations "conversation" "conversationId")
        | "principal" => holding "profiles"
        | _ => do vocabularySaid (← holding "entityTypes") (← holding "tagSchemas") } : Log)
  let known ← known logs
  let each (member : String) (value : Json) : Option Json := (value.getObjVal? member).toOption
  return (logs, [
    { what := "whose the example's views are"
      here := .ok (inAnyOrder (toJson (known.resources.map (·.1))))
      there := inAnyOrder (toJson ((derived.filterMap (each "resource")).filterMap (each "@id"))) },
    { what := "the example's storage-uri entries"
      here := .ok (inAnyOrder (toJson (entries known)))
      there := inAnyOrder (toJson (derived.filter fun value => (each "uri" value).isSome)) }])

/-- A case of principals/kind-cases.json: whom a DID stands for. -/
def kindCase (j : Json) : Except String Held := do
  let did ← j.getObjValAs? String "did"
  let type ← match ← j.getObjValAs? String "kind" with
    | "person" => pure "Person"
    | "software" => pure "Software"
    | kind => throw s!"no agent is of the kind {kind}"
  return {
    what := did, here := .ok (toJson (agent did))
    there := Json.mkObj [("@type", type), ("@id", did)] }

def comeTo (logs : List Log) : Except String (List Held) := do
  let known ← known logs
  return logs.map fun log => { what := log.what, here := comesTo known log, there := log.to }

def differs (held : Held) : Option String :=
  match held.here with
  | .error why => some s!"{held.what}: {why}"
  | .ok here =>
    let here := (whole here).compress
    let there := (whole held.there).compress
    if here = there then none else some s!"{held.what}:\n  here  {here}\n  there {there}"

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
