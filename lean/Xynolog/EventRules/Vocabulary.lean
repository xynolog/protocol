import Printed.Events
import Xynolog.Words

/-! What each event of the vocabulary's stream changes. -/

namespace Xynolog.Vocabulary

instance : Keyed TagSchema String := ⟨(some ·.id)⟩

/-- `EntityTypesProjection` and `TagSchemasProjection`. Each has its list in dictionary order of
the keys. -/
structure Vocabulary where
  entityTypes : InOrder String
  tagSchemas : InOrder TagSchema
  deriving DecidableEq, Lean.ToJson

/-! ARCHIVIST.md shows what follows, as it is here. -/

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
