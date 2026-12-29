import Lean.Data.Json

/-! JSON as Protocol's schemas have it, where Lean has no type of its own for it. -/

namespace Xynolog
open Lean (Json ToJson FromJson toJson fromJson?)

/-- What Protocol's schemas give no other type: its JSON, as text. -/
structure Raw where
  text : String
  deriving DecidableEq, Repr
instance : ToJson Raw := ⟨fun r => (Json.parse r.text).toOption.getD .null⟩
instance : FromJson Raw := ⟨fun j => .ok ⟨j.compress⟩⟩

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

/-- What the events of a kind of stream carry, each by its event's type. -/
class Payloads (Payload : Type) where
  read : String → Json → Except String Payload
  write : Payload → String × Json

end Xynolog
