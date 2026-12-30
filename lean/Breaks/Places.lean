import Lean
import Printed.Events

/-! Rules that are broken in one place, to see whether a case notices.

`copied` reads files of Lean's and writes them again where it stands, with a switch at each place
that could be otherwise: a member that is set, a condition, what a list is done with. So every
way to be wrong is in one program that is built once, and `Broken` says which is so. -/

open Lean Elab Command

namespace Xynolog

/-- Which place is broken: none, where it is 0. -/
class Broken where
  place : Nat
def broken [b : Broken] (place : Nat) : Bool := b.place == place

/-- A way to be wrong. -/
structure Way where
  /-- The declaration that has the place. -/
  of_ : String
  /-- How it is broken, and where in it. -/
  says : String

/-- What is wrong, and where. -/
def Way.text (way : Way) : String :=
  let of_ := if way.of_.startsWith "Xynolog." then (way.of_.drop 8).toString else way.of_
  of_ ++ (if way.says.startsWith "at " then ", " else " ") ++ way.says

/-- Another than `a`, or none where there may be none. -/
class Other (α : Type) where
  other : α → α
instance : Other String := ⟨(· ++ "?")⟩
instance : Other Nat := ⟨(· + 1)⟩
instance : Other Int := ⟨(· + 1)⟩
instance : Other Bool := ⟨(!·)⟩
instance : Other (Option α) := ⟨fun _ => none⟩
instance : Other (List α) := ⟨fun _ => []⟩

instance : Other Raw := ⟨fun _ => ⟨"null"⟩⟩
instance : Other ResourceAtChecksum := ⟨fun r => { r with resourceId := r.resourceId ++ "?" }⟩
instance : Other Agent := ⟨fun
  | .agentPerson { «@id», .. } => .agentSoftware { «@id» }
  | .agentSoftware { «@id», .. } => .agentPerson { «@id» }⟩
/-- Of a few words, one is another's. -/
instance (priority := low) [Words α] [DecidableEq α] : Other α :=
  ⟨fun a => ((Words.words.find? (·.2 ≠ a)).map (·.2)).getD a⟩

/-- `a`, or where the place is broken another. -/
def orOther [Broken] [Other α] (place : Nat) (a : α) : α :=
  if broken place then Other.other a else a
/-- `right`, or where the place is broken `wrong`. -/
def orElse [Broken] (place : Nat) (wrong right : α) : α := if broken place then wrong else right

end Xynolog

/-! What a list could be done with by mistake. -/
def List.keepAll (l : List α) (a : α) : List α := l ++ [a]
def List.changeAll (l : List α) (_ : κ) (f : α → α) : List α := l.map f
def List.keepNone (_ : List α) (_ : κ) : List α := []

namespace Xynolog

/-- A place's declaration and, of a `match`, its alternative. -/
structure Where where
  of_ : Name
  at_ : Option String := none

abbrev Breaking := StateRefT (Array Way) CommandElabM

/-- `stx` as it is written, on one line. -/
def written (stx : Syntax) : String :=
  let all := (stx.getSubstring?.map (·.toString)).getD ""
  " ".intercalate (((all.splitOn "\n").flatMap (·.splitOn " ")).filter (· ≠ ""))

/-- The number of a place, which `says` how it is broken. -/
def way (here : Where) (says : String) : Breaking (TSyntax `term) := do
  let at_ := (here.at_.map (s!"at `{·}`, ")).getD ""
  modify (·.push { of_ := here.of_.toString, says := at_ ++ says })
  return quote (← get).size

def comparisons : List Name :=
  [`«term_=_», `«term_≠_», `«term_<_», `«term_≤_», `«term_∈_», `«term_∉_»]

/-- Whether `stx` compares, so that it is broken there. -/
def compares (stx : Syntax) : Bool := (stx.find? (comparisons.contains ·.getKind)).isSome

/-- What a list is done with, and what could be taken for it. -/
def instead : List (String × List String) := [
  ("keepFirst", ["keepLast", "keepAll"]), ("keepLast", ["keepFirst", "keepAll"]),
  ("change", ["changeAll"]), ("remove", ["keepNone"])]

/-- `asked`, but always so in one place and never in another. It is written without parentheses,
which a `·` of `asked` would be taken to be of. -/
def ofThese (always never asked : TSyntax `term) : Breaking (TSyntax `term) := do
  let one ← `(broken $always ∨ $asked)
  `($one ∧ ¬ broken $never)

/-- What a command needs, where nothing comes of it but whether it is so. -/
def needs : List Name := [`need, `needBegun, `needTurn, `needOpen, `needShown]

