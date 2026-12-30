import Lean
import Xynolog.Steward.Lacking

/-! A rule, and a definition of a word, as it is written, read as the Steward has it. -/

open Lean Meta Elab Term

namespace Xynolog.Steward

/-- What a rule says, and what it is called. -/
structure Implication where
  name : String
  «where» : List StewardRulePart
  holds : StewardRuleHolds

/-- The rule that says so and, where that isn't so, asks for a job of what must hold, for the creator
of `for_`. -/
def Implication.asks (i : Implication) (jobType : JobType) (yields : Option JobYield)
    (for_ : String) (retry : StewardRuleRetry) : StewardRule :=
  { i with make := { jobType, yields, of := i.holds.of }, «for» := { of := [for_] }, retry }

/-- `resourceText` as Protocol has it: `resource-text`. -/
def hyphened (name : String) : String :=
  "".intercalate (name.toList.map fun c => if c.isUpper then s!"-{c.toLower}" else s!"{c}")

partial def conjuncts (e : Expr) : List Expr :=
  match e.and? with
  | some (a, b) => conjuncts a ++ conjuncts b
  | none => [e]

/-- A word, and what it is said of. A variable that nobody writes, for the record itself, is none. -/
def said (e : Expr) : MetaM (Name × TSyntax `term) := do
  let .const word _ := e.getAppFn | throwError "{e} is no word"
  let of_ ← e.getAppArgs.filterMapM fun a => do
    let .fvar id := a | return none
    let its ← id.getDecl
    return if its.binderInfo.isInstImplicit then none else some its.userName.toString
  return (word, quote of_.toList)

/-- The word as the Steward has it. -/
def named (word : Name) : TSyntax `term := quote (hyphened word.getString!)

/-- What a proposition says: the parts of what it is about, and what must then be so. -/
def implication (says : Expr) : MetaM (TSyntax `term × Name × TSyntax `term) :=
  forallTelescope says fun variables holds => do
    let some about := variables.back? | throwError "{says} is about nothing"
    let parts ← (conjuncts (← inferType about)).toArray.mapM fun e => do
      let (word, of_) ← said ((e.not?).getD e)
      if e.not?.isSome then `({ not := some true, word := $(named word), of := $of_ })
      else `({ word := $(named word), of := $of_ })
    return (← `([$parts,*]), ← said holds)

/-- `implication% rule`: what the proposition `rule` says, of its words and its variables. -/
elab "implication% " rule:ident : term => do
  let name ← realizeGlobalConstNoOverload rule
  let read ← lambdaTelescope (← getConstInfoDefn name).value fun _ body => do
    let (parts, word, of_) ← implication body
    `(({ name := $(named name), «where» := $parts
         holds := { word := $(named word), of := $of_ } } : Implication))
  elabTerm read none

/-- `definition% word`: the ways for `word` to be so, as it is defined. -/
elab "definition% " word:ident : term => do
  let name ← realizeGlobalConstNoOverload word
  let ways ← (← getConstInfoInduct name).ctors.toArray.mapM fun way => do
    let (parts, _, of_) ← implication (← getConstInfoCtor way).type
    return (of_, ← `({ name := $(named way), «where» := $parts }))
  let some (of_, _) := ways[0]? | throwError "{name} is never so"
  let ways := ways.map (·.2)
  elabTerm (← `(({ word := $(named name), of := $of_, ways := [$ways,*] } : StewardDefinition))) none

end Xynolog.Steward
