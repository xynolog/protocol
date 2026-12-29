import Xynolog.Json

/-! Protocol's schemas, of those the event rules read, each under its own name: a member that may be
absent is an `Option`, and what no rule looks into is `Raw`.

They are written by hand. `lake exe check` refuses one that has other members than its schema. A
state's own lists are lists here, where the schema of what is answered lets one be absent or be a
single thing. -/

namespace Xynolog
open Lean (Json ToJson FromJson toJson)

/-- `AgentPerson` or `AgentSoftware`, by its `@type`. -/
structure Agent where
  «@type» : String
  «@id» : String
  name : Option String := none
  deriving DecidableEq, ToJson, FromJson

structure EventMetadata where
  sequenceNumber : Nat
  deriving DecidableEq, ToJson, FromJson

/-- `StoredEventResponse`, of what the rules read, with the payload of its kind of stream. -/
structure Stored (Payload : Type) where
  timestamp : String
  userId : String
  instrument : Option Raw := none
  metadata : EventMetadata
  payload : Payload

/-! ### A resource, and what its events carry -/

/-- What a representation is of its resource. -/
inductive Rel where
  | display | source | thumbnail | preview | optimized | anchoredText | other
  deriving DecidableEq
instance : Words Rel := ⟨[("display", .display), ("source", .source), ("thumbnail", .thumbnail),
  ("preview", .preview), ("optimized", .optimized), ("anchored-text", .anchoredText),
  ("other", .other)]⟩

/-! `.display`, where `rel` may be absent. -/
abbrev _root_.Option.display : Option Rel := some .display
abbrev _root_.Option.anchoredText : Option Rel := some .anchoredText

structure Representation where
  «@id» : Option String := none
  «@type» : Option (OneOrMore String) := none
  mediaType : String
  storageUri : Option String := none
  filename : Option String := none
  byteSize : Option Nat := none
  checksum : Option String := none
  encoding : Option String := none
  language : Option String := none
  width : Option Nat := none
  height : Option Nat := none
  duration : Option Raw := none
  created : Option String := none
  modified : Option String := none
  conformsTo : Option (OneOrMore String) := none
  tags : Option (List String) := none
  rel : Option Rel := none
  contentChecksum : Option String := none
  generator : Option Agent := none
  instrument : Option Raw := none
  deriving DecidableEq, ToJson, FromJson

/-- What the rules read of an annotation's body, and all of it as JSON: a `TextualBody` by its
`value`, or a `SpecificResource` by its `source`. -/
inductive AnnotationBody where
  | textual (value : String) (purpose : Option String) (whole : Raw)
  | specific (source : String) (purpose : Option String) (whole : Raw)
  deriving DecidableEq
instance : FromJson AnnotationBody := ⟨fun j => do
  let purpose := (j.getObjValAs? String "purpose").toOption
  match ← j.getObjValAs? String "type" with
  | "TextualBody" => return .textual (← j.getObjValAs? _ "value") purpose ⟨j.compress⟩
  | "SpecificResource" => return .specific (← j.getObjValAs? _ "source") purpose ⟨j.compress⟩
  | type => throw s!"no such body: {type}"⟩
instance : ToJson AnnotationBody :=
  ⟨fun | .textual _ _ whole | .specific _ _ whole => toJson whole⟩

structure Annotation where
  «@context» : String
  type : String
  id : String
  motivation : String
  target : Raw
  body : Option (OneOrMore AnnotationBody) := none
  creator : Option Agent := none
  created : String
  modified : Option String := none
  generator : Option Agent := none
  wasAttributedTo : Option (OneOrMore Agent) := none
  instrument : Option Raw := none
  deriving DecidableEq, ToJson, FromJson

structure ResourceDescriptor where
  «@context» : String
  «@id» : String
  «@type» : Option (OneOrMore String) := none
  name : String
  description : Option String := none
  identifier : Option Raw := none
  about : Option (OneOrMore String) := none
  sameAs : Option (List String) := none
  isPartOf : Option (List String) := none
  hasPart : Option (List String) := none
  license : Option String := none
  version : Option String := none
  dateCreated : Option String := none
  dateModified : Option String := none
  wasDerivedFrom : Option (OneOrMore String) := none
  wasAttributedTo : Option (OneOrMore Agent) := none
  generator : Option Agent := none
  instrument : Option Raw := none
  conformsTo : Option (OneOrMore String) := none
  availableFormats : Option (List String) := none
  representations : List Representation
  archived : Option Bool := none
  entityTypes : List String
  isDraft : Option Bool := none
  madeAs : Option String := none
  sourceAnnotationId : Option String := none
  sourceResourceId : Option String := none
  originatedFrom : Option Raw := none
  deriving DecidableEq, ToJson, FromJson

structure ResourceAnnotations where
  resourceId : String
  annotations : List Annotation
  version : Nat
  updatedAt : String
  deriving DecidableEq, ToJson, FromJson

/-- `generatedFrom`, of `ResourceCreatedPayload`. -/
structure GeneratedFrom where
  resourceId : String
  annotationId : Option String := none
  deriving FromJson

