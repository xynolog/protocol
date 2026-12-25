(* What the runner says of the query of a request a client sent. *)

open Xynolog_conformance
open Expect

let problems meth path =
  match Sdk_case.declared meth path with
  | Some (_, template, _) ->
      Sdk_case.query_problems
        (Protocol.operation Gateway meth template)
        (Sdk_case.queried path)
  | None -> failwith ("the gateway declares no " ^ meth ^ " " ^ path)

let as_declared () =
  List.iter
    (fun path ->
      check
        (path ^ ": " ^ String.concat "; " (problems "GET" path))
        (problems "GET" path = []))
    [
      "/resources/r1";
      "/resources/r1?";
      "/resources/r1?checksum=19e95faba16b";
      "/api/resources/r1?token=a.b.c";
      "/api/resources/r1?token=a.b.c&checksum=19e95faba16b";
    ]

let otherwise () =
  List.iter
    (fun (path, expected) ->
      let problems = problems "GET" path in
      check (path ^ ": " ^ String.concat "; " problems) (problems = expected))
    [
      ( "/resources/r1?version=2",
        [ "whose query says version, which the spec does not declare" ] );
      ( "/resources/r1?token=a.b.c",
        [ "whose query says token, which the spec does not declare" ] );
      ( "/resources/r1?checksum=19e9&checksum=459d",
        [ "whose query says checksum more than once" ] );
    ]

let tests =
  List.map
    (fun (name, case) ->
      Testo.create ~category:[ "a request's query" ] name case)
    [
      ("is taken as its operation declares it", as_declared);
      ( "is refused for what its operation does not declare, or said twice",
        otherwise );
    ]
