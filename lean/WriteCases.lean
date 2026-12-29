import Breaks.EventRules
import Breaks.Steward

/-! `lake exe cases ../specs/src`: whether archivist/lean-event-rule-cases.json is what Lean writes.
With `write` after it, that table is written, as OCaml.

What is written by hand, the cases and the example, leaves some ways to be wrong unnoticed. Each case
here is a log that shows one or more of those: it comes to something else where the rules are wrong
so. A log is found near one that is written: with an event more, less, or otherwise. It is then made
as short as it can be.

The cases of the Steward's rules are held to the ways those could be wrong too. They are few, and
each is written by hand. -/

open Lean (Json toJson)
open Xynolog

/-- What no log shows, and why. -/
def unseen : List (String × String) :=
  let noOrder := "a view's representations are in no order that is said"
  let noKey := "nothing asks for an absent key of a list that has a thing with none"
  let ownKey := "a text is its own key, so it takes its own place"
  let noEmptyBody := "no annotation has an empty list as its body"
  [
    ("List.keepLast with `key a = none` never so",
      "a display has a checksum, so a text of no content is never shown"),
    ("List.keepLast with `l ++ [a]` the other way round",
      "no two texts are of one content, so their order shows nowhere"),
    ("List.remove with `k = none` never so", noKey),
    ("List.change with `k = none` never so", noKey),
    ("List.hasNone with `k = none` never so", noKey),
    ("InOrder.keepFirst with `keepLast` for `keepFirst` in `List.keepFirst l a`", ownKey),
    ("ByKey.insert with `l.entries.filter (·.1 < k) ++ (k, a) :: l.entries.filter (k < ·.1)` \
      the other way round", "the members of an object are in no order"),
    ("Resource.showText with `kept ++ shown` the other way round", noOrder),
    ("Resource.changeResource, at `.yieldCreated p`, with `v.resource.representations ++ [added]` \
      the other way round", "nothing is there before a resource is made"),
    ("Resource.changeResource, at `.yieldCloned p`, with `v.resource.representations ++ [added]` \
      the other way round", "nothing is there before a resource is made"),
    ("Resource.changeResource, at `.markAdded p`, with `p.annotation.body` alone for \
      `orNone p.annotation.body`", noEmptyBody),
    ("Resource.changeResource, at `.markAdded p`, without `body := orNone p.annotation.body`",
      noEmptyBody),
    ("Resource.changeResource, at `.markEntityTagAdded p`, with `keepLast` for `keepFirst` in \
      `v.resource.entityTypes.keepFirst p.entityType`", ownKey),
    ("Resource.resourceState with another `annotations.updatedAt` than `\"\"`",
      "a stream has an event, and each says when it was"),
    ("Vocabulary.changeVocabulary, at `.frameEntityTypeAdded p`, with `keepLast` for `keepFirst` in \
      `k.entityTypes.keepFirst p.entityType`", ownKey),
    ("List.takes with `l ++ m` the other way round", "whether two keys are alike has no order")]

def said : Except String Json → String
  | .ok j => (whole j).compress
  | .error why => "error: " ++ why

/-! ### What is written -/

structure Written where
  ruled : List Json
  examples : List Json
  kinds : List Json

/-- What each is, what it comes to where the rules are broken so, and what it should. -/
def Written.held [Broken] (w : Written) : Except String (List Held) := do
  let ruled ← comeTo (← w.ruled.mapM ruleCase)
  let examples ← w.examples.mapM fun j => do
    let (logs, held) ← exampleCase j
    return (← comeTo logs) ++ held
  return ruled ++ examples.flatten ++ (← w.kinds.mapM kindCase)

def Written.logs (w : Written) : Except String (List Log × List Log) :=
  let _ : Broken := ⟨0⟩
  return (← w.ruled.mapM ruleCase, (← w.examples.mapM exampleCase).flatMap (·.1))

/-! ### Logs near one that is written -/