structure ResourceCreatedPayload where
  name : String
  format : String
  contentChecksum : String
  contentByteSize : Option Nat := none
  entityTypes : Option (List String) := none
  storageUri : Option String := none
  language : Option String := none
  isDraft : Option Bool := none
  jobId : Option String := none
  generatedFrom : Option GeneratedFrom := none
  generationPrompt : Option String := none
  originatedFrom : Option Raw := none
  madeAs : Option String := none
  generator : Agent
  creator : Agent
  wasAttributedTo : OneOrMore Agent
  deriving FromJson

structure ResourceClonedPayload where
  name : String
  format : String
  contentChecksum : String
  contentByteSize : Option Nat := none
  storageUri : Option String := none
  parentResourceId : String
  entityTypes : Option (List String) := none
  language : Option String := none
  generator : Agent
  creator : Agent
  wasAttributedTo : OneOrMore Agent
  deriving FromJson

structure ResourceUpdatedPayload where
  contentChecksum : String
  contentByteSize : Option Nat := none
  deriving FromJson

structure ResourceMovedPayload where
  fromUri : String
  toUri : String
  deriving FromJson

structure RepresentationAddedPayload where
  representation : Representation
  jobId : Option String := none
  deriving FromJson

structure RepresentationRemovedPayload where
  checksum : String
  deriving FromJson

structure AnnotationAddedPayload where
  annotation : Annotation
  contentChecksum : Option String := none
  jobId : Option String := none
  deriving FromJson

structure AnnotationRemovedPayload where
  annotationId : String
  deriving FromJson

inductive BodyOperation where
  | add (item : AnnotationBody)
  | remove (item : AnnotationBody)
  | replace (oldItem newItem : AnnotationBody)
  deriving DecidableEq
instance : FromJson BodyOperation := ⟨fun j => do
  match ← j.getObjValAs? String "op" with
  | "add" => return .add (← j.getObjValAs? _ "item")
  | "remove" => return .remove (← j.getObjValAs? _ "item")
  | "replace" => return .replace (← j.getObjValAs? _ "oldItem") (← j.getObjValAs? _ "newItem")
  | op => throw s!"no such operation: {op}"⟩

structure AnnotationBodyUpdatedPayload where
  annotationId : String
  operations : List BodyOperation
  deriving FromJson

structure EntityTagChangedPayload where
  entityType : String
  deriving FromJson

/-! ### The vocabulary, and what principals are called -/

structure TagSchema where
  id : String
  name : String
  description : String
  domain : String
  tags : Raw
  deriving DecidableEq, ToJson, FromJson

structure EntityTypeAddedPayload where
  entityType : String
  deriving FromJson

structure TagSchemaAddedPayload where
  schema : TagSchema
  deriving FromJson

structure Profile where
  name : String
  since : String
  deriving DecidableEq, ToJson, FromJson

structure PrincipalProfiledPayload where
  name : String
  deriving FromJson

/-! ### A conversation -/

inductive ConversationRunState where
  | «open» | answered | failed | stopped
  deriving DecidableEq, ToJson, FromJson

inductive RunEnd where
  | failed | stopped
  deriving DecidableEq, ToJson, FromJson

structure ConversationTurn where
  turnId : String
  priorTurnId : Option String := none
  message : Raw
  runId : Option String := none
  «by» : Agent
  instrument : Option Raw := none
  added : String
  deriving DecidableEq, ToJson, FromJson

structure ToolCall where
  callId : String
  tool : String
  arguments : Raw
  deriving DecidableEq, ToJson, FromJson

structure ToolCallResult where
  outcome : String
  told : String
  «by» : Agent
  instrument : Option Raw := none
  returned : String
  deriving DecidableEq, ToJson, FromJson

structure ToolCallMade where
  callId : String
  tool : String
  arguments : Raw
  result : Option ToolCallResult := none
  deriving DecidableEq, ToJson, FromJson

structure ToolCallsMade where
  said : Option String := none
  calls : List ToolCallMade
  «by» : Agent
  instrument : Option Raw := none
  called : String
  deriving DecidableEq, ToJson, FromJson

structure TurnAddedPayload where
  conversationId : String
  turnId : String
  priorTurnId : Option String := none
  message : Raw
  runId : Option String := none
  deriving FromJson

structure ConversationNamedPayload where
  conversationId : String
  name : String
  deriving FromJson

structure RunStartedPayload where
  conversationId : String
  runId : String
  answersTurnId : String
  given : Raw
  shownFromTurnId : String
  callsShownFromTurnId : Option String := none
  deriving FromJson

structure ToolsCalledPayload where
  conversationId : String
  runId : String
  said : Option String := none
  calls : List ToolCall
  deriving FromJson

structure ToolReturnedPayload where
  conversationId : String
  runId : String
  callId : String
  outcome : String
  told : String
  deriving FromJson

structure RunEndedPayload where
  conversationId : String
  runId : String
  outcome : RunEnd
  reason : Option String := none
  deriving FromJson

end Xynolog
