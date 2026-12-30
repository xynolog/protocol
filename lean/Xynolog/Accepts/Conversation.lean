import Printed.Commands
import Xynolog.EventRules.Conversation
import Xynolog.EventRules.Resource
import Xynolog.Transport

/-! Which commands about a conversation the Archivist records, and which it refuses. -/

namespace Xynolog.Conversation

/-- What the record has: `log`, the events of the conversation; `conversation`, what those come to;
and `resource`, the state of each resource by its id. -/
structure Record where
  log : List Event
  conversation : ConversationSoFar
  resource : String → Option Resource.View

/-- An event to record: whose it is, what it was done with and what it says. Its id, its time and
its number are the record's to give. -/
structure Recorded where
  userId : String
  instrument : Option (List Instrument) := none
  payload : Payload

/-- `Or a`: `a`, or the refusal of what is asked. -/
abbrev Or := Except Refusal

/-- `need b why`: Where `b` is not so, the command is refused, and `why` is the refusal. Nothing
after it is looked at. -/
def need (b : Bool) (why : Refusal) : Or Unit := if b then .ok () else .error why

/-- `needBegun c`: The conversation needs to have a turn: `.conversationNotFound`. -/
def needBegun (c : ConversationSoFar) : Or Unit := need (c.turns ≠ []) .conversationNotFound

/-- `needTurn c t`: The conversation needs to have the turn `t`: `.turnNotFound t`. Nothing is
needed where `t` is absent. -/
def needTurn (c : ConversationSoFar) : Option String → Or Unit
  | none => .ok ()
  | some t => need (c.turns.has t) (.turnNotFound t)

/-- `needRun c r`: The run `r` of the conversation, which needs to have it: `.runNotFound r`. -/
def needRun (c : ConversationSoFar) (r : String) : Or Run :=
  match c.runs.find? (·.runId = r) with
  | none => .error (.runNotFound r)
  | some run => .ok run

/-- `needOpen run`: The run needs to be open: `.runOver run.runId`. -/
def needOpen (run : Run) : Or Unit := need (run.state = .«open») (.runOver run.runId)

/-- `wayBack c t`: The ids of the turns on the way back from the turn `t`: its own, that of the turn
it comes after, and so on to where the conversation began. None, where `t` is absent. -/
def wayBack (c : ConversationSoFar) (t : Option String) : List String :=
  (c.turns.foldr (init := (t, [])) fun turn (next, passed) =>
    if some turn.turnId = next then (turn.priorTurnId, turn.turnId :: passed)
    else (next, passed)).2

/-- `needShown c t a`: The turn `t` needs to be on the way back from the turn `a`: `.shownElsewhere t
a`. Nothing is needed where `t` is absent. -/
def needShown (c : ConversationSoFar) (t : Option String) (a : String) : Or Unit :=
  match t with
  | none => .ok ()
  | some t => need (t ∈ wayBack c a) (.shownElsewhere (turnId := t) (answersTurnId := a))

/-- `r.needContent id why`: The resource `id`, at the checksum of its display. Where it is not there,
or has none, the command is refused, and `why` is the refusal. -/
def Record.needContent (r : Record) (id : String) (why : Refusal) : Or ResourceAtChecksum :=
  match (r.resource id).bind (·.resource.representations.find? (·.rel = some .display)) with
  | none => .error why
  | some display => .ok { resourceId := id, contentChecksum := display.checksum }

/-- `r.madeAs id`: What the resource `id` was made as. Absent where it is not there, or was made as
nothing. -/
def Record.madeAs (r : Record) (id : String) : Option MadeAs :=
  (r.resource id).bind (·.resource.madeAs)

/-- `l.again`: The first text in `l` that is there once already, before it. Absent where each is there
once. -/
def _root_.List.again (l : List String) (before : List String := []) : Option String :=
  match l with
  | [] => none
  | a :: l => if a ∈ before then some a else l.again (a :: before)

/-- `calls.byValue`: The calls, with each number in their arguments written in one way, so that `5`
and `5.0` are the same. -/
def _root_.List.byValue (calls : List ToolCall) : List ToolCall :=
  calls.map fun call => { call with arguments := call.arguments.byValue }

/-! ARCHIVIST.md shows what follows, as it is here. -/

def Command.says (q : Command) (p : Payload) : Bool :=
  match q, p with
  | .yieldAddTurn q, .yieldTurnAdded p =>
    q.turnId = p.turnId ∧ q.priorTurnId = p.priorTurnId ∧
    q.resourceId = p.message.resourceId ∧ q.runId = p.runId
  | .conversationStartRun q, .conversationRunStarted p =>
    q.runId = p.runId ∧ q.answersTurnId = p.answersTurnId ∧
    q.givenResourceIds = p.given.map (·.resourceId) ∧
    q.shownFromTurnId = p.shownFromTurnId ∧ q.callsShownFromTurnId = p.callsShownFromTurnId
  | .conversationCallTools q, .conversationToolsCalled p =>
    q.runId = p.runId ∧ q.said = p.said ∧ q.calls.byValue = p.calls.byValue
  | .conversationReturnTool q, .conversationToolReturned p =>
    q.runId = p.runId ∧ q.callId = p.callId ∧ q.outcome = p.outcome ∧ q.told = p.told
  | .conversationEndRun q, .conversationRunEnded p =>
    q.runId = p.runId ∧ q.outcome = p.outcome ∧ q.reason = p.reason
  | _, _ => false

