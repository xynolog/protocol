(* json/binary-cases.json states the text a Binary is held as in JSON: the
   base64 of its bytes, as RFC 4648 section 4 writes it. Each case with bytes
   is read as those bytes, which are written as its text; each case without
   is a text that no bytes are written as, and so is refused. *)

let file = "json/binary-cases.json"

let alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

(* The text bytes are written as: each three bytes as four characters, and a
   last one or two padded with [=] to four. *)
let written bytes =
  let length = String.length bytes in
  let byte i = if i < length then Char.code bytes.[i] else 0 in
  String.concat ""
    (List.init
       ((length + 2) / 3)
       (fun group ->
         let first = group * 3 in
         let bits =
           (byte first lsl 16) lor (byte (first + 1) lsl 8) lor byte (first + 2)
         in
         String.init 4 (fun k ->
             if first + k > length then '='
             else alphabet.[(bits lsr (18 - (6 * k))) land 63])))

(* The bytes a text is read as: those written as exactly that text, or none. *)
let read text =
  let length = String.length text in
  let pads =
    if length >= 2 && String.sub text (length - 2) 2 = "==" then 2
    else if length >= 1 && text.[length - 1] = '=' then 1
    else 0
  in
  let body = String.sub text 0 (length - pads) in
  let bytes = Buffer.create length in
  let rec take bits count i =
    if i = String.length body then Some (Buffer.contents bytes)
    else
      match String.index_opt alphabet body.[i] with
      | None -> None
      | Some value ->
          let bits = (bits lsl 6) lor value and count = count + 6 in
          if count >= 8 then (
            Buffer.add_char bytes (Char.chr ((bits lsr (count - 8)) land 255));
            take (bits land ((1 lsl (count - 8)) - 1)) (count - 8) (i + 1))
          else take bits count (i + 1)
  in
  Option.bind (take 0 0 0) (fun bytes ->
      if written bytes = text then Some bytes else None)

let of_hex hex =
  String.split_on_char ' ' hex
  |> List.filter (( <> ) "")
  |> List.map (fun pair -> Char.chr (int_of_string ("0x" ^ pair)))
  |> List.to_seq |> String.of_seq

let to_hex bytes =
  String.concat " "
    (List.map
       (fun c -> Printf.sprintf "%02x" (Char.code c))
       (List.of_seq (String.to_seq bytes)))

let shown = function Some bytes -> to_hex bytes | None -> "refused"

let refusals (table : Tables.Json_binary_cases.t) =
  List.concat
    (List.mapi
       (fun i (case : Tables.Json_binary_cases.cases_item) ->
         let stated = Option.map of_hex case.bytes in
         let found = read case.text in
         if found = stated then []
         else
           [
             {
               Decode.file;
               pointer = Printf.sprintf "/cases/%d" i;
               message =
                 Printf.sprintf "%S is %s by RFC 4648, where the case says %s"
                   case.text
                   (match found with
                   | Some bytes -> "read as " ^ to_hex bytes
                   | None -> "refused")
                   (shown stated);
             };
           ])
       table.cases)
