import Printed.Schemas
import Xynolog.Lists

/-! The words of the event rules: ARCHIVIST.md, "What each event changes". -/

namespace Xynolog

/-- Whether the DID names software, by the last of its parts that says what kind it is. -/
def isSoftware (did : String) : Bool :=
  kind (did.splitOn ":") = some "agents"
where
  kind : List String → Option String
    | [] | [_] => none
    | name :: rest => (kind rest).orElse fun _ =>
        if name = "users" ∨ name = "agents" then some name else none

/-- `agent d`: The agent the DID `d` stands for: software or a person, as
definitions/tables/principals/kind_cases.ml reads it, with `d` as its `@id` and nothing else. -/
def agent (did : String) : Agent :=
  if isSoftware did then .agentSoftware { «@id» := did } else .agentPerson { «@id» := did }

/-- The one place in the working tree that a storage URI is of, however it spells it: its path,
with no empty or `.` part. -/
def place (uri : Option String) : Option String := do
  let uri ← uri
  guard (uri.startsWith "file://")
  let parts := ((uri.drop 7).toString.splitOn "/").filter fun part => part ≠ "" ∧ part ≠ "."
  some ("file://" ++ "/".intercalate parts)

/-- `samePlace u v`: The storage URIs `u` and `v` are of one place in the working tree, however each
spells it: their paths are alike, with no empty or `.` part. Not so where either is absent, or is no
`file://` URI. -/
def samePlace (u v : Option String) : Bool := (place u).isSome && place u = place v

/-- `orEmpty x`: `x`, or an empty list where it is absent. -/
def orEmpty (l : Option (List α)) : List α := l.getD []

/-- `orNone x`: `x`, or nothing where it is an empty list. -/
def orNone : Option (OneOrMore α) → Option (OneOrMore α)
  | some (.more []) => none
  | x => x

/-! `.display`, where `rel` may be absent. -/
abbrev _root_.Option.display : Option RepresentationRel := some .display
abbrev _root_.Option.anchoredText : Option RepresentationRel := some .anchoredText

/-! ### `edit`: a body after each of some operations -/

/-- Whether `item` is the same as `asked`: it has that one's type, its `source` or its `value`, and
its `purpose` where that one names one. -/
def AnnotationBody.same (asked item : AnnotationBody) : Bool :=
  match asked, item with
  | .textualBody asked, .textualBody item =>
    asked.value = item.value ∧ (asked.purpose = none ∨ asked.purpose = item.purpose)
  | .specificResource asked, .specificResource item =>
    asked.source = item.source ∧ (asked.purpose = none ∨ asked.purpose = item.purpose)
  | _, _ => false

def AnnotationBody.isSpecific : AnnotationBody → Bool
  | .specificResource _ => true
  | .textualBody _ => false

/-- `l` with `new` in place of the first that `p` is so of. -/
def putFirst (p : α → Bool) (new : List α) : List α → List α
  | [] => []
  | a :: l => if p a then new ++ l else a :: putFirst p new l

def editOne (l : List AnnotationBody) : BodyOperation → List AnnotationBody
  | .bodyOperationAdd { item, .. } =>
    if l.any item.same then l
    else if item.isSpecific && l.any (·.isSpecific) then putFirst (·.isSpecific) [item] l
    else l ++ [item]
  | .bodyOperationRemove { item, .. } => putFirst item.same [] l
  | .bodyOperationReplace { oldItem, newItem, .. } => putFirst oldItem.same [newItem] l

/-- `edit b ops`: The body `b` after each of `ops`, in order. An absent body is read as an empty
list, and one that is no list as a list of it. `add` does nothing where an item is the same as its
own. Otherwise it puts its item in the place of the `SpecificResource` the body holds, where its own
is one too, and at the end where not. `remove` takes out the first item that is the same as its own.
`replace` puts `newItem` in the place of the first that is the same as `oldItem`. An item is the same
as another when it has that one's `type`; its `source`, of a `SpecificResource`, or its `value`, of
any other; and its `purpose`, where that one names one. -/
def edit (body : Option (OneOrMore AnnotationBody)) (operations : List BodyOperation) :
    OneOrMore AnnotationBody :=
  .more (operations.foldl editOne (match body with
    | none => []
    | some (.one item) => [item]
    | some (.more items) => items))

end Xynolog
