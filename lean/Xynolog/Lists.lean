import Lean.Data.Json

/-! The lists of a state, and what a rule does to one: ARCHIVIST.md, "What each event changes".

A list's key and its order are its type's, so that a rule needs to say neither. -/

namespace Xynolog

/-- What tells a thing of a list apart, where it has one. -/
class Keyed (α : Type) (κ : outParam Type) where
  key : α → Option κ
export Keyed (key)

/-- A text is its own key. -/
instance : Keyed String String := ⟨some⟩

/-- An `α` of a list that is told apart by `k`, where `α` itself is told apart by another. -/
def KeyedBy (α : Type) (_ : α → Option κ) : Type := α
instance (k : α → Option κ) : Keyed (KeyedBy α k) κ := ⟨k⟩
instance [DecidableEq α] (k : α → Option κ) : DecidableEq (KeyedBy α k) :=
  inferInstanceAs (DecidableEq α)
instance [Lean.ToJson α] (k : α → Option κ) : Lean.ToJson (KeyedBy α k) :=
  inferInstanceAs (Lean.ToJson α)

end Xynolog

open Xynolog

namespace List
variable [Keyed α κ] [DecidableEq κ]

/-- `l.keepFirst a`: `l` with `a` at its end. `l` as it is, where a thing in it has `a`'s key, or
where `a` has no key. -/
def keepFirst (l : List α) (a : α) : List α :=
  if key a = none ∨ l.any (key · = key a) then l else l ++ [a]

/-- `l.keepLast a`: `l` with `a` in place of the thing that has `a`'s key, or at its end where none
has. `l` as it is, where `a` has no key. -/
def keepLast (l : List α) (a : α) : List α :=
  if key a = none then l
  else if l.any (key · = key a) then l.map fun b => if key b = key a then a else b
  else l ++ [a]

/-- `l.remove k`: `l` without what has the key `k`. `l` as it is, where `k` is absent. -/
def remove (l : List α) (k : Option κ) : List α :=
  if k = none then l else l.filter (key · ≠ k)

/-- `l.change k fun a => b`: `l` with `b` in place of `a`, the thing that has the key `k`. `l` as it
is, where none has or `k` is absent. -/
def change (l : List α) (k : Option κ) (f : α → α) : List α :=
  if k = none then l else l.map fun a => if key a = k then f a else a

/-- `l.has k`: A thing in `l` has the key `k`. This is so, too, where `k` is absent.

`l.has k fun a => b`: The thing in `l` that has the key `k` is there, and `b` is so of it. This is so,
too, where `k` is absent. -/
def has (l : List α) (k : Option κ) (p : α → Bool := fun _ => true) : Bool :=
  k = none ∨ l.any fun a => key a = k ∧ p a

/-- `l.hasNone k`: No thing in `l` has the key `k`. -/
def hasNone (l : List α) (k : Option κ) : Bool := k = none ∨ ¬ l.any (key · = k)

omit [Keyed α κ] [DecidableEq κ] in
/-- `l.removeWhere (·.m = x)`: `l` without what has `x` as its `m`. -/
def removeWhere (l : List α) (p : α → Bool) : List α := l.filter (!p ·)

omit [Keyed α κ] [DecidableEq κ] in
/-- `l.changeWhere (·.m = x) fun a => b`: `l` with `b` in place of each `a` that has `x` as its
`m`. -/
def changeWhere (l : List α) (p : α → Bool) (f : α → α) : List α :=
  l.map fun a => if p a then f a else a

end List

namespace Xynolog

/-- Dictionary order, of ASCII alone: letters without their case first, then a small letter before
its capital. -/
def before (a b : String) : Bool :=
  if a.toLower = b.toLower then b ≤ a else a.toLower ≤ b.toLower

/-- A list that is kept in dictionary order of its keys. -/
def InOrder (α : Type) := List α

namespace InOrder
variable [Keyed α String]
def sorted (l : List α) : InOrder α :=
  l.mergeSort fun a b => before ((key a).getD "") ((key b).getD "")
def keepFirst (l : InOrder α) (a : α) : InOrder α := sorted (List.keepFirst l a)
def keepLast (l : InOrder α) (a : α) : InOrder α := sorted (List.keepLast l a)
end InOrder

instance [DecidableEq α] : DecidableEq (InOrder α) := inferInstanceAs (DecidableEq (List α))
instance [Lean.ToJson α] : Lean.ToJson (InOrder α) := inferInstanceAs (Lean.ToJson (List α))

/-- What is by key, in the order of the keys' bytes. -/
structure ByKey (α : Type) where
  entries : List (String × α) := []
  deriving DecidableEq

/-- `l.insert k a`: `l`, which is by key and in the order of the keys' bytes, with `a` under `k`, in
place of what was there. -/
def ByKey.insert (l : ByKey α) (k : String) (a : α) : ByKey α :=
  { entries := l.entries.filter (·.1 < k) ++ (k, a) :: l.entries.filter (k < ·.1) }

instance [Lean.ToJson α] : Lean.ToJson (ByKey α) :=
  ⟨fun l => .mkObj (l.entries.map fun (k, a) => (k, Lean.toJson a))⟩
instance [Lean.FromJson α] : Lean.FromJson (ByKey α) := ⟨fun j => do
  let entries ← (← j.getObj?).toList.mapM fun (k, a) => return (k, ← Lean.fromJson? a)
  return { entries }⟩

end Xynolog
