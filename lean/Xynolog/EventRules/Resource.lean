import Xynolog.Lists
import Xynolog.Words

/-! What each event of a resource's stream changes. -/

namespace Xynolog.Resource
open Lean (Json ToJson FromJson toJson fromJson?)

instance : Keyed Representation String := ⟨(·.checksum)⟩
instance : Keyed Annotation String := ⟨some ∘ (·.id)⟩

/-- The text of a content the resource has had. The content tells it apart, where a representation
is told apart by its own checksum. -/
def AnchoredText := Representation
instance : Keyed AnchoredText String := ⟨(·.contentChecksum)⟩
instance : DecidableEq AnchoredText := inferInstanceAs (DecidableEq Representation)
instance : ToJson AnchoredText := inferInstanceAs (ToJson Representation)

/-- `ResourceView`, with `texts`. -/
structure View where
  resource : ResourceDescriptor
  annotations : ResourceAnnotations
  lastSequence : Option Nat := none
  texts : List AnchoredText
  deriving DecidableEq, ToJson

/-- What an event of the stream carries, by its type. -/
inductive Payload where
  | yieldCreated (p : ResourceCreatedPayload)
  | yieldCloned (p : ResourceClonedPayload)
  | yieldUpdated (p : ResourceUpdatedPayload)
  | yieldMoved (p : ResourceMovedPayload)
  | yieldRepresentationAdded (p : RepresentationAddedPayload)
  | yieldRepresentationRemoved (p : RepresentationRemovedPayload)
  | markAdded (p : AnnotationAddedPayload)
  | markRemoved (p : AnnotationRemovedPayload)
  | markBodyUpdated (p : AnnotationBodyUpdatedPayload)
  | markEntityTagAdded (p : EntityTagChangedPayload)
  | markEntityTagRemoved (p : EntityTagChangedPayload)
  | markArchived (p : Raw)
  | markUnarchived (p : Raw)
  | jobAssigned (p : Raw)
  | jobCancelAccepted (p : Raw)
  | jobReleased (p : Raw)
  | jobCompleted (p : Raw)
  | jobFailed (p : Raw)
  | jobCancelled (p : Raw)

def Payload.read : String → Json → Except String Payload
  | "yield:created", j => .yieldCreated <$> fromJson? j
  | "yield:cloned", j => .yieldCloned <$> fromJson? j
  | "yield:updated", j => .yieldUpdated <$> fromJson? j
  | "yield:moved", j => .yieldMoved <$> fromJson? j
  | "yield:representation-added", j => .yieldRepresentationAdded <$> fromJson? j
  | "yield:representation-removed", j => .yieldRepresentationRemoved <$> fromJson? j
  | "mark:added", j => .markAdded <$> fromJson? j
  | "mark:removed", j => .markRemoved <$> fromJson? j
  | "mark:body-updated", j => .markBodyUpdated <$> fromJson? j
  | "mark:entity-tag-added", j => .markEntityTagAdded <$> fromJson? j
  | "mark:entity-tag-removed", j => .markEntityTagRemoved <$> fromJson? j
  | "mark:archived", j => .markArchived <$> fromJson? j
  | "mark:unarchived", j => .markUnarchived <$> fromJson? j
  | "job:assigned", j => .jobAssigned <$> fromJson? j
  | "job:cancel-accepted", j => .jobCancelAccepted <$> fromJson? j
  | "job:released", j => .jobReleased <$> fromJson? j
  | "job:completed", j => .jobCompleted <$> fromJson? j
  | "job:failed", j => .jobFailed <$> fromJson? j
  | "job:cancelled", j => .jobCancelled <$> fromJson? j
  | type, _ => throw s!"no rule for {type}"

abbrev Event := Stored Payload

/-- `v`, whose representations hold one anchored text and no other: the one of the display's
content. None, where there is no such text or no display. -/
def showText (v : View) : View :=
  let kept := v.resource.representations.filter (·.rel ≠ some .anchoredText)
  let shown : List Representation := match kept.find? (·.rel = some .display) with
    | none => []
    | some display => v.texts.filter (·.contentChecksum = display.checksum)
  { v with resource.representations := kept ++ shown }

/-! The compiler refuses this file where what follows is not as it prints it. -/