/-- The ways a call is broken: `stx` as it is written, and `inner` with a switch at each place in it. -/
def breakCall (here : Where) (stx inner : Syntax) : Breaking Syntax := do
  let name := stx[0].getId
  let argument : TSyntax `term := ⟨inner[1][0]⟩
  let whole : TSyntax `term := ⟨inner⟩
  if name == `guard then
    let n ← way here s!"without `{written stx}`"
    return ← `(guard (broken $n ∨ $argument))
  if needs.contains name then
    let n ← way here s!"without `{written stx}`"
    return ← `(orElse $n (.ok ()) $whole)
  if [`orNone, `showText].contains name then
    let n ← way here s!"with `{written stx[1]}` alone for `{written stx}`"
    return ← `(orElse $n $argument $whole)
  if let .str front last := name then
    if let some others := instead.lookup last then
      return ← others.foldlM (init := inner) fun all other => do
        let n ← way here s!"with `{other}` for `{last}` in `{written stx}`"
        let wrong : TSyntax `term := ⟨inner.setArg 0 (mkIdent (.str front other))⟩
        let all : TSyntax `term := ⟨all⟩
        `(orElse $n $wrong $all)
  return inner

/-- Whether the command can be refused at `item`, of a `do`. -/
def refuses (item : Syntax) : Bool :=
  (item.find? fun stx => stx.isIdent &&
    match stx.getId with
    | .str _ last => last.startsWith "need" || last = "throw"
    | _ => false).isSome

/-- What `item`, of a `do`, needs, where that is all it says. -/
def needOf (item : Syntax) : Option (TSyntax `term) :=
  if item[0].isOfKind ``Parser.Term.doExpr && item[0][0].isOfKind ``Parser.Term.app
      && needs.contains item[0][0][0].getId then some ⟨item[0][0]⟩ else none

/-- What `item`, of a `do`, gives a name to. -/
def bound (item : Syntax) : Option Name :=
  if item[0].isOfKind ``Parser.Term.doLetArrow then
    (item.find? (·.isOfKind ``Parser.Term.doIdDecl)).map (·[0].getId) else none

