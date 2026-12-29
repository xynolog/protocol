import Xynolog.Proofs.Lists
import Xynolog.EventRules.Resource
set_option linter.unusedSectionVars false

/-! What is so of a resource, whatever its log, and what is not. -/

namespace Xynolog.Resource

/-! ### What is not so, each by a log that shows it -/

def event (n : Nat) (p : Payload) : Event :=
  { id := s!"e{n}", timestamp := s!"t{n}", userId := "did:web:kb:users:ada", version := 1
    metadata := ⟨n⟩, payload := p }
def ada : Agent := .agentPerson { «@id» := "ada" }
def made (sum : String) (types : Option (List String) := none) : Payload := .yieldCreated {
  name := "A drawing", format := "image/png", contentChecksum := sum, entityTypes := types
  storageUri := some "file://a.png", generator := ada, creator := ada, wasAttributedTo := .one ada }
def beside (sum : String) : Payload := .yieldRepresentationAdded { representation := {
  mediaType := "image/svg+xml", checksum := some sum, rel := some .source
  storageUri := some "file://a.svg" } }

def twoOfOneSum : List Event :=
  [event 1 (made "a"), event 2 (beside "b"), event 3 (.yieldUpdated { contentChecksum := "b" })]

/-- Two files of a resource can have one checksum. -/
theorem representations_not_apart :
    ¬ Apart (resourceState "r" twoOfOneSum).resource.representations := by
  decide

/-- And then a removal of the one takes the content too. -/
theorem one_removal_takes_both :
    (resourceState "r" (twoOfOneSum ++ [event 4 (.yieldRepresentationRemoved ⟨"b"⟩)])
      ).resource.representations = [] := by
  decide

/-- An entity type can be there twice. -/
theorem entityTypes_not_apart :
    ¬ Apart (resourceState "r" [event 1 (made "a" (some ["Person", "Person"]))]
      ).resource.entityTypes := by
  decide

/-- A resource that is made twice has two displays. -/
theorem two_displays :
    ((resourceState "r" [event 1 (made "a"), event 2 (made "b")]).resource.representations.filter
      (·.rel = some .display)).length = 2 := by
  decide

/-! ### What is so of every log -/

theorem showText_annotations (v : View) : (showText v).annotations = v.annotations := rfl

theorem version_after (v : View) (e : Event) :
    (changeResource v e).annotations.version = v.annotations.version + 1 := by
  unfold changeResource
  simp only [showText_annotations]
  split <;> (try split) <;> rfl

/-- The version is how many events there are. -/
theorem version_is_count (id : String) (log : List Event) :
    (resourceState id log).annotations.version = log.length := by
  suffices h : ∀ v : View, (log.foldl changeResource v).annotations.version =
      v.annotations.version + log.length by
    unfold resourceState; rw [h]; simp
  induction log with
  | nil => intro v; rfl
  | cons e log ih => intro v; rw [List.foldl_cons, ih, version_after, List.length_cons]; omega

theorem annotations_apart_after (v : View) (e : Event) (h : Apart v.annotations.annotations) :
    Apart (changeResource v e).annotations.annotations := by
  unfold changeResource
  simp only [showText_annotations]
  split <;> (try split) <;> (try dsimp only) <;> first
    | exact h
    | exact keepFirst_apart _ _ h
    | exact remove_apart _ _ h
    | (refine change_apart _ _ _ ?_ h; intro _; rfl)

/-- **No two annotations of a resource have one id, whatever its log.** -/
theorem annotations_apart (id : String) (log : List Event) :
    Apart (resourceState id log).annotations.annotations := by
  suffices h : ∀ v : View, Apart v.annotations.annotations →
      Apart (log.foldl changeResource v).annotations.annotations from
    h _ (by simp [Apart])
  induction log with
  | nil => intro v h; exact h
  | cons e log ih => intro v h; exact ih _ (annotations_apart_after v e h)

end Xynolog.Resource