def changeResource (v : View) (e : Event) : View :=
  let v := { v with
    annotations.version := v.annotations.version + 1
    annotations.updatedAt := e.timestamp
    lastSequence := e.metadata.sequenceNumber }
  showText <| match e.payload with
  | .yieldCreated p =>
    let added : Representation := {
      mediaType := p.format
      checksum := p.contentChecksum
      byteSize := p.contentByteSize
      rel := .display
      language := p.language
      storageUri := p.storageUri
      instrument := e.instrument }
    { v with
      resource.name := p.name
      resource.entityTypes := orEmpty p.entityTypes
      resource.dateCreated := e.timestamp
      resource.wasAttributedTo := p.wasAttributedTo
      resource.generator := p.generator
      resource.instrument := e.instrument
      resource.isDraft := p.isDraft
      resource.wasDerivedFrom := p.generatedFrom.map (·.resourceId)
      resource.originatedFrom := p.originatedFrom
      resource.madeAs := p.madeAs
      resource.representations := v.resource.representations ++ [added] }
  | .yieldCloned p =>
    let added : Representation := {
      mediaType := p.format
      checksum := p.contentChecksum
      byteSize := p.contentByteSize
      rel := .display
      language := p.language
      storageUri := p.storageUri
      instrument := e.instrument }
    { v with
      resource.name := p.name
      resource.entityTypes := orEmpty p.entityTypes
      resource.dateCreated := e.timestamp
      resource.wasAttributedTo := p.wasAttributedTo
      resource.generator := p.generator
      resource.instrument := e.instrument
      resource.sourceResourceId := p.parentResourceId
      resource.representations := v.resource.representations ++ [added] }
  | .yieldUpdated p =>
    { v with
      resource.representations :=
        v.resource.representations.changeWhere (·.rel = .display) fun file =>
          { file with
            checksum := p.contentChecksum
            byteSize := p.contentByteSize
            instrument := e.instrument }
      resource.dateModified := e.timestamp }
  | .yieldMoved p =>
    { v with
      resource.representations :=
        v.resource.representations.changeWhere (place ·.storageUri = place p.fromUri) fun file =>
          { file with storageUri := p.toUri }
      texts := v.texts.changeWhere (place ·.storageUri = place p.fromUri) fun text =>
        { text with storageUri := p.toUri }
      resource.dateModified := e.timestamp }
  | .yieldRepresentationAdded p =>
    let added := { p.representation with
      instrument := e.instrument
      created := e.timestamp
      generator := agent e.userId }
    if added.rel = .anchoredText
    then { v with texts := v.texts.keepLast added }
    else { v with resource.representations := v.resource.representations.keepFirst added }
  | .yieldRepresentationRemoved p =>
    { v with
      resource.representations := v.resource.representations.remove p.checksum
      texts := v.texts.removeWhere (·.checksum = p.checksum) }
  | .markAdded p =>
    let added := { p.annotation with
      instrument := e.instrument
      body := orNone p.annotation.body }
    { v with annotations.annotations := v.annotations.annotations.keepFirst added }
  | .markRemoved p =>
    { v with annotations.annotations := v.annotations.annotations.remove p.annotationId }
  | .markBodyUpdated p =>
    { v with
      annotations.annotations :=
        v.annotations.annotations.change p.annotationId fun annotation =>
          { annotation with
            body := orNone (edit annotation.body p.operations)
            modified := e.timestamp } }
  | .markEntityTagAdded p =>
    { v with resource.entityTypes := v.resource.entityTypes.keepFirst p.entityType }
  | .markEntityTagRemoved p =>
    { v with resource.entityTypes := v.resource.entityTypes.remove p.entityType }
  | .markArchived _ => { v with resource.archived := true }
  | .markUnarchived _ => { v with resource.archived := false }
  | .jobAssigned _
  | .jobCancelAccepted _
  | .jobReleased _
  | .jobCompleted _
  | .jobFailed _
  | .jobCancelled _ =>
    v

def resourceState (id : String) (log : List Event) : View :=
  log.foldl changeResource {
    resource.«@context» := "https://schema.org/"
    resource.«@id» := id
    resource.name := ""
    resource.representations := []
    resource.archived := false
    resource.entityTypes := []
    annotations.resourceId := id
    annotations.annotations := []
    annotations.version := 0
    annotations.updatedAt := ""
    texts := [] }

end Xynolog.Resource
