import Lean.Data.Json

/-! JSON as Protocol's schemas have it, where Lean has no type of its own for it. -/

namespace Xynolog
open Lean (Json JsonNumber ToJson FromJson toJson fromJson?)

/-- What the compiler prints no other type for: its JSON, as text. -/
structure Raw where
  text : String
  deriving DecidableEq, Repr
instance : ToJson Raw := ⟨fun r => (Json.parse r.text).toOption.getD .null⟩
instance : FromJson Raw := ⟨fun
  | .null => .error "is absent"
  | j => .ok ⟨j.compress⟩⟩

/-- `n`, written in one way: with no `0` at the end of its decimal part. -/
def inOneWay (mantissa : Int) : Nat → JsonNumber
  | 0 => ⟨mantissa, 0⟩
  | exponent + 1 =>
    if mantissa % 10 = 0 then inOneWay (mantissa / 10) exponent else ⟨mantissa, exponent + 1⟩

/-- `j`, with each number in it written in one way. -/
partial def valued : Json → Json
  | .num n => .num (inOneWay n.mantissa n.exponent)
  | .arr items => .arr (items.map valued)
  | .obj members => .mkObj (members.toList.map fun (member, value) => (member, valued value))
  | j => j

/-- `r`, with each number in it written in one way, so that `5` and `5.0` are the same. -/
def Raw.byValue (r : Raw) : Raw :=
  match Json.parse r.text with
  | .ok j => ⟨(valued j).compress⟩
  | .error _ => r

instance : Coe String Raw := ⟨fun text => ⟨(toJson text).compress⟩⟩

/-- The one word a value may be. -/
inductive Just (word : String) where
  | just
  deriving DecidableEq, Repr
instance {word : String} : ToJson (Just word) := ⟨fun _ => toJson word⟩
instance {word : String} : FromJson (Just word) := ⟨fun j => do
  if (← j.getStr?) = word then return .just else throw s!"{j.compress} is not {word}"⟩

/-- One, or a list of them. -/
inductive OneOrMore (α : Type) where
  | one (a : α)
  | more (l : List α)
  deriving DecidableEq, Repr
instance : Coe α (OneOrMore α) := ⟨.one⟩
instance [ToJson α] : ToJson (OneOrMore α) := ⟨fun | .one a => toJson a | .more l => toJson l⟩
instance [FromJson α] : FromJson (OneOrMore α) := ⟨fun j => match j with
  | .arr _ => .more <$> fromJson? j
  | j => .one <$> fromJson? j⟩

/-- An enum's words, each with what it is here. -/
class Words (α : Type) where
  words : List (String × α)
instance (priority := low) [Words α] : FromJson α := ⟨fun j => do
  let word ← j.getStr?
  match Words.words.lookup word with
  | some a => pure a
  | none => throw s!"no such word: {word}"⟩
instance (priority := low) [Words α] [DecidableEq α] : ToJson α :=
  ⟨fun a => ((Words.words.find? (·.2 = a)).map (toJson ·.1)).getD .null⟩

/-- What the events of a kind of stream carry, each by its event's type, or the commands about one,
each by its channel. -/
class Payloads (Payload : Type) where
  read : String → Json → Except String Payload
  write : Payload → String × Json

/-- What is by key, in the order of the keys' bytes. -/
structure ByKey (α : Type) where
  entries : List (String × α) := []
  deriving DecidableEq
instance [ToJson α] : ToJson (ByKey α) :=
  ⟨fun l => .mkObj (l.entries.map fun (k, a) => (k, toJson a))⟩
instance [FromJson α] : FromJson (ByKey α) := ⟨fun j => do
  let entries ← (← j.getObj?).toList.mapM fun (k, a) => return (k, ← fromJson? a)
  return { entries }⟩

/-- `j` without a member that is `null`, which is how Lean writes one that is absent. -/
partial def whole : Json → Json
  | .arr items => .arr (items.map whole)
  | .obj members => Json.mkObj ((members.toList.filter fun (_, value) => !value.isNull).map
      fun (member, value) => (member, whole value))
  | j => j

/-- `j` with what `f` makes of its `member`, where it has that. -/
def at_ (member : String) (f : Json → Json) (j : Json) : Json :=
  match j.getObjVal? member with
  | .ok value => j.setObjVal! member (f value)
  | .error _ => j

end Xynolog
