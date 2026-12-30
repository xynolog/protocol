import Breaks.Places

/-! How a case is found that shows a way to be wrong: near one that is written, and as short as it
can be. And how one is written, as OCaml. -/

open Lean (Json)
open Xynolog

/-! ### Near what is written -/

def without (member : String) : Json → Json
  | .obj members => .obj (members.erase member)
  | j => j

/-- `j` with less in it: without one member, or one thing of a list, wherever that is. A list keeps
one, for no type says which may have none. -/
partial def lessOf : Json → List Json
  | j@(.obj members) => members.toList.flatMap fun (member, value) =>
      without member j :: (lessOf value).map (j.setObjVal! member)
  | .arr items =>
      let items := items.toList
      items.zipIdx.flatMap fun (item, i) =>
        (if items.length > 1 then [.arr (items.eraseIdx i).toArray] else []) ++
          (lessOf item).map fun less => .arr (items.set i less).toArray
  | _ => []

/-- `text`, where it is a DID or a place, with one of its parts twice, and a place as another
scheme's. -/
def respelled (text : String) : List String :=
  let twice (by_ : String) (parts : List String) :=
    parts.zipIdx.map fun (part, i) => by_.intercalate (parts.insertIdx i part)
  if text.startsWith "did:" then twice ":" (text.splitOn ":")
  else if text.startsWith "file://" then ["https://" ++ (text.drop 7).toString]
  else []

/-- `j` with a member, or a thing of a list, otherwise: as one of `others` has it, or respelled. -/
partial def otherwise (others : List Json) : Json → List Json
  | j@(.obj members) =>
      (others.flatMap fun
        | .obj theirs => theirs.toList.filterMap fun (member, value) =>
            if members.get? member == some value then none else some (j.setObjVal! member value)
        | _ => []) ++
      members.toList.flatMap fun (member, value) =>
        (otherwise (others.filterMap (·.getObjVal? member |>.toOption)) value).map
          (j.setObjVal! member)
  | .arr items =>
      let items := items.toList
      let theirs := (others.flatMap fun | .arr items => items.toList | _ => []).eraseDups
      items.zipIdx.flatMap fun (item, i) =>
        (theirs ++ otherwise theirs item).map fun other => .arr (items.set i other).toArray
  | .str text => (respelled text).map .str
  | _ => []

/-- An event without what its place in a stream gives it. -/
def act (event : Json) : Json :=
  at_ "payload" (without "conversationId") <|
    ["id", "timestamp", "metadata", "resourceId", "version"].foldl (fun j m => without m j) event

def typeOf (event : Json) : Option String := (event.getObjValAs? String "type").toOption

/-- An event of number `number`, from `act`, at the moment `moment`: of whose stream it is, it does not
say. -/
def placed (moment : Json) (number : Nat) (act : Json) : Json :=
  (((act.setObjVal! "id" "").setObjVal! "timestamp" moment).setObjVal! "version" 1).setObjVal!
    "metadata" (Json.mkObj [("sequenceNumber", Lean.toJson number)])

/-- `event`, as one of the conversation `id`. -/
def ofConversation (id : String) (event : Json) : Json :=
  match event.getObjVal? "payload" with
  | .ok payload@(.obj _) => event.setObjVal! "payload" (payload.setObjVal! "conversationId" id)
  | _ => event

/-! ### What shows a way to be wrong -/

/-- `a`, as short as it can be while it is still `so`. `less a` is each that is a little shorter. -/
partial def shortest (less : α → List α) (so : α → Bool) (a : α) : α :=
  match (less a).find? so with
  | some a => shortest less so a
  | none => a

/-- One for each of `places` that one near `all` shows, and near those found so. -/
partial def find (near : α → List α) (shows : List Nat → α → List Nat)
    (shorter : (α → Bool) → α → α) (places : List Nat) (all : List α) : List α :=
  let (left, found) := all.foldl (init := (places, [])) fun so_ a =>
    if so_.1.isEmpty then so_ else (near a).foldl (init := so_) fun (left, found) a =>
      if left.isEmpty then (left, found) else
      let shown := shows left a
      (left.filter (!shown.contains ·),
        found ++ shown.map fun place => shorter (fun a => (shows [place] a) == [place]) a)
  if left.isEmpty || found.isEmpty then found else found ++ find near shows shorter left found

