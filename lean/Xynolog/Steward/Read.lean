import Lean
import Xynolog.Steward.Lacking

/-! A rule as it is written, read as the Steward has it. -/

open Lean Meta Elab Term

namespace Xynolog.Steward

/-- What a rule says, and what it is called. -/
structure Implication where
  name : String
  «where» : List StewardRuleWhere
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

/-- `implication% rule`: what the proposition `rule` says, of its words and its variables. -/
elab "implication% " rule:ident : term => do
  let name ← realizeGlobalConstNoOverload rule
  let read ← lambdaTelescope (← getConstInfoDefn name).value fun _ body =>
    forallTelescope body fun variables holds => do
      let some about := variables.back? | throwError "{name} is about nothing"
      let word (e : Expr) : MetaM (TSyntax `term × TSyntax `term) := do
        let .const word _ := e.getAppFn | throwError "{e} is no word"
        let of_ ← (e.getAppArgs.filter variables.contains).mapM fun a =>
          return toString (← a.fvarId!.getUserName)
        return (mkIdent (`Xynolog.StewardWord ++ .mkSimple word.getString!), quote of_.toList)
      let parts ← (conjuncts (← inferType about)).toArray.mapM fun e => do
        let (word, of_) ← word ((e.not?).getD e)
        if e.not?.isSome then `({ not := some true, word := $word, of := $of_ })
        else `({ word := $word, of := $of_ })
      let (word, of_) ← word holds
      `(({ name := $(quote (hyphened name.getString!)), «where» := [$parts,*]
           holds := { word := $word, of := $of_ } } : Implication))
  elabTerm read none

end Xynolog.Steward
