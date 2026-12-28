(* A range of a representation's bytes, as contract/TRANSPORT-HTTP.md § A
   range of a resource's bytes says each `Range` is answered. The stand-in
   Archivist answers by [asked]. Both suites put [cases] and [large_cases] to
   a server and hold its answers by [holds]; the harness's own cases hold
   [asked] to them. *)

type answer =
  | Whole
  | Part of int * int  (** The first byte and the last, counted from 0. *)
  | Not_satisfiable

(* [length] bytes that repeat at no distance, so a range cut at another place
   is other bytes. *)
let bytes_of length =
  String.concat ""
    (List.init (length / 32) (fun i ->
         Digestif.SHA256.(to_raw_string (digest_string (string_of_int i)))))

let bytes = bytes_of 1024

(* More than a service reads of a file, or sends, at once. *)
let large = lazy (bytes_of (4 * 1024 * 1024))
let range why text answer = (why, [ ("range", text) ], answer)

(* Reads of [bytes]: why each is made, the headers it carries, and what it
   is answered. *)
let cases =
  let with_validator why text validator =
    (why, [ ("range", text); ("if-range", validator) ], Whole)
  in
  let etag = {|"an-entity-tag"|} in
  [
    ("no range", [], Whole);
    range "the first two bytes" "bytes=0-1" (Part (0, 1));
    range "bytes in the middle" "bytes=100-199" (Part (100, 199));
    range "the last byte" "bytes=1023-1023" (Part (1023, 1023));
    range "all from the first on" "bytes=0-" (Part (0, 1023));
    range "all from the middle on" "bytes=512-" (Part (512, 1023));
    range "the last 24" "bytes=-24" (Part (1000, 1023));
    range "a range that ends past the end" "bytes=1000-5000" (Part (1000, 1023));
    range "more of the last than there are" "bytes=-5000" (Part (0, 1023));
    range "a last position past 64 bits" "bytes=0-99999999999999999999"
      (Part (0, 1023));
    range "a count past 64 bits" "bytes=-99999999999999999999" (Part (0, 1023));
    range "positions with zeros before them" "bytes=0008-10" (Part (8, 10));
    range "the unit in capitals" "BYTES=0-1" (Part (0, 1));
    range "all from the end on" "bytes=1024-" Not_satisfiable;
    range "a range past the end" "bytes=2000-3000" Not_satisfiable;
    range "a first position past 64 bits" "bytes=99999999999999999999-"
      Not_satisfiable;
    range "the last 0" "bytes=-0" Not_satisfiable;
    range "two ranges" "bytes=0-1,4-5" Whole;
    range "a range that ends before it begins" "bytes=5-2" Whole;
    range "one past the end that ends before it begins" "bytes=5000-2000" Whole;
    range "one past 64 bits that ends before it begins"
      "bytes=99999999999999999999-99999999999999999998" Whole;
    range "neither a position nor a count" "bytes=-" Whole;
    range "a unit alone" "bytes=" Whole;
    range "a space before the range" "bytes= 0-1" Whole;
    range "an empty element after the range" "bytes=0-1," Whole;
    range "no unit" "0-1" Whole;
    range "a position with a sign" "bytes=+0-1" Whole;
    range "positions in hexadecimal" "bytes=0x0-0x1" Whole;
    range "another unit" "items=0-1" Whole;
    with_validator "a range beside an entity tag" "bytes=0-1" etag;
    with_validator "a range beside a date" "bytes=0-1"
      "Thu, 24 Dec 2026 00:00:00 GMT";
    with_validator "a range past the end beside an entity tag" "bytes=2000-"
      etag;
    ("an entity tag alone", [ ("if-range", etag) ], Whole);
  ]

(* Reads of [large], alike: each is answered in many parts, and begins and
   ends within one. *)