/-- As few of `all` as show what they all do, each with which places it is there for. -/
partial def fewest (shows : List Nat → α → List Nat) (places : List Nat) (all : List α) :
    List (α × List Nat) :=
  let best := all.foldl (init := none) fun (best : Option (α × List Nat)) a =>
    let shown := shows places a
    if shown.length > (best.map (·.2.length)).getD 0 then some (a, shown) else best
  match best with
  | none => []
  | some (a, shown) => (a, shown) :: fewest shows (places.filter (!shown.contains ·)) all

/-! ### What nothing notices -/

/-- Of the ways to be wrong, by the number of its place, those that nothing by hand notices. `unseen`
has those that nothing can, by their text, and why. -/
structure Unnoticed where
  numbered : List (Way × Nat)
  /-- Those that a case is to be found for. -/
  open_ : List Nat
  /-- What `unseen` has, and something notices or is no such way. -/
  stale : List String

def unnoticed (ways : List Way) (unseen : List (String × String)) (notices : Nat → Bool) :
    Unnoticed :=
  let numbered := ways.zipIdx 1
  let left := numbered.filter fun (_, place) => !notices place
  { numbered
    open_ := (left.filter fun (way, _) => !unseen.any (·.1 = way.text)).map (·.2)
    stale := (unseen.map (·.1)).filter fun text => !left.any (·.1.text = text) }

def Unnoticed.named (all : Unnoticed) (places : List Nat) : List Way :=
  all.numbered.filterMap fun (way, place) => if places.contains place then some way else none

/-- How many of the ways the cases by hand notice. -/
def Unnoticed.noticed (all : Unnoticed) (unseen : List (String × String)) : Nat :=
  all.numbered.length - all.open_.length - unseen.length

/-- Says what is wrong with `table`, and whether anything is. `left` has the places that nothing found
shows, `rows` what Lean writes, and a `thing` is what a case is found among. -/
def Unnoticed.wrong (all : Unnoticed) (thing table : String) (left : List Nat)
    (rows written : List Json) : IO Bool := do
  for way in all.named left do
    IO.eprintln s!"{way.text}: no case notices, and Lean finds no {thing} that shows it. Write a case \
      that does, or say in `unseen` why no {thing} can"
  for text in all.stale do
    IO.eprintln s!"{text}: `unseen` says that no {thing} shows it, and a case does, or there is no \
      such way"
  let same := written.map Json.compress = rows.map Json.compress
  if !same then IO.eprintln s!"{table} is not what Lean writes: see lean/README.md"
  return !left.isEmpty || !all.stale.isEmpty || !same

/-! ### What is written -/

/-- `n` in `width` digits. -/
def digits (width n : Nat) : String :=
  let digits := toString n
  "".pushn '0' (width - digits.length) ++ digits

/-- The id of the event `i` of the case `number`, of those that Lean writes. -/
def eventId (number i : Nat) : String :=
  s!"00000000-0000-4000-9000-{digits 12 (number * 1000 + i + 1)}"

/-- Why a case is there: what it shows. -/
def whyShown (shown : List Way) : String :=
  "something else comes of " ++ ", or of ".intercalate (shown.map Way.text)

partial def ocaml : Json → String
  | .null => "`Null"
  | .bool b => s!"`Bool {b}"
  | .num n => if n.exponent = 0 then s!"`Int ({n})" else s!"`Float ({n})"
  | .str s => "`String " ++ (Json.str s).compress
  | .arr items => "`List [" ++ "; ".intercalate (items.toList.map ocaml) ++ "]"
  | .obj members => "`Assoc [" ++ "; ".intercalate (members.toList.map fun (member, value) =>
      "(" ++ (Json.str member).compress ++ ", " ++ ocaml value ++ ")") ++ "]"

def quoted (text : String) : String := (Json.str text).compress
def listOf (each : α → String) (l : List α) : String := "[" ++ "; ".intercalate (l.map each) ++ "]"
