import Printed.EventRules
import Xynolog.Words

/-! What each event of the vocabulary's stream changes. -/

namespace Xynolog.Vocabulary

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
