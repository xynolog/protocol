import Printed.Events
import Xynolog.Words

/-! What each event of a resource's stream changes. -/

namespace Xynolog.Resource

instance : Keyed Representation String := ⟨(some ·.checksum)⟩
instance : Keyed Annotation String := ⟨(some ·.id)⟩

/-- `ResourceView`, with `texts`, a list of `Representation`. The key of each there is its
`contentChecksum`. -/
structure View where
  resource : ResourceDescriptor
  annotations : ResourceAnnotations
  lastSequence : Option Nat := none
  texts : List (KeyedBy Representation (·.contentChecksum))
  deriving DecidableEq, Lean.ToJson

/-- `showText v`: `v`, whose representations hold one anchored text and no other: the one of
`v.texts` whose `contentChecksum` is the `checksum` of the display. None, where there is no such
text or no display. -/
def showText (v : View) : View :=
  let kept := v.resource.representations.filter (·.rel ≠ some .anchoredText)
  let shown : List Representation := match kept.find? (·.rel = some .display) with
    | none => []
    | some display => v.texts.filter (·.contentChecksum = display.checksum)
  { v with resource.representations := kept ++ shown }

/-! ARCHIVIST.md shows what follows, as it is here. -/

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
        v.resource.representations.changeWhere (samePlace ·.storageUri p.fromUri) fun file =>
          { file with storageUri := p.toUri }
      texts := v.texts.changeWhere (samePlace ·.storageUri p.fromUri) fun text =>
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