def without (member : String) : Json → Json
  | .obj members => .obj (members.erase member)
  | j => j

/-- `j` with less in it: without one member, or one thing of a list, wherever that is. A list keeps
one, for no type says which may have none. -/
partial def lessOf : Json → List Json
  | j@(.obj members) => members.toList.flatMap fun (member, value) =>
      without member j :: (lessOf value).map (j.setObjVal! member)
  | .arr items =>
      let items := items.toList
      items.zipIdx.flatMap fun (item, i) =>
        (if items.length > 1 then [.arr (items.eraseIdx i).toArray] else []) ++
          (lessOf item).map fun less => .arr (items.set i less).toArray
  | _ => []

/-- `text`, where it is a DID or a place, with one of its parts twice, and a place as another
scheme's. -/
def respelled (text : String) : List String :=
  let twice (by_ : String) (parts : List String) :=
    parts.zipIdx.map fun (part, i) => by_.intercalate (parts.insertIdx i part)
  if text.startsWith "did:" then twice ":" (text.splitOn ":")
  else if text.startsWith "file://" then ["https://" ++ (text.drop 7).toString]
  else []

/-- `j` with a member, or a thing of a list, otherwise: as one of `others` has it, or respelled. -/
partial def otherwise (others : List Json) : Json → List Json
  | j@(.obj members) =>
      (others.flatMap fun
        | .obj theirs => theirs.toList.filterMap fun (member, value) =>
            if members.get? member == some value then none else some (j.setObjVal! member value)
        | _ => []) ++
      members.toList.flatMap fun (member, value) =>
        (otherwise (others.filterMap (·.getObjVal? member |>.toOption)) value).map
          (j.setObjVal! member)
  | .arr items =>
      let items := items.toList
      let theirs := (others.flatMap fun | .arr items => items.toList | _ => []).eraseDups
      items.zipIdx.flatMap fun (item, i) =>
        (theirs ++ otherwise theirs item).map fun other => .arr (items.set i other).toArray
  | .str text => (respelled text).map .str
  | _ => []

/-- An event without what its place in a stream gives it. -/
def act (event : Json) : Json :=
  at_ "payload" (without "conversationId") <|
    ["id", "timestamp", "metadata", "resourceId", "version"].foldl (fun j m => without m j) event

def typeOf (event : Json) : Option String := (event.getObjValAs? String "type").toOption

/-- Whether the event makes a resource, as the first of a resource's stream does and no other. -/
def makes (event : Json) : Bool :=
  [some "yield:created", some "yield:cloned"].contains (typeOf event)

/-- The events of `log`, otherwise in one place. `known` has what is done in each kind of stream. -/
def near (known : String → List Json) (log : Log) : List (List Json) :=
  let acts := log.events.map act
  let known := known log.kind
  let changed := acts.zipIdx.flatMap fun (act, i) =>
    let alike := known.filter fun other => typeOf other == typeOf act
    acts.eraseIdx i :: (lessOf act ++ otherwise alike act).map (acts.set i ·)
  let more := (List.range (acts.length + 1)).flatMap fun i => known.map (acts.insertIdx i ·)
  (changed ++ more).filter fun acts => !acts.isEmpty && !acts.tail.any makes

/-- `log`, with `acts` for its events, each with what its place gives it. -/
def Xynolog.Log.of (moments : List Json) (log : Log) (acts : List Json) : Log :=
  { log with
    to := .null
    events := (acts.zip moments).zipIdx.map fun ((act, moment), i) =>
      let event := ((((act.setObjVal! "id" "").setObjVal! "timestamp" moment).setObjVal!
        "version" 1).setObjVal! "metadata" (Json.mkObj [("sequenceNumber", toJson (i + 1))]))
      if log.kind = "resource" then event.setObjVal! "resourceId" log.id
      else if log.kind = "conversation" then
        match event.getObjVal? "payload" with
        | .ok payload@(.obj _) =>
          event.setObjVal! "payload" (payload.setObjVal! "conversationId" log.id)
        | _ => event
      else event }

