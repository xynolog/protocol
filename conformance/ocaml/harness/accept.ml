(* What a read of a resource is given that names no representation by its
   checksum, as contract/TRANSPORT-HTTP.md § Which representation is answered
   says of its `Accept`. The stand-in Archivist answers by [answer], which
   definitions/tables/archivist/accept_cases.ml holds ([cases_checked]). Both
   suites put that table's cases to a server ([each_case]) and hold its answers
   by [holds]. *)

module Cases = Xynolog_protocol.Tables.Archivist_accept_cases

(* A range of media types, and its weight in thousandths. *)
type range = { type_ : string; subtype : string; weight : int }

(* RFC 9110 § 5.6 and § 12.5.1's grammar. *)
let list, element, parameter, qvalue =
  let open Re in
  let letter_or_digit = alt [ rg '0' '9'; rg 'A' 'Z'; rg 'a' 'z' ] in
  let token = rep1 (alt [ letter_or_digit; set "!#$%&'*+-.^_`|~" ]) in
  let blank = rep (set " \t") in
  let above_ascii = rg '\x80' '\xff' in
  let quoted =
    let plain = alt [ set "\t !"; rg '#' '['; rg ']' '~'; above_ascii ]
    and escaped =
      seq [ char '\\'; alt [ set "\t"; rg ' ' '~'; above_ascii ] ]
    in
    seq [ char '"'; rep (alt [ plain; escaped ]); char '"' ]
  in
  let parameter =
    seq [ group token; char '='; group (alt [ token; quoted ]) ]
  in
  let element =
    seq
      [
        group token;
        char '/';
        group token;
        group (rep (seq [ blank; char ';'; blank; opt (no_group parameter) ]));
      ]
  in
  let list =
    let item = opt (no_group element) in
    seq
      [
        bos; blank; item; rep (seq [ blank; char ','; blank; item ]); blank; eos;
      ]
  in
  let digits most = repn (rg '0' '9') 0 (Some most) in
  let zeros = repn (char '0') 0 (Some 3) in
  let qvalue =
    seq
      [
        bos;
        alt
          [
            seq [ char '0'; opt (seq [ char '.'; digits 3 ]) ];
            seq [ char '1'; opt (seq [ char '.'; zeros ]) ];
          ];
        eos;
      ]
  in
  (compile list, compile element, compile parameter, compile qvalue)

let lower = String.lowercase_ascii

(* The weight that [parameters], a range's, give it: its `q`, or 1. None, where
   they give it none it can have. *)
let weight_of parameters =
  match
    List.filter_map
      (fun found ->
        if lower (Re.Group.get found 1) = "q" then Some (Re.Group.get found 2)
        else None)
      (Re.all parameter parameters)
  with
  | [] -> Some 1000
  | [ value ] when Re.execp qvalue value ->
      Some (int_of_float (Float.round (float_of_string value *. 1000.)))
  | _ -> None

(* The ranges of the `Accept` whose lines are [lines]: None, where it is not
   written as one. *)
let ranges lines =
  let text = String.concat "," lines in
  if not (Re.execp list text) then None
  else
    let range found =
      let type_ = lower (Re.Group.get found 1)
      and subtype = lower (Re.Group.get found 2) in
      if type_ = "*" && subtype <> "*" then None
      else
        Option.map
          (fun weight -> { type_; subtype; weight })
          (weight_of (Re.Group.get found 3))
    in
    let read = List.map range (Re.all element text) in
    if List.mem None read then None else Some (List.filter_map Fun.id read)

(* The most that [ranges] say of [type_/subtype] as it is written there: None,
   where none is it. *)
let said ranges type_ subtype =
  List.fold_left
    (fun most range ->
      if range.type_ = type_ && range.subtype = subtype then
        max most (Some range.weight)
      else most)
    None ranges

let parts media_type =
  match
    String.split_on_char '/'
      (lower (String.trim (List.hd (String.split_on_char ';' media_type))))
  with
  | [ type_; subtype ] -> (type_, subtype)
  | _ -> failwith (media_type ^ " is no media type")

(* How much a read with [ranges] wants what is of [media_type]: what the range
   closest to it says, and 0 where none fits. *)
let weight ranges media_type =
  let type_, subtype = parts media_type in
  Option.value ~default:0
    (List.find_map
       (fun (type_, subtype) -> said ranges type_ subtype)
       [ (type_, subtype); (type_, "*"); ("*", "*") ])

(* How much it wants the resource's description: only as much as it says of that
   type by name. *)
let weight_of_description ranges =
  let type_, subtype =
    parts Definitions_schemas.Get_resource_response.media_type
  in
  Option.value ~default:0 (said ranges type_ subtype)

type 'file answer =
  | File of 'file
  | Description
  | Not_acceptable of Cases.representation_not_acceptable_code
  | No_content

(* What a read whose `Accept` has these [lines] is answered of a resource with
   [files], what its description lists, each with its [rel] and its
   [media_type]. A resource with no display has none. *)
let answer ~rel ~media_type lines files =
  let wanted =
    match ranges lines with
    | None | Some [] -> [ { type_ = "*"; subtype = "*"; weight = 1000 } ]
    | Some ranges -> ranges
  in
  let place file =
    Option.get
      (List.find_index
         (String.equal (rel file))
         Definitions_schemas.Representation.roles)
  in
  let weight_of file = weight wanted (media_type file) in
  let best =
    List.stable_sort
      (fun one another ->
        compare (-weight_of one, place one) (-weight_of another, place another))
      (List.filter (fun file -> weight_of file > 0) files)
  in
  let described = weight_of_description wanted in
  match (best, List.find_opt (fun file -> rel file = "display") files) with
  | file :: _, _ when weight_of file > described -> File file
  | _ when described > 0 -> Description
  | _, None -> No_content
  | _, Some display ->
      if
        weight wanted Page_anchored_text.media_type > 0
        && Page_anchored_text.is_derived (media_type display)
      then Not_acceptable Not_yet
      else Not_acceptable No_such_type

(* What the Archivist refuses a read in with this code, by its name: the one 406
   of definitions/tables/archivist/messages.ml that has it. *)
let refusal code =
  let code = Cases.representation_not_acceptable_code_value code in
  match
    List.filter
      (fun (row : Xynolog_protocol.Tables.Archivist_messages.http_item) ->
        row.status = 406 && row.code = Some code)
      (Protocol.tables ()).archivist_messages.http
  with
  | [ row ] -> row.name
  | rows ->
      failwith
        (Printf.sprintf
           "definitions/tables/archivist/messages.ml: %d of its 406s are %s"
           (List.length rows) code)

(* The `Accept` of [headers]: each of its lines, in order. *)
let lines_of headers = Http.Header.get_multi headers "accept"
let cases () = (Protocol.tables ()).archivist_accept_cases.cases

(* What a representation of a case is for, as `rel` says it. *)
let rel (held : Cases.representations_item) =
  Cases.representation_rel_value held.rel

let cases_checked =
  lazy
    (List.iter
       (fun (case : Cases.cases_item) ->
         let read : Cases.answer =
           match
             answer ~rel
               ~media_type:(fun (held : Cases.representations_item) ->
                 held.media_type)
               case.accept case.representations
           with
           | File held -> Given { given = held.name }
           | Description -> Described
           | Not_acceptable refused -> Refused { refused }
           | No_content -> failwith (case.why ^ ": its resource has no display")
         in
         if read <> case.answer then
           let shown answer =
             Yojson.Safe.to_string (Cases.encode_answer answer)
           in
           failwith
             (Printf.sprintf
                "definitions/tables/archivist/accept_cases.ml: %s: its answer \
                 is %s, and this reads %s"
                case.why (shown case.answer) (shown read)))
       (cases ()))

(* A read's `Accept`, as the headers that carry its [lines]. *)
let headers lines = List.map (fun line -> ("accept", line)) lines

(* The bytes a suite gives a case's representation: no other of its resource
   has them. *)
let bytes_of held =
  if rel held = Page_anchored_text.rel then Page_anchored_text.saying held.name
  else "the bytes of " ^ held.name

(* [run id case] for each case, where [id] is a resource that has what the case
   holds: [holding] makes one, for all the cases that hold the same. *)
let each_case ~holding run =
  let made = Hashtbl.create 8 in
  List.iter
    (fun (case : Cases.cases_item) ->
      let id =
        match Hashtbl.find_opt made case.representations with
        | Some id -> id
        | None ->
            let id = holding case.representations in
            Hashtbl.add made case.representations id;
            id
      in
      run id case)
    (cases ())

let header reply name =
  match Http.Header.get reply.Call.headers name with
  | Some value -> `String value
  | None -> `Null

(* Fail if [reply] says where else something of the resource is. *)
let links_nowhere what reply =
  Check.equal (what ^ ": its Link") `Null (header reply "link")

(* Fail unless [reply] says that it is the representation of this [checksum],
   and that its `Accept` chose it: not where the read [named] the checksum. *)
let says_which what ~named checksum reply =
  links_nowhere what reply;
  Check.equal
    (what ^ ": its Content-Location")
    (`String ("?checksum=" ^ checksum))
    (header reply "content-location");
  Check.equal (what ^ ": its Vary")
    (if named then `Null else `String "Accept")
    (header reply "vary")

let status what expected (reply : Call.reply) =
  Check.equal (what ^ ": its status") (`Int expected) (`Int reply.status)

(* Fail unless [reply] is the 406 with this [code], of the resource [id]. *)
let refuses what id code (reply : Call.reply) =
  let name = refusal code in
  status what (Protocol.archivist_error name).status reply;
  links_nowhere what reply;
  Check.equal (what ^ ": its body")
    (Protocol.archivist_error_body name [ ("id", id) ])
    (Option.value ~default:`Null reply.json)

(* Fail unless [reply] is [description], a resource's, chosen by its `Accept`. *)
let describes what description (reply : Call.reply) =
  status what 200 reply;
  links_nowhere what reply;
  Check.equal
    (what ^ ": its media type")
    (`String "application/ld+json; charset=utf-8")
    (header reply "content-type");
  Check.equal
    (what ^ ": its Content-Location")
    `Null
    (header reply "content-location");
  Check.equal
    (what ^ ": its Accept-Ranges")
    `Null
    (header reply "accept-ranges");
  Check.equal (what ^ ": its Vary") (`String "Accept") (header reply "vary");
  Check.equal (what ^ ": it") description
    (Option.value ~default:`Null reply.json)

(* Fail unless [reply] is what [case] is answered, of the resource [id], whose
   description is [described ()]. *)
let holds what id ~described (case : Cases.cases_item) (reply : Call.reply) =
  match case.answer with
  | Given { given = name } ->
      let given =
        List.find
          (fun (held : Cases.representations_item) -> held.name = name)
          case.representations
      in
      let bytes = bytes_of given in
      status what 200 reply;
      Check.equal (what ^ ": its bytes") (`String bytes) (`String reply.text);
      Check.equal
        (what ^ ": its media type")
        (`String given.media_type)
        (header reply "content-type");
      says_which what ~named:false (Record_standin.sha256 bytes) reply
  | Described -> describes what (described ()) reply
  | Refused { refused } -> refuses what id refused reply
