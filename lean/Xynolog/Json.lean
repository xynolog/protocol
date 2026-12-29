import Lean.Data.Json

/-! JSON as Protocol's schemas have it, where Lean has no type of its own for it. -/

namespace Xynolog
open Lean (Json ToJson FromJson toJson fromJson?)

/-- What no rule looks into: its JSON, as text. -/
structure Raw where
  text : String
  deriving DecidableEq, Repr
instance : ToJson Raw := ⟨fun r => (Json.parse r.text).toOption.getD .null⟩
instance : FromJson Raw := ⟨fun j => .ok ⟨j.compress⟩⟩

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

end Xynolog