let large_cases =
  [
    ("all of a large one", [], Whole);
    range "a million bytes and more in the middle" "bytes=1000001-2100001"
      (Part (1_000_001, 2_100_001));
    range "all but the first 100,001" "bytes=100001-"
      (Part (100_001, 4_194_303));
    range "the last 300,007" "bytes=-300007" (Part (3_894_297, 4_194_303));
  ]

(* What a read that carries [headers] is answered, of [length] bytes. *)
let asked ~length headers =
  let is_number text =
    text <> ""
    && String.for_all (function '0' .. '9' -> true | _ -> false) text
  in
  (* A number no int holds is past every end. *)
  let number text =
    match int_of_string_opt text with Some n -> n | None -> max_int
  in
  (* Such numbers still have an order: by how many digits they have after the
     zeros they begin with, and then as text. *)
  let rec size text =
    if String.starts_with ~prefix:"0" text then
      size (String.sub text 1 (String.length text - 1))
    else (String.length text, text)
  in
  let part first last =
    if first >= length then Not_satisfiable
    else Part (first, min last (length - 1))
  in
  match
    ( Option.map (String.split_on_char '=') (Http.Header.get headers "range"),
      Http.Header.get headers "if-range" )
  with
  | Some [ unit; range ], None
    when String.lowercase_ascii unit = "bytes" && length > 0 -> (
      match String.split_on_char '-' range with
      | [ ""; count ] when is_number count ->
          if number count = 0 then Not_satisfiable
          else part (max 0 (length - number count)) max_int
      | [ first; "" ] when is_number first -> part (number first) max_int
      | [ first; last ]
        when is_number first && is_number last && size first <= size last ->
          part (number first) (number last)
      | _ -> Whole)
  | _ -> Whole

(* The Content-Range of the bytes from [first] to [last], and of none. *)
let of_part ~length first last =
  Printf.sprintf "bytes %d-%d/%d" first last length

let of_none ~length = Printf.sprintf "bytes */%d" length

(* What the Archivist says of a range of which the representation holds no
   byte. *)
let refusal ~length =
  Protocol.archivist_error_body "content-range-not-satisfiable"
    [ ("length", string_of_int length) ]

let header (reply : Call.reply) name =
  match Http.Header.get reply.headers name with
  | Some value -> `String value
  | None -> `Null

let answered what status content_range (reply : Call.reply) =
  Check.equal (what ^ ": its status") (`Int status) (`Int reply.status);
  Check.equal
    (what ^ ": its Content-Range")
    content_range
    (header reply "content-range");
  List.iter
    (fun validator ->
      Check.equal (what ^ ": its " ^ validator) `Null (header reply validator))
    [ "etag"; "last-modified" ]

let carries what ~media_type body (reply : Call.reply) =
  Check.equal
    (what ^ ": its Content-Type")
    (`String media_type)
    (header reply "content-type");
  Check.equal
    (what ^ ": its Content-Length")
    (`String (string_of_int (String.length body)))
    (header reply "content-length");
  Check.equal
    (what ^ ": its Accept-Ranges")
    (`String "bytes")
    (header reply "accept-ranges");
  Check.that (what ^ ": its bytes") (reply.text = body)

(* Fail unless [reply] is the bytes [part], from [first] on, of a
   representation of [length] bytes. *)
let is_part what ~media_type ~length ~first part reply =
  let last = first + String.length part - 1 in
  answered what 206 (`String (of_part ~length first last)) reply;
  carries what ~media_type part reply

(* Fail unless [reply] is [answer], of the representation [bytes]. *)
let holds what ~media_type ~bytes answer (reply : Call.reply) =
  let length = String.length bytes in
  match answer with
  | Whole ->
      answered what 200 `Null reply;
      carries what ~media_type bytes reply
  | Part (first, last) ->
      is_part what ~media_type ~length ~first
        (String.sub bytes first (last - first + 1))
        reply
  | Not_satisfiable -> (
      answered what 416 (`String (of_none ~length)) reply;
      match reply.json with
      | Some body -> Check.equal (what ^ ": its body") (refusal ~length) body
      | None -> failwith (what ^ ": its body is not JSON"))
