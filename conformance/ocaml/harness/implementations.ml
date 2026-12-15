(* The implementations a run is held to, read from the JSON file it names:
   [--implementations <manifest>] on the program's command line. There is
   no default. Nothing in specs/src states the file's shape: this decoder
   is its one statement, and decodes it with the compiler's strict decoder
   (Decode): an unknown member, a missing one and a wrong type are each
   refused.

   Every list of strings in it is the argument list a suite starts a process
   with. An argument that starts with ./ or ../ is a path, resolved against
   the file's own directory. *)

type weaver = { command : string list; health_port : int }

(* How an SDK's live driver is started, and the tier of the live corpus the
   SDK is held to: fleet, what every live layer does, or parity, all of
   CACHE-SEMANTICS. *)
type live = {
  live_command : string list;
  tier : Xynolog_protocol.Tables.Conformance_case.tier;
}

(* An SDK's drivers, the programs the SDK and worker suites talk to in its
   place (conformance/sdk/README.md, "The driver protocol"): how its wire
   driver is started, its live driver, its worker driver when it has a
   worker's surface, and the wire cases its driver cannot be put through,
   each with why. The suite holds an exemption as it holds a case: the
   driver must answer unsupported to what the case asks. *)
type sdk = {
  wire : string list option;
  live : live option;
  worker : string list option;
  exempt : (string * string) list option;
}

type t = {
  gateway : string list;
  dispatcher : string list;
  archivist : string list;
  sdks : (string * sdk) list;
  weavers : (string * weaver) list;
  workers : (string * string list) list;
  smelters : (string * string list) list;
  librarians : (string * string list) list;
  model_catalogue : string option;
}

let decode base =
  let resolved value =
    if
      String.starts_with ~prefix:"./" value
      || String.starts_with ~prefix:"../" value
    then Filename.concat base value
    else value
  in
  let command = Decode.list (fun cursor -> resolved (Decode.string cursor)) in
  Decode.obj (fun o ->
      let gateway = Decode.required o "gateway" command in
      let dispatcher = Decode.required o "dispatcher" command in
      let archivist = Decode.required o "archivist" command in
      let sdks =
        Decode.required o "sdks"
          (Decode.map
             (Decode.obj (fun d ->
                  {
                    wire = Decode.optional d "wire" command;
                    live =
                      Decode.optional d "live"
                        (Decode.obj (fun l ->
                             {
                               live_command =
                                 Decode.required l "command" command;
                               tier =
                                 Decode.required l "tier"
                                   Xynolog_protocol.Tables.Conformance_case.tier;
                             }));
                    worker = Decode.optional d "worker" command;
                    exempt =
                      Decode.optional d "exempt" (Decode.map Decode.string);
                  })))
      in
      let workers = Decode.required o "workerServices" (Decode.map command) in
      let weavers =
        Decode.required o "weaverServices"
          (Decode.map
             (Decode.obj (fun w ->
                  {
                    command = Decode.required w "command" command;
                    health_port = Decode.required w "healthPort" Decode.int;
                  })))
      in
      let smelters = Decode.required o "smelterServices" (Decode.map command) in
      let librarians =
        Decode.required o "librarianServices" (Decode.map command)
      in
      let model_catalogue =
        Decode.optional o "modelCatalogue" (fun cursor ->
            resolved (Decode.string cursor))
      in
      {
        gateway;
        dispatcher;
        archivist;
        sdks;
        weavers;
        workers;
        smelters;
        librarians;
        model_catalogue;
      })

let read file =
  let absolute =
    if Filename.is_relative file then Filename.concat (Sys.getcwd ()) file
    else file
  in
  match
    Decode.parse_file
      ~root:(Filename.dirname absolute)
      (Filename.basename absolute)
  with
  | Error error -> failwith (Decode.error_to_string error)
  | Ok json -> (
      match Decode.run ~file json (decode (Filename.dirname absolute)) with
      | Ok implementations -> implementations
      | Error error ->
          failwith
            ("The implementations file is not of the shape \
              conformance/ocaml/harness/implementations.ml reads: "
            ^ Decode.error_to_string error))

(* The one implementation of a service that the [suite] suite starts: the
   only entry of its map, whatever its name. A second implementation is
   judged by a run of its own, with a file of its own. So a suite refuses a
   map of none or of several when it takes its entry, and the decoder holds
   no map to a size: a file whose service maps are empty serves every suite
   that starts none. *)
let only ~suite service = function
  | [ (_, implementation) ] -> implementation
  | [] ->
      failwith
        (Printf.sprintf
           "the %s suite starts the one %s the implementations file names, and \
            it names none"
           suite service)
  | entries ->
      failwith
        (Printf.sprintf
           "the %s suite starts the one %s the implementations file names, and \
            it names %d: %s. Another implementation is judged by a run of its \
            own, with a file of its own"
           suite service (List.length entries)
           (String.concat ", " (List.map fst entries)))