/-! ### What a log shows -/

/-- What is known beside a log, where the rules are broken in one place. -/
abbrev Beside := List (Nat × Known)

/-- What `log` comes to with each of `places` broken, where that is something else than it should. -/
def shown (beside : Beside) (places : List Nat) (log : Log) : Except String (List Nat) := do
  let events ← log.read
  let come (place : Nat) : State := @state ⟨place⟩ log.id events
  let said (place : Nat) (state : State) : String := said do
    let _ : Broken := ⟨place⟩
    let some there := beside.lookup place | throw "nothing is known"
    let own ← if log.kind = "resource" then (·.resources) <$> known [log] else pure []
    answer { there with resources := own ++ there.resources } log.id state
  if !@fitsButLast ⟨0⟩ log.id events then throw "an event before the last does not fit"
  let right := come 0
  let saidRight := said 0 right
  if saidRight.startsWith "error" then throw saidRight
  return places.filter fun place =>
    let wrong := come place
    wrong != right && said place wrong != saidRight

/-- Which of `places` the log shows, broken so. None where it is no log. -/
def shows (beside : Beside) (places : List Nat) (log : Log) : List Nat :=
  (shown beside places log).toOption.getD []

/-- `log`, as short as it can be while it is still `so`. -/
partial def shortest (of_ : Log → List Json → Log) (so : Log → Bool) (log : Log) : Log :=
  let acts := log.events.map act
  let less := (acts.zipIdx.reverse.filter fun (act, i) => i > 0 || !makes act).map (acts.eraseIdx ·.2)
    ++ acts.zipIdx.flatMap fun (act, i) => (lessOf act).map (acts.set i ·)
  match (less.filter (!·.isEmpty)).findSome? fun acts =>
      let log := of_ log acts
      if so log then some log else none with
  | some log => shortest of_ so log
  | none => log

/-- A log for each of `places` that one near `logs` shows, and near those found so. -/
partial def find (near : Log → List Log) (shows : List Nat → Log → List Nat)
    (shorter : (Log → Bool) → Log → Log) (places : List Nat) (logs : List Log) : List Log :=
  let (left, found) := logs.foldl (init := (places, [])) fun so_ log =>
    if so_.1.isEmpty then so_ else (near log).foldl (init := so_) fun (left, found) log =>
      if left.isEmpty then (left, found) else
      let shown := shows left log
      (left.filter (!shown.contains ·),
        found ++ shown.map fun place => shorter (fun log => (shows [place] log) == [place]) log)
  if left.isEmpty || found.isEmpty then found else found ++ find near shows shorter left found

/-- As few of `logs` as show what they all do, each with which places it is there for. -/
partial def fewest (shows : List Nat → Log → List Nat) (places : List Nat) (logs : List Log) :
    List (Log × List Nat) :=
  let best := logs.foldl (init := none) fun (best : Option (Log × List Nat)) log =>
    let shown := shows places log
    if shown.length > (best.map (·.2.length)).getD 0 then some (log, shown) else best
  match best with
  | none => []
  | some (log, shown) => (log, shown) :: fewest shows (places.filter (!shown.contains ·)) logs

/-! ### The table -/

/-- `n` in `width` digits. -/
def digits (width n : Nat) : String :=
  let digits := toString n
  "".pushn '0' (width - digits.length) ++ digits

