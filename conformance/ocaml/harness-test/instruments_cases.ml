(* What the suites send as an instrument, held to the schema that says what
   one is: what they send as allowed it takes, and what they send as refused
   it refuses, a setting for itself and nothing beside it. *)

open Xynolog_conformance
open Expect

let allows () =
  check
    (String.concat "; " (Instruments.refusals Instruments.allowed))
    (Instruments.refusals Instruments.allowed = [])

(* [said] with none of its settings named [name]. *)
let rec without name : Yojson.Safe.t -> Yojson.Safe.t = function
  | `Assoc members ->
      `Assoc
        (List.filter_map
           (fun (key, value) ->
             if key = name then None else Some (key, without name value))
           members)
  | `List items -> `List (List.map (without name) items)
  | other -> other

let refuses () =
  List.iter
    (fun ({ why; said; setting } : Instruments.refused) ->
      check (why ^ " is refused") (Instruments.refusals said <> []);
      Option.iter
        (fun name ->
          check
            (why ^ " is refused for that setting alone")
            (Instruments.refusals (without name said) = []))
        setting)
    (Instruments.refused ())

(* A refusal is held to naming the setting and to repeating none of it. *)
let holds_a_refusal () =
  let refused =
    List.find
      (fun (r : Instruments.refused) -> r.setting = Some "apiKey")
      (Instruments.refused ())
  in
  let holds = Instruments.holds_refusal "the refusal" refused in
  holds "/instrument/0/settings may not have apiKey";
  fails "a refusal that names no setting" "does not contain" (fun () ->
      holds "/instrument/0/settings is not one the schema allows");
  fails "a refusal that repeats what it held" "repeats the setting" (fun () ->
      holds
        (Printf.sprintf "{\"apiKey\":\"%s\"} may not have apiKey"
           Instruments.unrepeated))

(* A command nobody sends with an instrument would be held to nothing, and a
   service that keeps none of what it says would pass. *)
let sent_by_every_command () =
  let shown channels = String.concat " " (List.sort compare channels) in
  let may = (Protocol.tables ()).bus_registry.instrument.takes in
  let sent =
    Archivist_suite.Instrument.channels @ Dispatcher_suite.Instrument.channels
  in
  check
    (Printf.sprintf "may say one: %s; are sent with one: %s" (shown may)
       (shown sent))
    (shown sent = shown may)

let tests =
  List.map
    (fun (name, case) -> Testo.create ~category:[ "instruments" ] name case)
    [
      ("are what the schema allows", allows);
      ("are refused by the schema, each for the reason given", refuses);
      ("have their refusals held to naming the setting alone", holds_a_refusal);
      ( "are sent by the archivist and dispatcher suites, between them, with \
         every command that may say one",
        sent_by_every_command );
    ]
