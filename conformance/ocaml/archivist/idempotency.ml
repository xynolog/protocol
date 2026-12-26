(* An upload sent again (ARCHIVIST.md § The HTTP surface; the Archivist's
   API, POST /resources): an upload carrying an Idempotency-Key its principal
   has used makes no new resource. With the fields and bytes the key was first
   sent with it is answered with the resource the key made, however it was
   sent again; with others it is refused. What a repeat does with a further
   file is representations.ml's. *)

open Xynolog_conformance
open Support
open Case

let answered_with what id (reply : Call.reply) =
  Check.equal (what ^ ": its status") (`Int 200) (`Int reply.status);
  Check.equal what (`Assoc [ ("resourceId", str id) ]) (json_of what reply)

let recorded_once w =
  let ada = World.person_did w.A.world "ada" in
  let key = Fresh.uuid () in
  let content = "sent twice, recorded once\n" in
  let uri = "file://keyed/sent-twice.md" in
  let sent = fields "Sent twice" uri in
  let id = A.recorded_id (A.upload w ~key ada sent content) in
  let before = A.recorded_resources w in
  let again = A.upload w ~key ada sent content in
  answered_with "the upload sent again" id again;
  Check.equal "the resources recorded" (strs before)
    (strs (A.recorded_resources w));
  Check.equal "the resource's events"
    (`List [ str "yield:created" ])
    (types_of (A.stored w (Resource id)));
  Check.equal "the bytes in the working tree" (str content)
    (str (A.read_file (A.content_path w uri)));
  Check.equal "the storage-uri entry" (uri_entry uri id)
    (Option.get (A.storage_uri_entry w uri))

(* What it says it was made with is held as a value: a setting may be in
   another place among them, and a number written otherwise. *)
let spelled_otherwise w =
  let ada = World.person_did w.A.world "ada" in
  let key = Fresh.uuid () in
  let content = "one upload, spelled twice\n" in
  let sent said =
    A.upload w ~key ada
      (("instrument", said)
      :: fields "Spelled twice" "file://keyed/spelled-twice.md")
      content
  in
  let id =
    A.recorded_id
      (sent
         {|[{"name":"gemma2:27b","settings":{"temperature":0,"stream":false}}]|})
  in
  answered_with "the upload sent again" id
    (sent
       {|[ {"settings": {"stream": false, "temperature": 0.0}, "name": "gemma2:27b"} ]|});
  Check.equal "the resource's events"
    (`List [ str "yield:created" ])
    (types_of (A.stored w (Resource id)))

let at_once w =
  let ada = World.person_did w.A.world "ada" in
  let key = Fresh.uuid () in
  let sent = fields "Sent at once" "file://keyed/sent-at-once.md" in
  let content = "two at once, one resource\n" in
  let before = A.recorded_resources w in
  let one, two =
    Eio.Fiber.pair
      (fun () -> A.upload w ~key ada sent content)
      (fun () -> A.upload w ~key ada sent content)
  in
  let id = A.recorded_id one in
  answered_with "the second upload" id two;
  Check.equal "the resources recorded"
    (strs (List.sort compare (id :: before)))
    (strs (A.recorded_resources w));
  Check.equal "the resource's events"
    (`List [ str "yield:created" ])
    (types_of (A.stored w (Resource id)))

let other_fields_refused w =
  let ada = World.person_did w.A.world "ada" in
  let key = Fresh.uuid () in
  let content = "the bytes the key was first sent with\n" in
  let uri = "file://keyed/first-of-its-key.md" in
  let said = made_with "A pencil" in
  let first = form_with said :: fields "First of its key" uri in
  let elsewhere = "file://keyed/elsewhere.md" in
  let id = A.recorded_id (A.upload w ~key ada first content) in
  let before = A.recorded_resources w in
  let status = http_status "upload-key-reused" in
  List.iter
    (fun (why, sent, content) ->
      Check.equal why (`Int status)
        (`Int (A.upload w ~key ada sent content).status))
    [
      ("other bytes", first, "other bytes under the same key\n");
      ("another name", form_with said :: fields "Another name" uri, content);
      ( "another storage URI",
        form_with said :: fields "First of its key" elsewhere,
        content );
      ( "another instrument",
        form_with (made_with "A pen") :: fields "First of its key" uri,
        content );
      ("no instrument", fields "First of its key" uri, content);
      ( "an address the first did not state",
        first
        @ [
            ( "originatedFrom",
              Yojson.Safe.to_string (origin "https://example.org/page" "given")
            );
          ],
        content );
    ];
  Check.equal "the resources recorded" (strs before)
    (strs (A.recorded_resources w));
  Check.equal "the resource's events"
    (`List [ str "yield:created" ])
    (types_of (A.stored w (Resource id)));
  Check.equal "the bytes in the working tree" (str content)
    (str (A.read_file (A.content_path w uri)));
  Check.that "nothing is stored elsewhere"
    (not (Sys.file_exists (A.content_path w elsewhere)));
  Check.that "nothing is indexed elsewhere"
    (A.storage_uri_entry w elsewhere = None)

(* What was recorded without an instrument is not what a repeat with one
   says. *)
let an_instrument_said_since w =
  let ada = World.person_did w.A.world "ada" in
  let key = Fresh.uuid () in
  let first = fields "Said nothing of" "file://keyed/said-nothing-of.md" in
  let content = "made with something, and not said to be\n" in
  let id = A.recorded_id (A.upload w ~key ada first content) in
  Check.equal "an instrument the first did not state"
    (`Int (http_status "upload-key-reused"))
    (`Int
       (A.upload w ~key ada (form_with (made_with "A pen") :: first) content)
         .status);
  Check.equal "the resource's events"
    (`List [ str "yield:created" ])
    (types_of (A.stored w (Resource id)));
  made_with_each w id "the resource" None [ None ]

(* The job it cites is judged before what it holds is compared. *)
let refused_by_the_record w =
  let ada = World.person_did w.A.world "ada" in
  let key = Fresh.uuid () in
  let content = "first sent by a person\n" in
  let uri = "file://keyed/a-persons-first.md" in
  let first = fields "A person's first" uri in
  let id = A.recorded_id (A.upload w ~key ada first content) in
  let before = A.recorded_resources w in
  let job = Fresh.job_id () in
  let cited = [ ("jobId", job); ("attempt", "1"); ("sourceResourceId", id) ] in
  List.iter
    (fun (what, sent) ->
      holds_http_error what "upload-job-not-held"
        [
          ( "refusal",
            refusal ~channel:"yield:create" "unassigned-job"
              [ ("jobId", job); ("resourceId", id) ] );
        ]
        (A.upload w ~key ada (cited @ sent) content))
    [
      ("the upload sent again for a job nobody has taken", first);
      ("and with another name", fields "Another name" uri);
    ];
  Check.equal "the resources recorded" (strs before)
    (strs (A.recorded_resources w));
  Check.equal "the resource's events"
    (`List [ str "yield:created" ])
    (types_of (A.stored w (Resource id)))

let another_principal w =
  let ada = World.person_did w.A.world "ada" in
  let bea = World.person_did w.A.world "bea" in
  let key = Fresh.uuid () in
  let content = "one key text, two principals\n" in
  let adas =
    A.recorded_id
      (A.upload w ~key ada (fields "Ada's" "file://keyed/adas.md") content)
  in
  let beas =
    A.recorded_id
      (A.upload w ~key bea (fields "Bea's" "file://keyed/beas.md") content)
  in
  Check.that "the two principals' resources are two" (beas <> adas);
  Check.like "Ada's resource's events"
    (`List [ `Assoc [ ("type", str "yield:created"); ("userId", str ada) ] ])
    (`List (A.stored w (Resource adas)));
  Check.like "Bea's resource's events"
    (`List [ `Assoc [ ("type", str "yield:created"); ("userId", str bea) ] ])
    (`List (A.stored w (Resource beas)))

let with_a_clone_token w =
  let owner = A.person w "owner" in
  let source =
    A.created w owner.did
      [ ("name", "Cloned once"); ("storageUri", "file://keyed/cloned-once.md") ]
      "cloned once\n"
  in
  let token =
    A.string_member "token"
      (A.ask owner "yield:clone-token-requested" (on source))
  in
  let key = Fresh.uuid () in
  let stated =
    fields "The one clone" "file://keyed/the-one-clone.md"
    @ [ ("cloneToken", token) ]
  in
  let sent = form_with (made_with "A pen") :: stated in
  let content = "the clone\n" in
  let clone = A.recorded_id (A.upload w ~key owner.did sent content) in
  let before = A.recorded_resources w in
  let again = A.upload w ~key owner.did sent content in
  answered_with "the upload sent again" clone again;
  Check.equal "the upload sent again, said to be made otherwise"
    (`Int (http_status "upload-key-reused"))
    (`Int
       (A.upload w ~key owner.did
          (form_with (made_with "A pencil") :: stated)
          content)
         .status);
  Check.equal "the resources recorded" (strs before)
    (strs (A.recorded_resources w));
  Check.like "the clone's events"
    (`List
       [
         `Assoc
           [
             ("type", str "yield:cloned");
             ("userId", str owner.did);
             ("payload", `Assoc [ ("parentResourceId", str source) ]);
           ];
       ])
    (`List (A.stored w (Resource clone)))

let across_a_restart w =
  let ada = World.person_did w.A.world "ada" in
  let key = Fresh.uuid () in
  let sent = fields "Across a restart" "file://keyed/across-a-restart.md" in
  let content = "sent before a restart and after it\n" in
  let id = A.recorded_id (A.upload w ~key ada sent content) in
  A.restart w;
  let before = A.recorded_resources w in
  let again = A.upload w ~key ada sent content in
  answered_with "the upload sent again" id again;
  Check.equal "the resources recorded" (strs before)
    (strs (A.recorded_resources w));
  Check.equal "the resource's events"
    (`List [ str "yield:created" ])
    (types_of (A.stored w (Resource id)))

let tests implementations =
  with_archivist implementations "an upload sent again with its key"
    [
      case
        "is answered with the resource the first made, and nothing more is \
         stored or recorded"
        recorded_once;
      case "is the same upload when it spells what it was made with another way"
        spelled_otherwise;
      case "twice at once makes one resource, and both are answered with it"
        at_once;
      case
        "is refused 422 with other bytes or other fields, and nothing is \
         stored or recorded"
        other_fields_refused;
      case "is refused when it says what it was made with and the first did not"
        an_instrument_said_since;
      case
        "is refused as a first upload is when it cites a job that its sender \
         does not hold, whatever else differs"
        refused_by_the_record;
      case "from another principal is another key, and makes another resource"
        another_principal;
      case
        "carrying a clone token is answered with the clone the first made, \
         though the token is spent"
        with_a_clone_token;
      case
        "is answered with the resource the first made after the Archivist \
         restarts on the same tree"
        across_a_restart;
    ]