/-- The log `number` of the table, in a stream of its own, and what it comes to. -/
def row (beside : Beside) (moments : List Json) (number : Nat) (log : Log) (shown : List Way) :
    Except String Json := do
  let log := { log with id := s!"by-lean-{number}" }.of moments (log.events.map act)
  let log := { log with
    events := log.events.zipIdx.map fun (event, i) =>
      event.setObjVal! "id" s!"00000000-0000-4000-9000-{digits 12 (number * 1000 + i + 1)}" }
  let some known := beside.lookup 0 | throw "nothing is known"
  let to ← @comesTo ⟨0⟩ known log
  let only (member : String) := do pure (Json.mkObj [(member, ← to.getObjVal? member)])
  let comesTo ← match log.kind with
    | "resource" => pure (Json.mkObj [("view", to)])
    | "vocabulary" => do
      pure (Json.mkObj [("entityTypes", ← only "entityTypes"), ("tagSchemas", ← only "tagSchemas")])
    | _ => pure (if to.isNull then Json.mkObj [("doesNotFit", true)] else to)
  return whole (Json.mkObj [
    ("why", "something else comes of " ++ ", or of ".intercalate (shown.map Way.text)),
    ("axioms", toJson (shown.map (·.of_)).eraseDups),
    ("events", toJson log.events),
    ("comesTo", comesTo)])

partial def ocaml : Json → String
  | .null => "`Null"
  | .bool b => s!"`Bool {b}"
  | .num n => s!"`Int ({n})"
  | .str s => "`String " ++ (Json.str s).compress
  | .arr items => "`List [" ++ "; ".intercalate (items.toList.map ocaml) ++ "]"
  | .obj members => "`Assoc [" ++ "; ".intercalate (members.toList.map fun (member, value) =>
      "(" ++ (Json.str member).compress ++ ", " ++ ocaml value ++ ")") ++ "]"

/-- The table, as OCaml's definitions have it. -/
def module (rows : List Json) : Except String String := do
  let rows ← rows.mapM fun row => do
    let to ← row.getObjVal? "comesTo"
    let comesTo ← if let .ok view := to.getObjVal? "view" then pure s!"View \{ view = {ocaml view} }"
      else if let .ok conversation := to.getObjVal? "conversation" then do
        let runs ← to.getObjValAs? (List Json) "runs"
        pure s!"Conversation \{ conversation = {ocaml conversation}; \
          runs = [{"; ".intercalate (runs.map ocaml)}] }"
      else if let .ok entityTypes := to.getObjVal? "entityTypes" then do
        pure s!"Vocabulary \{ entity_types = {ocaml entityTypes}; \
          tag_schemas = {ocaml (← to.getObjVal? "tagSchemas")} }"
      else pure "Misfit"
    let quoted (text : String) := (Json.str text).compress
    return s!"\{ why = {quoted (← row.getObjValAs? String "why")};
      axioms = [{"; ".intercalate ((← row.getObjValAs? (List String) "axioms").map quoted)}];
      events = [{"; ".intercalate ((← row.getObjValAs? (List Json) "events").map ocaml)}];
      comes_to = {comesTo} }"
  return s!"(* Lean writes this (lean/WriteCases.lean), and nobody else does. *)

open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Archivist_lean_event_rule_cases

let v =
  Author.table \"archivist\" \"lean-event-rule-cases\" ~stamp
    \{ comment = \"More of what archivist/event-rule-cases.json has, which Lean writes of the event \
rules (ARCHIVIST.md § What each event changes). Each case is here for a way to be wrong that no case \
by hand notices, and `why` says which. `axioms` names what of Lean's would be wrong.\";
      cases = [{";\n".intercalate rows}] }
"