/-- The steps of a `do`: `items` as they are written, and `inner` with a switch at each place in them.
Where one that can refuse comes before one that needs, there is a switch between which is first. -/
def breakOrder (here : Where) (items inner : Array Syntax) : Breaking (Array Syntax) := do
  let mut all := #[]
  for i in [0:items.size] do
    if let some needed := items[i + 1]? >>= needOf then
      let one := items[i]!
      let itsOwn := (bound one).any fun name => (needed.raw.find? (·.getId == name)).isSome
      if refuses one && !itsOwn then
        let n ← way here s!"with `{written needed}` looked at before `{written one}`"
        let first ← `(orElse $n $needed (.ok ()))
        all := all.push (.node .none ``Parser.Term.doSeqItem
          #[.node .none ``Parser.Term.doExpr #[first], mkNullNode])
    all := all.push inner[i]!
  return all

/-- `stx`, with a switch at each place. -/
partial def breakIn (here : Where) (stx : Syntax) : Breaking Syntax := do
  let within (stx : Syntax) : Breaking Syntax := do
    match stx with
    | .node info kind args => return .node info kind (← args.mapM (breakIn here))
    | _ => return stx
  let kind := stx.getKind
  if kind == ``Parser.Term.matchAlt then
    let here := { here with at_ := here.at_ <|> written stx[1] }
    return stx.setArg 3 (← breakIn here stx[3])
  if kind == ``Parser.Term.doSeqIndent then
    let items := stx[0].getArgs
    return stx.setArg 0 (stx[0].setArgs (← breakOrder here items (← items.mapM (breakIn here))))
  if kind == ``Parser.Term.namedArgument && stx[1].getId != `init then
    let n ← way here s!"with another `{stx[1].getId}` than `{written stx[3]}`"
    return stx.setArg 3 (← `(orOther $n $(⟨← breakIn here stx[3]⟩)))
  if kind == ``Parser.Term.structInst then
    let sources := stx[1][0].getSepArgs
    let fields ← stx[2][0].getArgs.mapM fun field => do
      if !field.isOfKind ``Parser.Term.structInstField || field[1].getNumArgs = 0 then return field
      let member := written field[0]
      let given := field[1][2]
      let value : TSyntax `term := ⟨given[2]⟩
      if ["[]", "{}"].contains (written value) then return field
      let inner : TSyntax `term := ⟨← breakIn here value⟩
      let value ← match sources[0]? with
        | none => do
          let n ← way here s!"with another `{member}` than `{written value}`"
          `(orOther $n $inner)
        | some source => do
          let n ← way here s!"without `{member} := {written value}`"
          let path := field[0][0].getId.components
          let kept ← path.foldlM (init := (⟨source⟩ : TSyntax `term)) fun all part =>
            `($(all).$(mkIdent part))
          `(orElse $n $kept $inner)
      return field.setArg 1 (field[1].setArg 2 (given.setArg 2 value))
    return stx.setArg 2 (stx[2].setArg 0 (stx[2][0].setArgs fields))
  if comparisons.contains kind then
    let inner : TSyntax `term := ⟨← within stx⟩
    let always ← way here s!"with `{written stx}` always so"
    let never ← way here s!"with `{written stx}` never so"
    return ← ofThese always never inner
  if kind == ``termIfThenElse then
    let stx' ← within stx
    if compares stx[1] then return stx'
    let always ← way here s!"with `{written stx[1]}` always so"
    let never ← way here s!"with `{written stx[1]}` never so"
    return stx'.setArg 1 (← ofThese always never ⟨stx'[1]⟩)
  if let some always := [(`«term_∧_», true), (`«term_&&_», true), (`«term_∨_», false),
      (`«term_||_», false)].lookup kind then
    let side (stx : Syntax) : Breaking (TSyntax `term) := do
      let inner : TSyntax `term := ⟨← breakIn here stx⟩
      if compares stx then return inner
      if always then
        let n ← way here s!"with `{written stx}` always so"
        `(broken $n ∨ $inner)
      else
        let n ← way here s!"with `{written stx}` never so"
        `(¬ broken $n ∧ $inner)
    return ← if always then do `($(← side stx[0]) ∧ $(← side stx[2]))
      else do `($(← side stx[0]) ∨ $(← side stx[2]))
  if kind == `«term_<|_» && stx[0].getId == `showText then
    let inner ← within stx
    let n ← way here "without `showText`"
    return ← `(orElse $n $(⟨inner[2]⟩) $(⟨inner⟩))
  if kind == `«term_++_» then
    let inner ← within stx
    let n ← way here s!"with `{written stx}` the other way round"
    let one : TSyntax `term := ⟨inner[0]⟩
    let other : TSyntax `term := ⟨inner[2]⟩
    return ← `(orElse $n ($other ++ $one) ($one ++ $other))
  if kind == ``Parser.Term.app && stx[0].isIdent then return ← breakCall here stx (← within stx)
  if stx.isIdent && [`true, `false].contains stx.getId then
    let n ← way here s!"with `{!(stx.getId == `true)}` for `{stx.getId}`"
    let value : TSyntax `term := ⟨stx⟩
    return ← `(orOther $n $value)
  within stx

/-- `stx`, with a switch at each place where it is a definition. -/
def breakCommand (stx : Syntax) : Breaking Syntax := do
  unless stx.isOfKind ``Parser.Command.declaration do return stx
  unless stx[1].isOfKind ``Parser.Command.definition do return stx
  let name := stx[1][1][0].getId
  let here ← getCurrNamespace
  let of_ := if (`_root_).isPrefixOf name then name.replacePrefix `_root_ .anonymous
    else here ++ name
  return stx.setArg 1 (stx[1].setArg 3 (← breakIn { of_ } stx[1][3]))

/-- Elaborates here each command of `file` but its imports, changed so. -/
partial def eachCommand (file : String) (change : Syntax → Breaking Syntax) : Breaking Unit := do
  let source ← IO.FS.readFile file
  let input := Parser.mkInputContext source file
  let (_, state, messages) ← Parser.parseHeader input
  let rec go (state : Parser.ModuleParserState) (messages : MessageLog) : Breaking Unit := do
    let scope := (← getThe Command.State).scopes.head!
    let (stx, state, messages) := Parser.parseCommand input
      { env := ← getEnv, options := scope.opts, currNamespace := scope.currNamespace,
        openDecls := scope.openDecls } state messages
    if messages.hasErrors then throwError "{file} cannot be read"
    if Parser.isTerminalCommand stx then return
    let stx ← change stx
    withReader ({ · with fileName := file, fileMap := input.fileMap }) (elabCommand stx)
    go state messages
  go state messages

/-- `copied "A.lean" then "B.lean" as ways`: what A and B say, as if it were written here, with a
switch at each place of A. `ways` has them: the first is place 1. -/
elab "copied " broken:str* " then " whole:str* " as " all:ident : command => do
  let ((), ways) ← (do
    for file in broken do eachCommand file.getString breakCommand
    for file in whole do eachCommand file.getString pure).run #[]
  let ways ← ways.mapM fun { of_, says } => `({ of_ := $(quote of_), says := $(quote says) })
  elabCommand (← `(def $(mkIdent (`_root_ ++ all.getId)) : List Way := [$ways,*]))

end Xynolog
