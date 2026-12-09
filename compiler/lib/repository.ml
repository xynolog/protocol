(* Where Protocol's files are, and how a JSON value is spelled as their
   text. *)

let specs = "specs/src"

(* [json] as JavaScript's [JSON.stringify(json, null, 2)] spells what
   [JSON.parse] read: an object's keys like an array index first, in
   ascending order, then the others as written; a number as ECMA-262's
   Number::toString spells it, with an exponent only at 10^21 or more, or
   below 10^-6, in magnitude. Or why it cannot say: a value that is not a
   number, an integer too large for the model, and a key written twice. *)
let canonical (json : Yojson.Safe.t) =
  let out = Buffer.create 65536 in
  let string s =
    Buffer.add_char out '"';
    String.iter
      (fun c ->
        match c with
        | '"' -> Buffer.add_string out "\\\""
        | '\\' -> Buffer.add_string out "\\\\"
        | '\b' -> Buffer.add_string out "\\b"
        | '\012' -> Buffer.add_string out "\\f"
        | '\n' -> Buffer.add_string out "\\n"
        | '\r' -> Buffer.add_string out "\\r"
        | '\t' -> Buffer.add_string out "\\t"
        | c when Char.code c < 0x20 ->
            Buffer.add_string out (Printf.sprintf "\\u%04x" (Char.code c))
        | c -> Buffer.add_char out c)
      s;
    Buffer.add_char out '"'
  in
  (* An array index: a canonical number below 2{^32} - 1. *)
  let index key =
    if
      key = "0"
      || key <> ""
         && key.[0] >= '1'
         && key.[0] <= '9'
         && String.length key <= 10
         && String.for_all (fun c -> c >= '0' && c <= '9') key
    then
      let n = int_of_string key in
      if n < 4294967295 then Some n else None
    else None
  in
  (* A number a table states as it is written, where its exact value
     matters ([`Intlit]): JSON's grammar of a number, which it is printed
     as. *)
  let json_number text =
    let n = String.length text in
    let digits i =
      let j = ref i in
      while !j < n && text.[!j] >= '0' && text.[!j] <= '9' do
        incr j
      done;
      !j
    in
    let i = if n > 0 && text.[0] = '-' then 1 else 0 in
    let whole = digits i in
    let i =
      if whole = i + 1 || (whole > i + 1 && text.[i] <> '0') then whole else -1
    in
    let i =
      if i > 0 && i < n && text.[i] = '.' then
        let f = digits (i + 1) in
        if f > i + 1 then f else -1
      else i
    in
    let i =
      if i > 0 && i < n && (text.[i] = 'e' || text.[i] = 'E') then
        let s =
          if i + 1 < n && (text.[i + 1] = '+' || text.[i + 1] = '-') then i + 2
          else i + 1
        in
        let e = digits s in
        if e > s then e else -1
      else i
    in
    i = n
  in
  (* Number::toString: the fewest digits [s] that read back as [f], [k] of
     them, and [n], where [f] is [s] times 10^(n - k). *)
  let decimal f =
    if not (Float.is_finite f) then Error (Printf.sprintf "the number %h" f)
    else if f = 0. then Ok "0"
    else
      let sign = if f < 0. then "-" else "" and a = Float.abs f in
      let rec fewest p =
        let spelled = Printf.sprintf "%.*e" p a in
        if float_of_string spelled = a || p = 16 then spelled else fewest (p + 1)
      in
      match String.split_on_char 'e' (fewest 0) with
      | [ mantissa; power ] ->
          let s = String.concat "" (String.split_on_char '.' mantissa) in
          let k = String.length s and n = int_of_string power + 1 in
          let zeros count = String.make count '0' in
          Ok
            (sign
            ^
            if k <= n && n <= 21 then s ^ zeros (n - k)
            else if 0 < n && n <= 21 then
              String.sub s 0 n ^ "." ^ String.sub s n (k - n)
            else if -6 < n && n <= 0 then "0." ^ zeros (-n) ^ s
            else
              let e = n - 1 in
              let digits =
                if k = 1 then s
                else String.sub s 0 1 ^ "." ^ String.sub s 1 (k - 1)
              in
              Printf.sprintf "%se%c%d" digits
                (if e < 0 then '-' else '+')
                (abs e))
      | _ -> Error (Printf.sprintf "the number %h" f)
  in
  let rec value depth (json : Yojson.Safe.t) =
    let indent d = Buffer.add_string out (String.make (2 * d) ' ') in
    match json with
    | `Null -> Ok (Buffer.add_string out "null")
    | `Bool b -> Ok (Buffer.add_string out (string_of_bool b))
    | `Int n -> Ok (Buffer.add_string out (string_of_int n))
    | `Intlit n when json_number n -> Ok (Buffer.add_string out n)
    | `Intlit n -> Error ("the number " ^ n)
    | `Float f -> Result.map (Buffer.add_string out) (decimal f)
    | `String s -> Ok (string s)
    | `List [] -> Ok (Buffer.add_string out "[]")
    | `Assoc [] -> Ok (Buffer.add_string out "{}")
    | `List items ->
        Buffer.add_string out "[\n";
        let rec each = function
          | [] -> Ok ()
          | item :: rest ->
              indent (depth + 1);
              Result.bind
                (value (depth + 1) item)
                (fun () ->
                  if rest <> [] then Buffer.add_string out ",\n";
                  each rest)
        in
        Result.map
          (fun () ->
            Buffer.add_char out '\n';
            indent depth;
            Buffer.add_char out ']')
          (each items)
    | `Assoc members -> (
        let keys = List.map fst members in
        match
          List.find_opt
            (fun k -> List.length (List.filter (( = ) k) keys) > 1)
            keys
        with
        | Some key -> Error (Printf.sprintf "the key %S, written twice" key)
        | None ->
            let indexed, named =
              List.partition
                (fun (key, _) -> Option.is_some (index key))
                members
            in
            let members =
              List.sort
                (fun (a, _) (b, _) -> compare (index a) (index b))
                indexed
              @ named
            in
            Buffer.add_string out "{\n";
            let rec each = function
              | [] -> Ok ()
              | (key, item) :: rest ->
                  indent (depth + 1);
                  string key;
                  Buffer.add_string out ": ";
                  Result.bind
                    (value (depth + 1) item)
                    (fun () ->
                      if rest <> [] then Buffer.add_string out ",\n";
                      each rest)
            in
            Result.map
              (fun () ->
                Buffer.add_char out '\n';
                indent depth;
                Buffer.add_char out '}')
              (each members))
  in
  Result.map (fun () -> Buffer.contents out ^ "\n") (value 0 json)

(* Each file of [values], paths, and its text, as [canonical] spells its
   value; or each file whose value it cannot spell. *)
let spelled values =
  let unspellable file what =
    {
      Decode.file;
      pointer = "";
      message = Printf.sprintf "holds %s, which the printer cannot spell" what;
    }
  in
  List.fold_right
    (fun (file, value) rest ->
      match (canonical value, rest) with
      | Ok text, Ok others -> Ok ((file, text) :: others)
      | Ok _, Error errors -> Error errors
      | Error what, Ok _ -> Error [ unspellable file what ]
      | Error what, Error errors -> Error (unspellable file what :: errors))
    values (Ok [])
