(* A job by the log of its resource (ARCHIVIST.md § A job): what the
   dispatcher has the Archivist append there, sent in the dispatcher's place. *)

module A = Archivist_world

let str s = `String s

type t = {
  id : string;
  resource_id : string;  (** Its resource, whose log has its events. *)
  does : (string * Yojson.Safe.t) list;
      (** Its type and, for a [yield] job, what it yields. *)
  requester : string;  (** The DID of whoever it is for. *)
  dispatcher : A.client;
}

let marks : (string * Yojson.Safe.t) list = [ ("jobType", str "mark") ]

let yields what : (string * Yojson.Safe.t) list =
  [ ("jobType", str "yield"); ("yields", str what) ]

(* A job on [resource_id] for [requester], which nobody has taken. *)
let asked ?(does = marks) dispatcher ~requester resource_id =
  { id = Fresh.job_id (); resource_id; does; requester; dispatcher }

(* What every event of [job] says of it. *)
let described job = ("jobId", str job.id) :: job.does

(* What [job:append] says of [job], [after] so many of its events: an event of
   [type_] with [members] beside what each says of the job, or none. *)
let command ?event ~after job =
  `Assoc
    ([
       ("resourceId", str job.resource_id);
       ("jobId", str job.id);
       ("after", `Int after);
     ]
    @
    match event with
    | None -> []
    | Some (type_, members) ->
        [
          ( "event",
            `Assoc
              [
                ("type", str type_);
                ("payload", `Assoc (described job @ members));
              ] );
        ])

(* The answer to it. *)
let append ?event ~after job =
  A.ask job.dispatcher "job:append" (command ?event ~after job)

(* How the job stands by the log, which it leaves as it is. *)
let stands job = append ~after:0 job

let count answer =
  match Check.at answer [ "count" ] with
  | `Int n -> n
  | other -> failwith (Check.shown other ^ " is no count")

(* The last attempt an answer tells of: 0 where nobody has taken the job. *)
let last_attempt answer =
  match Check.list answer [ "events" ] with
  | first :: _ -> (
      match Protocol.at first [ "payload"; "attempt" ] with
      | Some (`Int n) -> n
      | Some other -> failwith (Check.shown other ^ " is no attempt")
      | None -> 0)
  | [] -> 0

(* [type_] with [members] is appended to what the log has: the answer. *)
let appended job type_ members =
  let after = count (stands job) in
  let answer = append ~event:(type_, members) ~after job in
  Check.equal
    ("the job's events, with its " ^ type_)
    (`Int (after + 1))
    (`Int (count answer));
  answer

(* [holder] takes the job: the attempt that begins. *)
let taken job (holder : A.client) =
  let attempt = last_attempt (stands job) + 1 in
  ignore
    (appended job "job:assigned"
       [
         ("attempt", `Int attempt);
         ("holder", str holder.did);
         ("requester", str job.requester);
       ]
      : Yojson.Safe.t);
  attempt

(* The two members by which [holder]'s word of [attempt] is told from
   another's. *)
let of_attempt (holder : A.client) attempt =
  [ ("attempt", `Int attempt); ("holder", str holder.did) ]

(* How an attempt can end: what each event says beside [of_attempt]. *)
let ends job =
  [
    ("job:completed", []);
    ( "job:failed",
      [ ("error", str "the model was unavailable"); ("willRetry", `Bool true) ]
    );
    ("job:released", []);
    ( "job:cancelled",
      [
        ("requester", str job.requester);
        ("cancelRequestedBy", str job.requester);
      ] );
  ]

(* [holder]'s [attempt] ends with [type_]. *)
let over job holder attempt type_ =
  ignore
    (appended job type_ (of_attempt holder attempt @ List.assoc type_ (ends job))
      : Yojson.Safe.t)

(* How a write says that it is for [job], in [attempt]: a command's members. *)
let cited job attempt : (string * Yojson.Safe.t) list =
  [ ("jobId", str job.id); ("attempt", `Int attempt) ]

(* The same as fields of an upload's form, which are text. *)
let in_a_form cited =
  List.map
    (fun (name, value) ->
      ( name,
        match value with
        | `String text -> text
        | `Int n -> string_of_int n
        | other -> failwith (Check.shown other ^ " is no field of a form") ))
    cited
