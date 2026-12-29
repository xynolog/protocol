import Xynolog.Lists
import Xynolog.Words

/-! What each event of the vocabulary's stream changes. -/

namespace Xynolog.Vocabulary
open Lean (Json ToJson FromJson toJson fromJson?)

instance : Keyed TagSchema String := ⟨some ∘ (·.id)⟩

/-- `EntityTypesProjection` and `TagSchemasProjection`. -/
structure Vocabulary where
  entityTypes : InOrder String
  tagSchemas : InOrder TagSchema
  deriving DecidableEq, ToJson

/-- What an event of the stream carries, by its type. -/
inductive Payload where
  | frameEntityTypeAdded (p : EntityTypeAddedPayload)
  | frameTagSchemaAdded (p : TagSchemaAddedPayload)

def Payload.read : String → Json → Except String Payload
  | "frame:entity-type-added", j => .frameEntityTypeAdded <$> fromJson? j
  | "frame:tag-schema-added", j => .frameTagSchemaAdded <$> fromJson? j
  | type, _ => throw s!"no rule for {type}"

abbrev Event := Stored Payload

/-! The compiler refuses this file where what follows is not as it prints it. -/

def changeVocabulary (k : Vocabulary) (e : Event) : Vocabulary :=
  match e.payload with
  | .frameEntityTypeAdded p =>
    { k with entityTypes := k.entityTypes.keepFirst p.entityType }
  | .frameTagSchemaAdded p => { k with tagSchemas := k.tagSchemas.keepLast p.schema }

def vocabularyState (log : List Event) : Vocabulary :=
  log.foldl changeVocabulary {
    entityTypes := []
    tagSchemas := [] }

end Xynolog.Vocabulary
