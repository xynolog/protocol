import Xynolog.Members
import Xynolog.EventRules.Resource
import Xynolog.EventRules.Vocabulary
import Xynolog.EventRules.Principal
import Xynolog.EventRules.Conversation

/-! `lake exe check ../specs/src`: what Lean is given by hand, held to what `make generate` prints.

- Each structure has the members its schema has, and each may be absent where the schema says so.
- The functions come to what archivist/event-rule-cases.json says of each log, and to what
  archivist/example-cases.json says of each stream of the example knowledge base. -/

open Lean (Json ToJson FromJson toJson fromJson?)
open Xynolog

/-! ### The types -/

def structures : List (String × List (String × Bool)) := members_of% [
  Agent, EventMetadata, Representation, Annotation, ResourceDescriptor, ResourceAnnotations,
  GeneratedFrom,
  ResourceCreatedPayload, ResourceClonedPayload, ResourceUpdatedPayload, ResourceMovedPayload,
  RepresentationAddedPayload, RepresentationRemovedPayload, AnnotationAddedPayload,
  AnnotationRemovedPayload, AnnotationBodyUpdatedPayload, EntityTagChangedPayload, TagSchema,
  EntityTypeAddedPayload, TagSchemaAddedPayload, Profile, PrincipalProfiledPayload,
  ConversationTurn, ToolCall, ToolCallResult, ToolCallMade, ToolCallsMade, TurnAddedPayload,
  ConversationNamedPayload, RunStartedPayload, ToolsCalledPayload, ToolReturnedPayload,
  RunEndedPayload, Resource.View, Vocabulary.Vocabulary, Principal.Profiles,
  Conversation.ConversationSoFar, Conversation.Run]

/-- Where a state says otherwise than its schema whether a member may be absent: a resource's list
of entity types is always there, and before its first event a resource has no last one. -/
def saidOtherwise : List (String × String) :=
  [("ResourceDescriptor", "entityTypes"), ("View", "lastSequence")]

abbrev Members := List (String × Bool)

def Members.sorted (m : Members) : Members := m.mergeSort fun a b => a.1 ≤ b.1

/-- A schema's members, those of what it is all of among them, and whether each may be absent. -/
partial def membersOf (specs : System.FilePath) (schema : Json) : IO Members := do
  let required := (schema.getObjValAs? (List String) "required").toOption.getD []
  let own : List String := match schema.getObjVal? "properties" with
    | .ok (.obj properties) => properties.keys
    | _ => []
  let mut all : Members := own.map fun member => (member, !required.contains member)
  for part in ((schema.getObjValAs? (List Json) "allOf").toOption.getD []) do
    let part ← match part.getObjValAs? String "$ref" with
      | .ok ref => read specs ((ref.splitOn "/").getLast!)
      | .error _ => pure part
    all := all ++ (← membersOf specs part)
  return all.map fun (member, absent) => (member, absent && !required.contains member)
where
  read (specs : System.FilePath) (file : String) : IO Json := do
    IO.ofExcept (Json.parse (← IO.FS.readFile (specs / "components" / "schemas" / file)))

/-- What `name` is by Protocol: a schema, or what archivist/event-rules.json makes of some. -/
def said (specs : System.FilePath) (types : List Json) (name : String) : IO Members := do
  let schemaOf (schema : String) := do membersOf specs (← membersOf.read specs s!"{schema}.json")
  match types.find? fun type => (type.getObjValAs? String "name").toOption == some name with
  | none => match name with
    | "Agent" => schemaOf "AgentPerson"
    | "GeneratedFrom" =>
      let created ← membersOf.read specs "ResourceCreatedPayload.json"
      let properties ← IO.ofExcept (created.getObjVal? "properties")
      membersOf specs (← IO.ofExcept (properties.getObjVal? "generatedFrom"))
    | _ => schemaOf name
  | some type =>
    let schemas ← IO.ofExcept (type.getObjValAs? (List String) "is")
    let without := (type.getObjValAs? (List String) "without").toOption.getD []
    let holds := ((type.getObjValAs? (List Json) "holds").toOption.getD []).filterMap
      fun held => (held.getObjValAs? String "member").toOption
    let own := (← schemas.mapM schemaOf).flatten.filter fun (member, _) =>
      !(without ++ holds).contains member
    return own ++ holds.map (·, false)

/-- A printed table of the Archivist's. -/
def table (specs : System.FilePath) (file : String) : IO Json := do
  IO.ofExcept (Json.parse (← IO.FS.readFile (specs / "archivist" / file)))

def typesDiffer (specs : System.FilePath) : IO (List String) := do
  let rules ← table specs "event-rules.json"
  let types ← IO.ofExcept (rules.getObjValAs? (List Json) "types")
  let differ ← structures.mapM fun (name, members) => do
    let expected := (← said specs types name).map fun (member, absent) =>
      (member, if saidOtherwise.contains (name, member) then !absent else absent)
    let here := Members.sorted members
    let there := Members.sorted expected
    return if here = there then none
      else some s!"{name} has other members than its schema:\n  here  {here}\n  there {there}"
  return differ.filterMap id

/-! ### The cases -/

/-- `j` as it is compared: without a member that is `null`, which is how Lean writes an absent one,
and without what an agent is called, which no event says. -/
partial def compared : Json → Json
  | .arr items => .arr (items.map compared)
  | .obj members =>
    let agent := members["@type"]? == some "Person" || members["@type"]? == some "Software"
    Json.mkObj ((members.toList.filter fun (member, value) =>
      !value.isNull && !(agent && member == "name")).map fun (member, value) =>
        (member, compared value))
  | j => j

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

def stored (read : String → Json → Except String P) (j : Json) : Except String (Stored P) := do
  return {
    timestamp := ← j.getObjValAs? _ "timestamp"
    userId := ← j.getObjValAs? _ "userId"
    instrument := (j.getObjValAs? _ "instrument").toOption
    metadata := ← j.getObjValAs? _ "metadata"
    payload := ← read (← j.getObjValAs? _ "type") (← j.getObjVal? "payload") }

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
      (← log.events.mapM (stored Resource.Payload.read))))
  | "vocabulary" =>
    return toJson (Vocabulary.vocabularyState
      (← log.events.mapM (stored Vocabulary.Payload.read)))
  | "principal" =>
    return toJson (Principal.profilesState (← log.events.mapM (stored Principal.Payload.read)))
  | "conversation" =>
    let events ← log.events.mapM (stored Conversation.Payload.read)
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
  let differ := (← typesDiffer specs) ++ logs.filterMap logDiffers
  differ.forM (IO.eprintln ·)
  if differ.isEmpty then
    IO.println s!"{structures.length} types have their schemas' members, and {logs.length} logs \
      come to what they should"
    return 0
  IO.eprintln s!"{differ.length} differ"
  return 1
