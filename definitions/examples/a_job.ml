(* A job as the queue has it, in each of the states Job tells apart. *)

type json = Yojson.Safe.t
type verb = Mark | Yield

let moment seconds : json =
  `String (Printf.sprintf "2026-10-01T00:00:%02d.000Z" seconds)

let alice : json = `String "did:web:kb.example.org:users:alice"
let bob : json = `String "did:web:kb.example.org:users:bob"
let numbered n = Printf.sprintf "job-%d" n
let res_1 : json = `String "res-1"

(* What a generation is to make, as its job tells everybody. *)
let generated =
  [ ("yields", `String "resource"); ("title", `String "A generated resource") ]

(* Job [n], which [asker] asked for, a mark job unless it says otherwise,
   created [n] seconds in and written [revision] times. [asked] is what it asks
   for, where a case has something of its own there, and [reached] how far its
   attempts got. [state] is what its status adds. *)
let job ?(verb = Mark) ?id ?(resource = res_1) ?(asker = alice) ?asked
    ?(retries = 0) ?(reached = []) status n ~revision state =
  let id = Option.value id ~default:(numbered n) in
  let type_, usual =
    match verb with
    | Mark -> ("mark", [ ("motivation", `String "highlighting") ])
    | Yield -> ("yield", generated)
  in
  let asked = Option.value asked ~default:usual in
  ( id,
    (`Assoc
       ([
          ("status", `String status);
          ( "metadata",
            `Assoc
              ([
                 ("id", `String id);
                 ("type", `String type_);
                 ("userId", asker);
                 ("created", moment n);
                 ("revision", `Int revision);
                 ("retryCount", `Int retries);
                 ("maxRetries", `Int 1);
               ]
              @ reached) );
          ("params", `Assoc (("resourceId", resource) :: asked));
        ]
       @ state)
      : json) )

(* An attempt that is over: its holder gave the job back, or it failed as
   [error] says. *)
let over ?(holder = bob) ?error attempt =
  ( "lastAttempt",
    `Assoc
      ([ ("attempt", `Int attempt); ("holder", holder); ("endedAt", moment 20) ]
      @
      match error with
      | Some error ->
          [ ("error", `String error); ("failureClass", `String "transient") ]
      | None -> []) )

(* The last attempt of a job that has failed [retries] times, and was to be
   tried again each time. *)
let set_back retries =
  if retries = 0 then [] else [ over ~error:"busy" retries ]

(* The attempt that is open, or was the last. *)
let attempted ?percentage ?(holder = bob) attempt =
  [
    ("attempt", `Int attempt);
    ("holder", holder);
    ("startedAt", moment 30);
    ( "progress",
      `Assoc
        (match percentage with
        | Some percentage -> [ ("percentage", percentage) ]
        | None -> []) );
  ]

let stop_requested =
  ("cancelRequested", `Assoc [ ("by", alice); ("at", moment 35) ])

let pending ?verb ?id ?resource ?asker ?asked ?(retries = 0) ?reached ?last n
    ~revision =
  job ?verb ?id ?resource ?asker ?asked ~retries ?reached "pending" n ~revision
    (match last with Some last -> [ last ] | None -> set_back retries)

let running ?verb ?resource ?asker ?asked ?(retries = 0) ?reached ?holder
    ?worker ?attempt ?last ?percentage ?(stop_asked = false) n ~revision =
  job ?verb ?resource ?asker ?asked ~retries ?reached "running" n ~revision
    (attempted ?percentage ?holder (Option.value attempt ~default:(retries + 1))
    @ [ ("heardAt", moment 31) ]
    @ (match worker with Some id -> [ ("worker", id) ] | None -> [])
    @ (match last with Some last -> [ last ] | None -> set_back retries)
    @ if stop_asked then [ stop_requested ] else [])

(* What stands beside a job that is done. *)
let marks_made annotations =
  ("made", `Assoc [ ("annotations", `Int annotations) ])

let resource_made resource =
  ( "made",
    `Assoc
      [
        ("resourceId", `String resource);
        ("resourceName", `String "A generated resource");
      ] )

let found n = ("result", `Assoc [ ("found", `Int n) ])

let complete ?verb ?resource ?asker ?asked ?(retries = 0) ?holder ?attempt
    ?percentage ?(says = [ marks_made 2; found 2 ]) n ~revision =
  job ?verb ?resource ?asker ?asked ~retries "complete" n ~revision
    (attempted ?percentage ?holder (Option.value attempt ~default:(retries + 1))
    @ [ ("completedAt", moment 40) ]
    @ says)

let failed ?verb ?resource ?asker ?asked ?(retries = 1) ?holder ?percentage
    ?(error = "the model refused") n ~revision =
  job ?verb ?resource ?asker ?asked ~retries "failed" n ~revision
    (attempted ?percentage ?holder (retries + 1)
    @ [
        ("completedAt", moment 40);
        ("error", `String error);
        ("failureClass", `String "deterministic");
      ])

(* One that nobody had taken, unless it says how far its holder was. *)
let cancelled ?verb ?resource ?asker ?holder ?percentage n ~revision =
  job ?verb ?resource ?asker "cancelled" n ~revision
    ((match percentage with
       | Some percentage -> attempted ~percentage ?holder 1
       | None -> [])
    @ [ ("completedAt", moment 40); stop_requested ])