/-! ARCHIVIST.md shows what follows, as it is here. -/

def addTurn (r : Record) (q : YieldAddTurnCommand) : Or (List Payload) := do
  let c := r.conversation
  need (c.turns.hasNone q.turnId) (.idTaken (kind := "turn") (id := q.turnId))
  let message ← r.needContent q.resourceId .messageNotFound
  needTurn c q.priorTurnId
  if let some id := q.runId then
    let run ← needRun c id
    needOpen run
    need (run.answersTurnId ∈ wayBack c q.priorTurnId)
      (.answerElsewhere (turnId := run.answersTurnId) (runId := id))
  return [.yieldTurnAdded {
    conversationId := q.conversationId
    turnId := q.turnId
    priorTurnId := q.priorTurnId
    message := message
    runId := q.runId }]

/-! ARCHIVIST.md shows what follows, as it is here. -/

def nameConversation (r : Record) (q : MarkNameConversationCommand) : Or (List Payload) := do
  let c := r.conversation
  needBegun c
  if c.name = some q.name then return []
  return [.markConversationNamed {
    conversationId := q.conversationId
    name := q.name }]

/-! ARCHIVIST.md shows what follows, as it is here. -/

def startRun (r : Record) (q : ConversationStartRunCommand) : Or (List Payload) := do
  let c := r.conversation
  needBegun c
  need (c.runs.hasNone q.runId) (.idTaken (kind := "run") (id := q.runId))
  needTurn c q.answersTurnId
  needTurn c q.shownFromTurnId
  needTurn c q.callsShownFromTurnId
  needShown c q.shownFromTurnId q.answersTurnId
  needShown c q.callsShownFromTurnId q.answersTurnId
  let texts ← q.givenResourceIds.mapM fun id => do
    need (r.madeAs id = some .instructions ∨ r.madeAs id = some .toolDefinitions) (.notAGivenText id)
    r.needContent id (.notAGivenText id)
  return [.conversationRunStarted {
    conversationId := q.conversationId
    runId := q.runId
    answersTurnId := q.answersTurnId
    given := texts
    shownFromTurnId := q.shownFromTurnId
    callsShownFromTurnId := q.callsShownFromTurnId }]

/-! ARCHIVIST.md shows what follows, as it is here. -/

def callTools (r : Record) (q : ConversationCallToolsCommand) : Or (List Payload) := do
  let c := r.conversation
  needBegun c
  let run ← needRun c q.runId
  let made := run.steps.flatMap (·.calls)
  if let some id := (made.map (·.callId) ++ q.calls.map (·.callId)).again then
    throw (.idTaken (kind := "call") (id := id))
  needOpen run
  return [.conversationToolsCalled {
    conversationId := q.conversationId
    runId := q.runId
    said := q.said
    calls := q.calls }]

/-! ARCHIVIST.md shows what follows, as it is here. -/

def returnTool (r : Record) (q : ConversationReturnToolCommand) : Or (List Payload) := do
  let c := r.conversation
  needBegun c
  let run ← needRun c q.runId
  let made := run.steps.flatMap (·.calls)
  need (made.hasNone q.callId ∨ made.has q.callId fun call => call.result = none)
    (.idTaken (kind := "call") (id := q.callId))
  needOpen run
  need (made.has q.callId) (.callNotFound (callId := q.callId) (runId := q.runId))
  return [.conversationToolReturned {
    conversationId := q.conversationId
    runId := q.runId
    callId := q.callId
    outcome := q.outcome
    told := q.told }]

/-! ARCHIVIST.md shows what follows, as it is here. -/

def endRun (r : Record) (q : ConversationEndRunCommand) : Or (List Payload) := do
  let c := r.conversation
  needBegun c
  let run ← needRun c q.runId
  needOpen run
  return [.conversationRunEnded {
    conversationId := q.conversationId
    runId := q.runId
    outcome := q.outcome
    reason := q.reason }]

/-! ARCHIVIST.md shows what follows, as it is here. -/

def accept (r : Record) (asked : Asked Command) : Or (List Recorded) := do
  if r.log.any fun e => e.userId = asked.sender ∧ asked.ask.says e.payload then return []
  let payloads ← match asked.ask with
    | .yieldAddTurn q => addTurn r q
    | .markNameConversation q => nameConversation r q
    | .conversationStartRun q => startRun r q
    | .conversationCallTools q => callTools r q
    | .conversationReturnTool q => returnTool r q
    | .conversationEndRun q => endRun r q
  return payloads.map fun payload => {
    userId := asked.sender
    instrument := asked.ask.instrument
    payload }

end Xynolog.Conversation
