(* What Lean's notation asks of a name. Protocol has no Lean: these are its
   rules as its reference states them, and nothing checks them against it. *)

(* The words Lean keeps for itself, of those a name of Protocol's could be. *)
let reserved =
  [
    "abbrev";
    "at";
    "axiom";
    "by";
    "calc";
    "class";
    "def";
    "deriving";
    "do";
    "else";
    "end";
    "example";
    "export";
    "extends";
    "finally";
    "for";
    "from";
    "fun";
    "have";
    "if";
    "import";
    "in";
    "include";
    "infix";
    "instance";
    "let";
    "macro";
    "match";
    "mutual";
    "namespace";
    "notation";
    "omit";
    "opaque";
    "open";
    "partial";
    "postfix";
    "prefix";
    "private";
    "protected";
    "public";
    "section";
    "show";
    "structure";
    "suffices";
    "syntax";
    "then";
    "theorem";
    "universe";
    "unless";
    "unsafe";
    "variable";
    "where";
    "while";
    "with";
  ]

(* [name] as an identifier: in guillemets, as Lean writes one it would not
   otherwise take. *)
let identifier name =
  let plain =
    name <> ""
    && String.for_all
         (function
           | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '_' -> true | _ -> false)
         name
    && not (List.mem name reserved)
  in
  if plain then name else "«" ^ name ^ "»"

(* A name of words joined by hyphens or colons, as [mark:body-updated] is, as
   one identifier: [markBodyUpdated]. *)
let camel name =
  match
    List.concat_map (String.split_on_char '-') (String.split_on_char ':' name)
  with
  | first :: rest ->
      identifier
        (String.concat "" (first :: List.map String.capitalize_ascii rest))
  | [] -> identifier name

(* A member within a member, each an identifier. *)
let path member =
  String.concat "." (List.map identifier (String.split_on_char '.' member))
