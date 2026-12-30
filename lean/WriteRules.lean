import Xynolog.Steward.Rules

/-! `lake exe rules`: definitions/tables/steward/rules.ml, as Lean writes it. -/

open Lean (Json toJson)
open Xynolog Xynolog.Steward

def quoted (text : String) : String := (Json.str text).compress

def listed (items : List String) : String := "[" ++ "; ".intercalate items ++ "]"

/-- A word of an enum, as its constructor in OCaml. -/
def constructor [Words α] [DecidableEq α] (a : α) : String :=
  match toJson a with
  | .str word => ("_".intercalate (word.splitOn "-")).capitalize
  | _ => ""

def variables (of_ : List String) : String := s!"of_ = {listed (of_.map quoted)}"

def parts (parts : List StewardRulePart) : String :=
  listed (parts.map fun part =>
    s!"\{ not = {if part.not = some true then "Some ()" else "None"}; \
      word = {quoted part.word}; {variables part.of} }")

def definition (its : StewardDefinition) : String :=
  let way (way : StewardDefinitionWays) :=
    s!"\{ name = {quoted way.name}; where = {parts way.where} }"
  s!"\{ word = {quoted its.word}; {variables its.of}; ways = {listed (its.ways.map way)} }"

def ocaml (rule : StewardRule) : String :=
  let yields := match rule.make.yields with
    | some yields => s!"Some {constructor yields}"
    | none => "None"
  s!"\{ name = {quoted rule.name};
    where = {parts rule.where};
    holds = \{ word = {quoted rule.holds.word}; {variables rule.holds.of} };
    make = \{ job_type = {constructor rule.make.jobType}; yields = {yields}; \
      {variables rule.make.of} };
    for_ = \{ {variables rule.for.of} };
    retry = \{ count = {rule.retry.count}; every_ms = {rule.retry.everyMs} } }"

def main : IO Unit := IO.print s!"(* Lean writes this (lean/WriteRules.lean), and nobody else does. *)

open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Steward_rules

let v =
  Author.table \"steward\" \"rules\" ~stamp
    \{ comment = \"The rules by which the Steward asks for jobs (STEWARD.md § The rules). A rule is \
an implication and what makes its conclusion so: wherever `where` is so, `holds` must be, and where \
it is not, `make` is asked for. Each is whole, and knows of no other. Its words are the facts of \
definitions/tables/steward/words.ml, and those that are defined here, by the ways for each to be so. \
STEWARD.md shows each rule and each definition as it is printed from here, and the compiler refuses a \
page that shows it otherwise. The Steward carries out what is here, and knows no rule and no word \
that is defined by its name.\";
      definitions = {listed (definitions.map definition)};
      rules = {listed (rules.map (ocaml ·.rule))};
      pause_after_count = {pauseAfterCount} }
"
