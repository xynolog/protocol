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