def main (arguments : List String) : IO UInt32 := do
  let (specs, write) ← match arguments with
    | [specs] => pure (specs, false)
    | [specs, "write"] => pure (specs, true)
    | _ =>
      IO.eprintln "usage: cases SPECS [write], where SPECS is specs/src as make generate prints it"
      return 2
  let w : Written := {
    ruled := ← cases specs "archivist/event-rule-cases.json"
    examples := ← cases specs "archivist/example-cases.json"
    kinds := ← cases specs "principals/kind-cases.json" }
  let differ := (← IO.ofExcept (@Written.held ⟨0⟩ w)).filterMap differs
  if !differ.isEmpty then
    differ.forM (IO.eprintln ·)
    IO.eprintln s!"{differ.length} differ, so nothing is written: see lake exe check"
    return 1
  let come (place : Nat) := said ((@Written.held ⟨place⟩ w).map fun held =>
    toJson (held.map (said ·.here)))
  let right := come 0
  let numbered := ways.zipIdx 1
  let unnoticed := numbered.filter fun (_, place) => come place == right
  let stale := unseen.filter fun (text, _) => !unnoticed.any (·.1.text = text)
  let open_ := (unnoticed.filter fun (way, _) => !unseen.any (·.1 = way.text)).map (·.2)
  let (ruled, examples) ← IO.ofExcept w.logs
  let logs := (ruled ++ examples).filter (·.kind ≠ "principal")
  let moments := (logs.map (·.events.filterMap (·.getObjVal? "timestamp" |>.toOption))).foldl
    (init := []) fun longest moments => if longest.length < moments.length then moments else longest
  let done := (logs.map (·.kind)).eraseDups.map fun kind =>
    (kind, ((logs.filter (·.kind = kind)).flatMap (·.events.map act)).eraseDups)
  let near (log : Log) := (near (fun kind => (done.lookup kind).getD []) log).map (log.of moments)
  let beside ← IO.ofExcept ((0 :: open_).mapM fun place => return (place, ← @known ⟨place⟩ ruled))
  let shows := shows beside
  let shorter := shortest (·.of moments)
  let found := find near shows shorter open_ logs
  let left (found : List Log) := found.foldl (init := open_) fun left log =>
    left.filter (!(shows left log).contains ·)
  let found := found ++ find (fun log => (near log).flatMap near) shows shorter (left found)
    (logs.filter (·.events.length = 1))
  let named (places : List Nat) := numbered.filterMap fun (way, place) =>
    if places.contains place then some way else none
  let rows ← IO.ofExcept (((fewest shows open_ found).zipIdx 1).mapM fun ((log, shown), number) =>
    row beside moments number log (named shown))
  if write then
    IO.print (← IO.ofExcept (module rows))
    return 0
  let mut refused := false
  for way in named (left found) do
    refused := true
    IO.eprintln s!"{way.text}: no case notices, and Lean finds no log that shows it. Write a case \
      that does, or say in `unseen` why no log can"
  for (text, _) in stale do
    refused := true
    IO.eprintln s!"{text}: `unseen` says that no log shows it, and a case does, or there is no such way"
  if (← cases specs "archivist/lean-event-rule-cases.json").map Json.compress ≠
      rows.map Json.compress then
    refused := true
    IO.eprintln "archivist/lean-event-rule-cases.json is not what Lean writes: see lean/README.md"
  let read (file : String) : IO Json := do
    IO.ofExcept (Json.parse (← IO.FS.readFile (System.FilePath.mk specs / file)))
  let (stewards, missed) ← IO.ofExcept (Steward.unnoticed (← read "steward/rules.json")
    (← read "steward/rule-cases.json") (← read "media-types/registry.json")
    (← read "media-types/cases.json"))
  for text in missed do
    if !Steward.unseen.any (·.1 = text) then
      refused := true
      IO.eprintln s!"{text}: no case of steward/rule-cases.json notices. Write one that does, or \
        say in `unseen` of lean/Breaks/Steward.lean why no record can"
  for (text, _) in Steward.unseen do
    if !missed.contains text then
      refused := true
      IO.eprintln s!"{text}: lean/Breaks/Steward.lean says that no record shows it, and a case \
        does, or there is no such way"
  if refused then return 1
  IO.println s!"Of {ways.length} ways to be wrong in one place, {unseen.length} are such that no log \
    shows them; the cases by hand notice {ways.length - unnoticed.length}, and the {rows.length} that \
    Lean writes the other {open_.length}"
  IO.println s!"Of {stewards} ways for the Steward's rules and their words to be wrong, {missed.length} are such that no \
    record shows them; the cases notice the others"
  return 0
