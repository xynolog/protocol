(* The Archivist on the bus, as the dispatcher's program meets it: the resources
   a case says the record has, answered by the three reads the Steward makes of
   them (STEWARD.md § When it looks); each event a case records, told to everyone
   as the Archivist tells it; and what becomes of a job, which the dispatcher has
   appended to the log of its resource (ARCHIVIST.md § A job).

   It keeps of a resource what says whether it has its text and what became of
   jobs for one: its display, what it has anchored texts of, whether it is
   archived, and its log. *)

type display = { media_type : string; checksum : string }

type resource = {
  id : string;
  creator : string;  (** The DID of whoever is behind it. *)
  created : string;
  mutable display : display;
  mutable read_from : string list;
      (** The checksums of the contents it has an anchored text of. The one it
          shows is that of its display's. *)
  mutable archived : bool;
  mutable log : Yojson.Safe.t list;  (** Its events, the latest first. *)
}

type t = {
  resources : (string, resource) Hashtbl.t;
  others : (string, resource) Hashtbl.t;
      (** Each resource that a job is on and no case said the record has. No
          read tells of one, and its log has what became of its jobs. *)
  missing : (string, unit) Hashtbl.t;
      (** The ids of which a case says that the record has no such resource. *)
  made : (string, Yojson.Safe.t) Hashtbl.t;
      (** What a case says was made for a job, by the job's id. *)
}

let resource_read = "browse:resource-requested"
let resources_read = "browse:resources-requested"
let events_read = "browse:events-requested"
let append_request = "job:append"

let make () =
  {
    resources = Hashtbl.create 16;
    others = Hashtbl.create 64;
    missing = Hashtbl.create 4;
    made = Hashtbl.create 16;
  }

(* Leave the record with no resource. What became of jobs it still knows. *)
let empty t = Hashtbl.reset t.resources
let sha256 bytes = Digestif.SHA256.(to_hex (digest_string bytes))
let now () = Ptime.to_rfc3339 ~frac_s:3 ~tz_offset_s:0 (Ptime_clock.now ())

(* The moment [seconds] before now. *)
let ago seconds =
  match
    Ptime.add_span (Ptime_clock.now ()) (Ptime.Span.of_int_s (-seconds))
  with
  | Some moment -> Ptime.to_rfc3339 ~frac_s:3 ~tz_offset_s:0 moment
  | None -> failwith "no such moment"

(* An anchored text read from the content of [checksum], as an event adds it and
   a resource shows it: all that is said of one but where its file is. *)
let text_of checksum =
  let bytes = "a text of " ^ checksum in
  `Assoc
    [
      ("mediaType", `String Page_anchored_text.media_type);
      ("rel", `String Page_anchored_text.rel);
      ("checksum", `String (sha256 bytes));
      ("byteSize", `Int (String.length bytes));
      ("contentChecksum", `String checksum);
      ("conformsTo", Page_anchored_text.shape ());
    ]

