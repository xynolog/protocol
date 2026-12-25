(* The record is a set of streams, of a few kinds. bus/registry.json says of
   what kind the stream of each recorded event is, and which member of the
   event says which one it is in; archivist/layout.json says what a stream of
   each kind is called and where it is kept. What else names a stream agrees
   with those two.

   - The kinds an event's stream may be of are the layout's, and each of the
     layout's has an event.
   - An event says which stream it is in exactly where the record has many of
     its kind, where the layout's name of one has an id in it. It says so by a
     member it has: one every stored event has, or one its payload requires.
     A resource's stream is named by /resourceId, which is no other event's.
   - The id in a name is of a kind of identifiers/kinds.json, and
     archivist/ArchivistStreamName.json takes the layout's names and no other,
     each id by its kind's own pattern.
   - The Archivist reads each stream at /events/ and its name, and nothing
     else there.
   - A link to what a stream is of (identifiers/link-cases.json) is its
     knowledge base's, `/` and the stream's name, and each kind has one.
   - A service that follows the record applies events of the kinds of stream it
     follows, and follows no kind it applies nothing of.
   - Each event a follower's case records is of the kind of its log. *)

module R = Tables.Bus_registry
module Links = Tables.Identifiers_link_cases
module Follow = Tables.Follower_follow_cases

let registry = "bus/registry.json"
let registry_schema = "bus/BusRegistry.json"

let kind_schema =
  "/properties/channels/items/oneOf/2/properties/stream/properties/kind"

let layout = "archivist/layout.json"
let stream_name = "archivist/ArchivistStreamName.json"
let archivist = "archivist/openapi.json"
let link_cases = "identifiers/link-cases.json"
let follow_cases = "follower/follow-cases.json"
let services = [ "weaver/folded.json"; "smelter/applied.json" ]
let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token
let at pointer json = Decode.at_pointer pointer json
let text = function Some (`String s) -> Some s | _ -> None

let texts = function
  | Some (`List items) -> List.filter_map (fun s -> text (Some s)) items
  | _ -> []

let indexed list = List.mapi (fun i x -> (string_of_int i, x)) list

(* What the layout calls a stream of one kind: its words, and the id after
   them, where the record has many of the kind. *)
type name = { words : string; id : string option }

let name_of template =
  match String.index_opt template '{' with
  | None -> { words = template; id = None }
  | Some i ->
      {
        words = String.sub template 0 i;
        id = Some (String.sub template (i + 1) (String.length template - i - 2));
      }

let component name = "components/schemas/" ^ name ^ ".json"

(* Whether every value a schema takes has [member]. *)
let rec requires ~read_json member schema =
  let held name =
    match at ("" / name) schema with Some (`List all) -> all | _ -> []
  in
  let has = requires ~read_json member in
  List.mem (`String member) (held "required")
  || List.exists has (held "allOf")
  || (held "oneOf" <> [] && List.for_all has (held "oneOf"))
  ||
  match text (at "/$ref" schema) with
  | Some ref -> has_member ~read_json member (Filename.basename ref)
  | None -> false

and has_member ~read_json member file =
  match read_json ("components/schemas/" ^ file) with
  | Some schema -> requires ~read_json member schema
  | None -> false

let refusals ~(read_json : string -> Yojson.Safe.t option) (reg : R.t)
    (links : Links.t) (follow : Follow.t) =
  let found = ref [] in
  let refuse file pointer fmt =
    Printf.ksprintf
      (fun message -> found := { Decode.file; pointer; message } :: !found)
      fmt
  in
  let names =
    match Option.bind (read_json layout) (at "/streams") with
    | Some (`Assoc streams) ->
        List.filter_map
          (fun (kind, stream) ->
            Option.map
              (fun name -> (kind, name_of name))
              (text (at "/name" stream)))
          streams
    | _ -> []
  in
  let events =
    List.concat
      (List.mapi
         (fun i -> function
           | R.Stored_event e -> [ (Printf.sprintf "/channels/%d/stream" i, e) ]
           | _ -> [])
         reg.channels)
  in
  let kind_of (e : R.stored_event) = R.kind_value e.stream.kind in
  let recorded type_ =
    List.find_map
      (fun (_, (e : R.stored_event)) ->
        if e.event = type_ then Some (kind_of e) else None)
      events
  in
  (* The kinds. *)
  List.iter
    (fun kind ->
      if not (List.mem_assoc kind names) then
        refuse layout "/streams"
          "has no %s, a kind of stream an event may be in (%s)" kind
          registry_schema)
    (texts
       (Option.bind (read_json registry_schema) (at (kind_schema / "enum"))));
  List.iter
    (fun (kind, _) ->
      if not (List.exists (fun (_, e) -> kind_of e = kind) events) then
        refuse layout ("/streams" / kind) "is a stream no event of %s is in"
          registry)
    names;
  (* The member that says which. *)
  List.iter
    (fun (pointer, (e : R.stored_event)) ->
      let kind = kind_of e in
      let many =
        match List.assoc_opt kind names with
        | Some { id; _ } -> Option.is_some id
        | None -> false
      in
      let named_by = pointer / "namedBy" in
      match e.stream.named_by with
      | None ->
          if many then
            refuse registry pointer
              "has no namedBy, and the record has many streams of the kind %s \
               (%s)"
              kind layout
      | Some _ when not many ->
          refuse registry named_by
            "says which one, and the record has one stream of the kind %s (%s)"
            kind layout
      | Some "/resourceId" ->
          if kind <> "resource" then
            refuse registry named_by
              "is /resourceId, which an event has only in a resource's stream"
      | Some member ->
          if kind = "resource" then
            refuse registry named_by
              "is %s, and a resource's stream is named by its events' \
               /resourceId"
              member
          else if
            not
              (match String.split_on_char '/' member with
              | [ ""; "payload"; member ] ->
                  has_member ~read_json member (e.payload ^ ".json")
              | [ ""; member ] ->
                  has_member ~read_json member "StoredEventResponse.json"
              | _ -> false)
          then
            refuse registry named_by "names no member that every %s has" e.event)
    events;
  (* The names, and the pattern that takes them. *)
  let id_pattern kind id =
    let schema = String.capitalize_ascii id in
    match
      if
        List.exists
          (fun row -> text (at "/schema" row) = Some schema)
          (match
             Option.bind (read_json "identifiers/kinds.json") (at "/kinds")
           with
          | Some (`List kinds) -> kinds
          | _ -> [])
      then
        Option.bind
          (read_json (component schema))
          (fun s -> text (at "/pattern" s))
      else None
    with
    | Some pattern -> String.sub pattern 1 (String.length pattern - 2)
    | None ->
        refuse layout
          ("/streams" / kind / "name")
          "has a {%s} in it, and %s is no kind of id of identifiers/kinds.json"
          id schema;
        ""
  in
  let taken =
    "^("
    ^ String.concat "|"
        (List.map
           (fun (kind, { words; id }) ->
             words ^ Option.fold ~none:"" ~some:(id_pattern kind) id)
           names)
    ^ ")$"
  in
  if
    Option.bind (read_json stream_name) (fun s -> text (at "/pattern" s))
    <> Some taken
  then
    refuse stream_name "/pattern"
      "is not the names %s gives the streams, each id by its own pattern: %s"
      layout taken;
  (* The Archivist's reads. *)
  let under = "/events/" in
  let read_at { words; id } =
    under ^ words ^ Option.fold ~none:"" ~some:(Printf.sprintf "{%s}") id
  in
  let paths =
    match Option.bind (read_json archivist) (at "/paths") with
    | Some (`Assoc paths) -> List.map fst paths
    | _ -> []
  in
  List.iter
    (fun (_, name) ->
      if not (List.mem (read_at name) paths) then
        refuse archivist "/paths" "has no %s, where a stream %s names is read"
          (read_at name) layout)
    names;
  List.iter
    (fun path ->
      if
        String.starts_with ~prefix:under path
        && not (List.exists (fun (_, name) -> read_at name = path) names)
      then refuse archivist ("/paths" / path) "reads no stream %s names" layout)
    paths;
  (* The links. *)
  List.iter
    (fun (kind, { words; id }) ->
      let linked =
        List.filter_map
          (fun (i, (row : Links.links_item)) ->
            let names = Links.encode_names row.names in
            if text (at "/kind" names) = Some kind then Some (i, row, names)
            else None)
          (indexed links.links)
      in
      if linked = [] then
        refuse link_cases "/links"
          "has none of the kind %s, which %s names the streams of" kind layout;
      List.iter
        (fun (i, (row : Links.links_item), names) ->
          let name =
            match id with
            | None -> words
            | Some id ->
                words ^ Option.value (text (at ("" / id) names)) ~default:""
          in
          let link = "xyno:" ^ row.knowledge_base ^ "/" ^ name in
          if row.link <> link then
            refuse link_cases
              ("/links" / i / "link")
              "is not the link %s makes of what it names: %s" layout link)
        linked)
    names;
  (* The services that follow the record. *)
  List.iter
    (fun file ->
      let own member =
        texts (Option.bind (read_json file) (at ("" / member)))
      in
      let follows = own "follows" and applied = own "events" in
      List.iter
        (fun (i, event) ->
          match recorded event with
          | Some kind when not (List.mem kind follows) ->
              refuse file ("/events" / i)
                "%s is in a stream of the kind %s, which /follows does not name"
                event kind
          | _ -> ())
        (indexed applied);
      List.iter
        (fun (i, kind) ->
          if not (List.exists (fun e -> recorded e = Some kind) applied) then
            refuse file ("/follows" / i)
              "names %s, and no event of /events is in a stream of that kind"
              kind)
        (indexed follows))
    services;
  (* A follower's cases. *)
  let of_log log =
    List.find_map
      (fun (kind, { words; id }) ->
        if
          match id with
          | None -> log = words
          | Some _ -> String.starts_with ~prefix:words log
        then Some kind
        else None)
      names
  in
  let held pointer log type_ =
    match of_log log with
    | Some kind when recorded type_ <> Some kind ->
        refuse follow_cases pointer "%s is no event of a stream of the kind %s"
          type_ kind
    | _ -> ()
  in
  List.iter
    (fun (i, (case : Follow.cases_item)) ->
      let pointer = "/cases" / i in
      List.iter
        (fun (log, types) ->
          List.iter
            (fun (j, type_) -> held (pointer / "record" / log / j) log type_)
            (indexed types))
        case.record;
      List.iter
        (function
          | j, Follow.Record { record } ->
              held
                (pointer / "steps" / j / "record" / "type")
                record.log record.type_
          | _ -> ())
        (indexed case.steps))
    (indexed follow.cases);
  List.rev !found
