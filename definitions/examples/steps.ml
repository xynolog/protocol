(* The steps that more than one suite of the corpus is written with. *)

open Xynolog_protocol.Corpus.Case

type json = Yojson.Safe.t

(* A value the run has under this name, or has from now on. *)
let variable name : json = `Assoc [ ("$var", `String name) ]

(* A value that is none the run has seen, and has this name from now on. *)
let fresh name : json = `Assoc [ ("$fresh", `String name) ]
let resource = variable "r1"

(* Whom the client signs in as. *)
let asker = variable "client"

let emitted ?correlation channel payload =
  Backend
    {
      backend = Emit;
      with_ =
        Some
          (("channel", `String channel)
           ::
           (match correlation with
           | Some name -> [ ("correlationId", variable name) ]
           | None -> [])
          @ [ ("payload", `Assoc payload) ]);
      turned_away = None;
    }

let answered ~correlation channel (_, job) =
  emitted ~correlation channel [ ("response", job) ]

let status ~correlation job = answered ~correlation "job:status-result" job

let not_found ~correlation =
  emitted ~correlation "job:status-failed"
    [ ("message", `String "Job not found"); ("code", `String "not-found") ]

let announced (id, job) =
  emitted "job:announce" [ ("jobId", `String id); ("job", job) ]

(* The queue has no job of this id any longer. *)
let let_go id = emitted "job:announce" [ ("jobId", `String id) ]

(* The channels the backend takes what is sent on, and leaves it to the case to
   answer. *)
let listens channels =
  Backend
    {
      backend = Listen;
      with_ =
        Some
          [ ("channels", `List (List.map (fun name -> `String name) channels)) ];
      turned_away = None;
    }

(* A call of the driver's, answered before the next step, or, with [as_], while
   the case goes on. *)
let driven ?as_ driver with_ =
  Driver { driver; with_ = Some with_; returns = None; fails = None; as_ }

(* A resource opened by a client that has no position in its scope yet.

   The client asks for what is observed at once, and its stream comes to carry
   the scope a moment later. The gateway then says where the scope begins
   (`bus:resume-gap`, contract/CACHE-SEMANTICS.md B13), and the client asks
   again, once, for what it holds of the resource. [stream_waits] keeps the new
   stream from opening until [stream_comes], so that what a case says of the
   first ask is over before the second one. *)

let stream_waits =
  Backend
    {
      backend = Hold;
      with_ = Some [ ("wire", `String "POST /bus/subscribe") ];
      turned_away = None;
    }

(* Long enough for a client to take in what it was just answered, and for the
   window its asking again opened to close (B19), so that the next event has it
   ask at once. *)
let at_rest = Quiet { quiet = 300 }

let stream_comes =
  Backend { backend = Release; with_ = None; turned_away = None }

let carries scopes = Scopes { scopes = List.map variable scopes }

let observes query ?(of_ = "r1") observer =
  Observe
    {
      observe =
        {
          query;
          resource = Some (variable of_);
          annotation = None;
          conversation = None;
          run = None;
          search = None;
          filters = None;
        };
      as_ = observer;
    }

let shows observer value =
  Reaches
    {
      reaches = observer;
      state = `Assoc [ ("status", `String "ready"); ("value", value) ];
    }

(* An event of the resource's record. [live], it is published on the
   resource's scope as well, to whoever's stream carries it. *)
let recorded ?(of_ = "r1") ?(live = false) channel sequence =
  Backend
    {
      backend = Record;
      with_ =
        Some
          ([
             ("resource", variable of_);
             ("channel", `String channel);
             ("sequence", `Int sequence);
           ]
          @ if live then [ ("live", `Bool true) ] else []);
      turned_away = None;
    }

let asks_for operation ?(of_ = "r1") ?(also = []) as_ =
  Bus_fetch
    {
      fetch = operation;
      payload = Some (`Assoc (("resourceId", variable of_) :: also));
      as_;
    }

let responds ~correlation channel response =
  emitted ~correlation channel [ ("response", `Assoc response) ]

let asks_for_resource ?of_ as_ = asks_for "browse:resource-requested" ?of_ as_

let resource_is ?(sequence = 1) ~correlation resource =
  responds ~correlation "browse:resource-result"
    [ ("resource", variable resource); ("lastSequence", `Int sequence) ]

let asks_for_events ?of_ as_ = asks_for "browse:events-requested" ?of_ as_

let no_events ?(of_ = "r1") ~correlation () =
  responds ~correlation "browse:events-result"
    [ ("events", `List []); ("total", `Int 0); ("resourceId", variable of_) ]

(* The annotation [a1]. *)
let asks_for_annotation as_ =
  asks_for "browse:annotation-requested"
    ~also:[ ("annotationId", variable "a1") ]
    as_

let annotation_is ~correlation annotation =
  responds ~correlation "browse:annotation-result"
    [
      ("annotation", annotation);
      ("resource", `Null);
      ("resolvedResource", `Null);
    ]

let mark motivation : json =
  `Assoc
    [
      ("@context", `String "http://www.w3.org/ns/anno.jsonld");
      ("type", `String "Annotation");
      ("id", variable "a1");
      ("motivation", `String motivation);
      ("target", `Assoc [ ("source", resource) ]);
      ("created", `String "2026-01-01T00:00:00.000Z");
    ]

(* What the record has as the resource's annotations, and the client's read of
   them, which is answered with that. *)
let annotations_are annotations =
  Backend
    {
      backend = Annotations;
      with_ =
        Some
          [
            ("resource", resource);
            ( "annotations",
              `Assoc
                [
                  ("annotations", `List annotations);
                  ("total", `Int (List.length annotations));
                ] );
          ];
      turned_away = None;
    }

let reads_annotations =
  Http_fetch
    {
      fetch = "GET /resources/{id}/annotations";
      params = Some (`Assoc [ ("id", resource) ]);
      status = None;
    }

let named name : json =
  `Assoc
    [
      ("@context", `String "https://schema.org/");
      ("@id", `String "one");
      ("name", `String name);
      ("representations", `List []);
    ]

(* A client with the short waits of a live case. *)
let opened =
  driven "open"
    [
      ( "timing",
        `Assoc
          [
            ("busRequestTimeoutMs", `Int 5000);
            ("invalidationWindowMs", `Int 100);
            ("reconnectMs", `Int 50);
            ("lazyRemoveMs", `Int 50);
            ("lingerMs", `Int 50);
          ] );
    ]

(* The gap that says where the scope of [of_] begins on a stream, as a driver
   that listens for it reports it. *)
let begins ?(of_ = "r1") at =
  Frame
    {
      frame = "bus:resume-gap";
      is =
        `Assoc
          [
            ( "payload",
              `Assoc
                [
                  ("scope", variable of_);
                  ("reason", `String "no-last-event-id");
                  ("metadata", `Assoc [ ("sequenceNumber", `Int at) ]);
                ] );
            ("scope", variable of_);
          ];
    }
