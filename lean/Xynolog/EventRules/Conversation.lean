import Xynolog.Lists
import Xynolog.Words

/-! What each event of a conversation's stream changes, and which events fit. -/

namespace Xynolog.Conversation
open Lean (Json ToJson FromJson toJson fromJson?)

/-- `ConversationRun`, with `steps`. -/
structure Run where
  runId : String
  answersTurnId : String
  given : Raw
  shownFromTurnId : String
  callsShownFromTurnId : Option String := none
  «by» : Agent
  instrument : Option Raw := none
  started : String
  state : ConversationRunState
  ended : Option String := none
  reason : Option String := none
  steps : List ToolCallsMade
  deriving DecidableEq, ToJson

instance : Keyed ConversationTurn String := ⟨some ∘ (·.turnId)⟩
instance : Keyed Run String := ⟨some ∘ (·.runId)⟩
instance : Keyed ToolCallMade String := ⟨some ∘ (·.callId)⟩

/-- `Conversation` without `title`, with `runs`. -/
structure ConversationSoFar where
  conversationId : String
  name : Option String := none
  turns : List ConversationTurn
  runs : List Run
  deriving DecidableEq, ToJson

/-- What an event of the stream carries, by its type. -/
inductive Payload where
  | yieldTurnAdded (p : TurnAddedPayload)
  | markConversationNamed (p : ConversationNamedPayload)
  | conversationRunStarted (p : RunStartedPayload)
  | conversationToolsCalled (p : ToolsCalledPayload)
  | conversationToolReturned (p : ToolReturnedPayload)
  | conversationRunEnded (p : RunEndedPayload)

def Payload.read : String → Json → Except String Payload
  | "yield:turn-added", j => .yieldTurnAdded <$> fromJson? j
  | "mark:conversation-named", j => .markConversationNamed <$> fromJson? j
  | "conversation:run-started", j => .conversationRunStarted <$> fromJson? j
  | "conversation:tools-called", j => .conversationToolsCalled <$> fromJson? j
  | "conversation:tool-returned", j => .conversationToolReturned <$> fromJson? j
  | "conversation:run-ended", j => .conversationRunEnded <$> fromJson? j
  | type, _ => throw s!"no rule for {type}"

abbrev Event := Stored Payload

/-- How a run ends is one of its states. -/
instance : Coe RunEnd ConversationRunState := ⟨fun | .failed => .failed | .stopped => .stopped⟩

/-- A call as it is sent is one with no result yet. -/
instance : Coe (List ToolCall) (List ToolCallMade) :=
  ⟨fun calls => calls.map fun call =>
    { callId := call.callId, tool := call.tool, arguments := call.arguments }⟩

/-- No two calls have one key, of those in `l` and those in `m` together. -/
def _root_.List.takes (l m : List ToolCallMade) : Bool := ((l ++ m).map key).Nodup

/-! The compiler refuses this file where what follows is not as it prints it. -/

def changeConversation (c : ConversationSoFar) (e : Event) : Option ConversationSoFar :=
  match e.payload with
  | .yieldTurnAdded p => do
    guard (c.turns.hasNone p.turnId)
    guard (c.turns.has p.priorTurnId)
    guard (c.runs.has p.runId fun run => run.state = .«open»)
    let added : ConversationTurn := {
      turnId := p.turnId
      priorTurnId := p.priorTurnId
      message := p.message
      runId := p.runId
      «by» := agent e.userId
      instrument := e.instrument
      added := e.timestamp }
    some { c with
      turns := c.turns ++ [added]
      runs := c.runs.change p.runId fun run =>
        { run with
          state := .answered
          ended := e.timestamp } }
  | .markConversationNamed p => some { c with name := p.name }
  | .conversationRunStarted p => do
    guard (c.runs.hasNone p.runId)
    guard (c.turns.has p.answersTurnId)
    let added : Run := {
      runId := p.runId
      answersTurnId := p.answersTurnId
      given := p.given
      shownFromTurnId := p.shownFromTurnId
      callsShownFromTurnId := p.callsShownFromTurnId
      «by» := agent e.userId
      instrument := e.instrument
      started := e.timestamp
      state := .«open»
      steps := [] }
    some { c with runs := c.runs ++ [added] }
  | .conversationToolsCalled p => do
    guard (c.runs.has p.runId fun run => run.state = .«open»)
    guard (c.runs.has p.runId fun run => (run.steps.flatMap (·.calls)).takes p.calls)
    let added : ToolCallsMade := {
      said := p.said
      calls := p.calls
      «by» := agent e.userId
      instrument := e.instrument
      called := e.timestamp }
    some { c with
      runs := c.runs.change p.runId fun run => { run with steps := run.steps ++ [added] } }
  | .conversationToolReturned p => do
    guard (c.runs.has p.runId fun run => run.state = .«open»)
    guard (c.runs.has p.runId fun run => run.steps.any fun step =>
      step.calls.has p.callId fun call => call.result = none)
    let added : ToolCallResult := {
      outcome := p.outcome
      told := p.told
      «by» := agent e.userId
      instrument := e.instrument
      returned := e.timestamp }
    some { c with
      runs := c.runs.change p.runId fun run =>
        { run with
          steps := run.steps.map fun step =>
            { step with
              calls := step.calls.change p.callId fun call => { call with result := added } } } }
  | .conversationRunEnded p => do
    guard (c.runs.has p.runId fun run => run.state = .«open»)
    some { c with
      runs := c.runs.change p.runId fun run =>
        { run with
          state := p.outcome
          ended := e.timestamp
          reason := p.reason } }

def conversationState (id : String) (log : List Event) : Option ConversationSoFar :=
  log.foldlM changeConversation {
    conversationId := id
    turns := []
    runs := [] }

end Xynolog.Conversation
