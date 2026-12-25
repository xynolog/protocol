(* The range the stand-in Archivist reads of a request, held to the cases
   both suites put to a server, and what they do not reach. *)

open Xynolog_conformance
open Expect

let answered ~length headers =
  Byte_range.asked ~length (Http.Header.of_list headers)

let each_case () =
  List.iter
    (fun (bytes, cases) ->
      let length = String.length bytes in
      List.iter
        (fun (why, headers, answer) ->
          check why (answered ~length headers = answer))
        cases)
    [
      (Byte_range.bytes, Byte_range.cases);
      (Lazy.force Byte_range.large, Byte_range.large_cases);
    ]

let of_no_bytes () =
  List.iter
    (fun range ->
      check range (answered ~length:0 [ ("range", range) ] = Byte_range.Whole))
    [ "bytes=0-"; "bytes=0-0"; "bytes=-5"; "bytes=-0"; "bytes=5-" ]

let tests =
  List.map
    (fun (name, case) -> Testo.create ~category:[ "byte range" ] name case)
    [
      ("is read of a request as the contract says", each_case);
      ("is of nothing where there are no bytes: the whole", of_no_bytes);
    ]