(* The resource as the Archivist describes it. *)
let descriptor r =
  `Assoc
    [
      ("@context", `String "https://schema.org");
      ("@id", `String r.id);
      ("name", `String "A resource of the record");
      ("dateCreated", `String r.created);
      ("archived", `Bool r.archived);
      ( "representations",
        `List
          (`Assoc
             [
               ("mediaType", `String r.display.media_type);
               ("rel", `String "display");
               ("checksum", `String r.display.checksum);
             ]
          :: List.filter_map
               (fun checksum ->
                 if checksum = r.display.checksum then Some (text_of checksum)
                 else None)
               r.read_from) );
    ]

(* The next event of [r]'s log, of [type_], appended at [at], by whoever is
   behind [r] unless it is said to be [by] another. *)
let append ?at ?by r type_ payload =
  let event =
    `Assoc
      [
        ("id", `String (Fresh.uuid ()));
        ("type", `String type_);
        ("timestamp", `String (match at with Some at -> at | None -> now ()));
        ("userId", `String (Option.value by ~default:r.creator));
        ("resourceId", `String r.id);
        ("version", `Int 1);
        ("payload", `Assoc payload);
        ("metadata", `Assoc [ ("sequenceNumber", `Int (List.length r.log + 1)) ]);
      ]
  in
  r.log <- event :: r.log;
  event

(* What makes [event] no event of a record, as the Archivist tells of one. *)
let refusals event = Protocol.against "StoredEventResponse" event

(* What changes [r], and the event that says so. *)

(* A text read from the content of [checksum], the display's unless it is
   said. *)
let text_added ?checksum r =
  let checksum = Option.value checksum ~default:r.display.checksum in
  r.read_from <- checksum :: r.read_from;
  append r "yield:representation-added" [ ("representation", text_of checksum) ]

let updated r checksum =
  r.display <- { r.display with checksum };
  append r "yield:updated" [ ("contentChecksum", `String checksum) ]

(* A display of another media type takes the place of the one [r] has. No command
   gives a resource one, and the events of a log can. *)
let shows_another r display =
  ignore
    (append r "yield:representation-removed"
       [ ("checksum", `String r.display.checksum) ]
      : Yojson.Safe.t);
  r.display <- display;
  append r "yield:representation-added"
    [
      ( "representation",
        `Assoc
          [
            ("mediaType", `String display.media_type);
            ("rel", `String "display");
            ("checksum", `String display.checksum);
            ("storageUri", `String ("file://docs/" ^ r.id));
          ] );
    ]

let archived r =
  r.archived <- true;
  append r "mark:archived" []

let unarchived r =
  r.archived <- false;
  append r "mark:unarchived" []

(* [r] is annotated with a note of [length] characters. *)
let annotated r length =
  append r "mark:added"
    [
      ( "annotation",
        `Assoc
          [
            ("@context", `String "http://www.w3.org/ns/anno.jsonld");
            ("type", `String "Annotation");
            ("id", `String (Fresh.uuid ()));
            ("motivation", `String "commenting");
            ("target", `Assoc [ ("source", `String r.id) ]);
            ( "body",
              `Assoc
                [
                  ("type", `String "TextualBody");
                  ("value", `String (String.make length 'n'));
                  ("purpose", `String "commenting");
                ] );
            ("created", `String (now ()));
          ] );
    ]

(* [r] is annotated until its log is larger than the bus carries. *)
let annotated_beyond_a_message r =
  let most = Protocol.limit Gateway "POST" "/bus/emit" "maxBodyBytes" in
  let note = 100_000 in
  for _ = 0 to most / note do
    ignore (annotated r note : Yojson.Safe.t)
  done

let agent did = `Assoc [ ("@id", `String did); ("@type", `String "Person") ]

(* A resource of which nothing is recorded yet. *)
let blank ~media_type ~created ~archived ~creator id =
  let display = { media_type; checksum = sha256 ("the bytes of " ^ id) } in
  { id; creator; created; display; read_from = []; archived; log = [] }

(* The first event of a resource's log, and the resource: uploaded by
   [creator], made by the job [made_by] for them, or a copy of [copied_from]
   they made. It has a text of its bytes where it [has_text]. *)
let put t ?(media_type = "application/pdf") ?created ?(has_text = false)
    ?(archived = false) ?made_by ?copied_from ~creator id =
  let created = match created with Some at -> at | None -> now () in
  let r = blank ~media_type ~created ~archived ~creator id in
  if has_text then r.read_from <- [ r.display.checksum ];
  let given =
    [
      ("name", `String "A resource of the record");
      ("format", `String media_type);
      ("contentChecksum", `String r.display.checksum);
      ("generator", agent creator);
      ("creator", agent creator);
      ("wasAttributedTo", `List [ agent creator ]);
    ]
  in
  let event =
    match copied_from with
    | Some parent ->
        append ~at:created r "yield:cloned"
          (("parentResourceId", `String parent) :: given)
    | None ->
        append ~at:created r "yield:created"
          (match made_by with
          | Some job_id -> ("jobId", `String job_id) :: given
          | None -> given)
  in
  Hashtbl.replace t.resources id r;
  (r, event)

let result channel response =
  Some
    ( (Protocol.operation_for channel).result,
      `Assoc [ ("response", `Assoc response) ] )

let int_of payload name ~absent =
  match Protocol.at payload [ name ] with Some (`Int n) -> n | _ -> absent

let id_in payload =
  match Protocol.at payload [ "resourceId" ] with
  | Some (`String id) -> id
  | _ -> failwith "a read of one resource names none"

let filteri keep items = List.filteri (fun nth _ -> keep nth) items

let not_found channel =
  Some
    ( (Protocol.operation_for channel).failure,
      `Assoc
        [
          ("message", `String "Resource not found");
          ("code", `String "not-found");
        ] )

(* A read's answer, as ARCHIVIST.md § Browse has it. *)
let found (t : t) (frame : Bus_stream.frame) =
  let channel = frame.channel and payload = frame.payload in
  if channel = resources_read then
    let offset = int_of payload "offset" ~absent:0
    and limit = int_of payload "limit" ~absent:50 in
    let matching =
      Hashtbl.fold (fun _ r found -> r :: found) t.resources []
      |> List.filter (fun r ->
          match Protocol.at payload [ "archived" ] with
          | Some (`Bool archived) -> r.archived = archived
          | _ -> true)
      |> List.sort (fun a b -> compare (b.created, a.id) (a.created, b.id))
    in
    result channel
      [
        ( "resources",
          `List
            (List.map descriptor
               (filteri
                  (fun nth -> nth >= offset && nth < offset + limit)
                  matching)) );
        ("total", `Int (List.length matching));
        ("offset", `Int offset);
        ("limit", `Int limit);
      ]
  else
    match Hashtbl.find_opt t.resources (id_in payload) with
    | None -> not_found channel
    | Some r when channel = resource_read ->
        result channel
          [
            ("resource", descriptor r);
            ("lastSequence", `Int (List.length r.log));
          ]
    | Some r ->
        let asked_for event =
          List.for_all
            (fun name ->
              match Protocol.at payload [ name ] with
              | Some value -> Protocol.at event [ name ] = Some value
              | None -> true)
            [ "type"; "userId" ]
        in
        let with_its_agent = function
          | `Assoc members -> `Assoc (("agent", agent r.creator) :: members)
          | _ -> failwith "an event is an object"
        in
        let matching = List.filter asked_for (List.rev r.log) in
        let limit = int_of payload "limit" ~absent:(List.length matching) in
        result channel
          [
            ( "events",
              `List
                (List.map with_its_agent
                   (filteri (fun nth -> nth < limit) matching)) );
            ("total", `Int (List.length matching));
            ("resourceId", `String r.id);
          ]

(* The reply to a read of the record: its answer, or, where that is larger than
   the bus carries, that it could not be sent (ARCHIVIST.md § Commands). *)
let answer t (frame : Bus_stream.frame) =
  match found t frame with
  | None -> None
  | Some (_, payload) as reply ->
      let bytes = String.length (Yojson.Safe.to_string payload)
      and most = Protocol.limit Gateway "POST" "/bus/emit" "maxBodyBytes" in
      if bytes <= most then reply
      else
        Some
          ( (Protocol.operation_for frame.channel).failure,
            `Assoc
              [
                ( "message",
                  `String
                    (Protocol.fill_template
                       (Protocol.archivist_unsent "too-large")
                       [
                         ("bytes", string_of_int bytes);
                         ("maxBodyBytes", string_of_int most);
                       ]) );
              ] )

(* ── A job (ARCHIVIST.md § A job) ───────────────────────────────────── *)

let text_at json path =
  match Protocol.at json path with
  | Some (`String text) -> text
  | _ ->
      failwith (Check.shown json ^ " has no text at " ^ String.concat "." path)

(* The resource whose log has a job's events. *)
let resource_of_a_job t id =
  match (Hashtbl.find_opt t.resources id, Hashtbl.find_opt t.others id) with
  | Some r, _ | None, Some r -> r
  | None, None ->
      let r =
        blank ~media_type:"text/plain" ~created:(now ()) ~archived:false
          ~creator:"did:web:record.example:users:somebody" id
      in
      Hashtbl.replace t.others id r;
      r

(* The events of the job [job_id] in [r]'s log, in its order. *)
let events_of r job_id =
  List.filter
    (fun event ->
      String.starts_with ~prefix:"job:" (text_at event [ "type" ])
      && Protocol.at event [ "payload"; "jobId" ] = Some (`String job_id))
    (List.rev r.log)

(* Those of its last attempt, or what became of it with nobody having it. *)
let of_the_last_attempt events =
  List.fold_left
    (fun last event ->
      if text_at event [ "type" ] = "job:assigned" then [ event ]
      else last @ [ event ])
    [] events

(* What was made for the job that [event] is of, by the record: what a case says
   was, and of a job that annotates and of which none says it, no annotation. *)
let made_for t event =
  match
    ( Hashtbl.find_opt t.made (text_at event [ "payload"; "jobId" ]),
      text_at event [ "payload"; "jobType" ] )
  with
  | Some made, _ -> Some made
  | None, "mark" -> Some (`Assoc [ ("annotations", `Int 0) ])
  | None, _ -> None

(* The making of a job's resource is an event of the job too. *)
let making = function
  | Some made when Protocol.at made [ "resourceId" ] <> None -> 1
  | _ -> 0

(* The ends of an attempt that say what was made. *)
let says_what_was_made type_ =
  List.mem type_ [ "job:completed"; "job:failed"; "job:cancelled" ]

(* What a [job:append] of [payload] does: the event it appended, if it did, and
   the reply. *)
let appended t payload =
  let id = id_in payload and job_id = text_at payload [ "jobId" ] in
  if Hashtbl.mem t.missing id then (None, not_found append_request)
  else
    let r = resource_of_a_job t id in
    let made () =
      match (Hashtbl.find_opt t.made job_id, events_of r job_id) with
      | (Some _ as made), _ -> made
      | None, first :: _ -> made_for t first
      | None, [] -> None
    in
    let count () = List.length (events_of r job_id) + making (made ()) in
    let known = int_of payload "after" ~absent:(-1) in
    let event =
      match Protocol.at payload [ "event" ] with
      | Some event when known = count () ->
          let type_ = text_at event [ "type" ] in
          let said =
            match Protocol.at event [ "payload" ] with
            | Some (`Assoc said) -> List.remove_assoc "made" said
            | _ -> failwith (Check.shown event ^ " says nothing of its job")
          in
          let made =
            match made_for t event with
            | Some made when says_what_was_made type_ -> [ ("made", made) ]
            | _ -> []
          in
          Some
            (append r type_ ~by:(text_at payload [ "_userId" ]) (said @ made))
      | _ -> None
    in
    ( event,
      result append_request
        ([
           ("count", `Int (count ()));
           ("events", `List (of_the_last_attempt (events_of r job_id)));
         ]
        @ match made () with Some made -> [ ("made", made) ] | None -> []) )
