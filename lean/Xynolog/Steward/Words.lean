import Printed.Steward

/-! The words that a rule of the Steward's is made of, and what each says of a record. A fact is read of
the record, or of the registry of media types. Any other word is defined, by the ways for it to be so,
and is a rule's as data: STEWARD.md shows what is said of each here. -/

namespace Xynolog.Steward

/-- Where the text of a file comes from, by its media type. -/
inductive TextSource where
  | decode
  | derived
  | none
  deriving DecidableEq
instance : Words TextSource := ⟨[("decode", .decode), ("derived", .derived), ("none", .none)]⟩

/-- What a rule is about. -/
class Known where
  /-- Every resource the record has. -/
  record : List StewardRuleCaseRecord
  /-- The `textSource` of each media type that has a row in the registry. -/
  sources : List (String × TextSource)
export Known (record sources)

/-- What a file holds: its bytes, by their checksum, and the media type they are read as. -/
structure Content where
  checksum : String
  mediaType : String
  deriving DecidableEq

/-- A media type without its parameters, and in lower case. -/
def baseMediaType (mediaType : String) : String :=
  (mediaType.takeWhile (· ≠ ';')).trimAscii.toString.toLower

/-- What a resource's display holds now. -/
def held (r : StewardRuleCaseRecord) : Option Content :=
  r.display.map fun display =>
    { checksum := display.checksum, mediaType := baseMediaType display.mediaType }

variable [Known]

/-- Where the text of a file of `mediaType` comes from. -/
def textSource (mediaType : String) : TextSource :=
  match sources.lookup mediaType with
  | some source => source
  | none => if mediaType.startsWith "text/" then .decode else .none

/-- `resource r`: the record has the resource `r` -/
def resource (r : String) : Prop := ∃ a ∈ record, a.resourceId = r

/-- `archived r`: `r` is archived -/
def archived (r : String) : Prop := ∃ a ∈ record, a.resourceId = r ∧ a.archived

/-- `content r c`: `c` is what `r`'s display holds now. A resource with no display has none -/
def content (r : String) (c : Content) : Prop := ∃ a ∈ record, a.resourceId = r ∧ held a = some c

/-- `decoded c`: a file of `c`'s media type is its own text: its `textSource` in
`definitions/tables/media_types/registry.ml` is `decode`, or it is a `text/` type that has no row
there -/
def decoded (c : Content) : Prop := textSource c.mediaType = .decode

/-- `derived c`: the text of a file of `c`'s media type has to be read out of it: its `textSource`
there is `derived` -/
def derived (c : Content) : Prop := textSource c.mediaType = .derived

/-- `anchored r c`: `r` has an anchored text whose `contentChecksum` is `c`'s, whoever added it and
with whatever it was read. A decline is one: it says why there are no words -/
def anchored (r : String) (c : Content) : Prop :=
  ∃ a ∈ record, a.resourceId = r ∧ c.checksum ∈ a.texts

/-- `textual c`: a file of `c`'s media type has a text -/
inductive textual : Content → Prop
  | own : ∀ c, decoded c → textual c
  | read : ∀ c, derived c → textual c

/-- `text r c`: `r` has the text of `c`: `c` is what it holds and is its own text, or has been read -/
inductive text : String → Content → Prop
  | own : ∀ r c, content r c ∧ decoded c → text r c
  | read : ∀ r c, derived c ∧ anchored r c → text r c

/-- `creator r`: whoever is behind `r`: the `creator` of the first event of its log, its
`yield:created` or its `yield:cloned` -/
def creator (r : String) : Option String := (record.find? (·.resourceId = r)).map (·.creator)

instance : Decidable (resource r) := by unfold resource; infer_instance
instance : Decidable (archived r) := by unfold archived; infer_instance
instance : Decidable (content r c) := by unfold content; infer_instance
instance : Decidable (decoded c) := by unfold decoded; infer_instance
instance : Decidable (derived c) := by unfold derived; infer_instance
instance : Decidable (anchored r c) := by unfold anchored; infer_instance

end Xynolog.Steward
