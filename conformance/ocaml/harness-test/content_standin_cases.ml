(* The stand-in Archivist answers a read of a resource's bytes as
   TRANSPORT-HTTP.md § Which representation is answered has it, and as the
   Archivist's operation declares: over HTTP, as a gateway asks it. *)

open Xynolog_conformance
open Expect
module Standin = Archivist_standin

(* [run standin read] with a stand-in of its own, where [read] asks it for a
   resource's bytes. Neither may have done what the Archivist's spec does not
   allow. *)
let with_standin run =
  let issuer = Issuer.start "https://kb.example" [] in
  Fun.protect ~finally:(fun () -> Issuer.close issuer) @@ fun () ->
  let standin = Standin.start issuer in
  Fun.protect ~finally:(fun () -> Standin.close standin) @@ fun () ->
  let token = Issuer.service issuer "xynolog-gateway" in
  let read ?(query = "") ?headers id =
    Call.call ~token ?headers standin.server.origin "GET"
      (Protocol.path_of Archivist "GET" "/resources/{id}/content" [ ("id", id) ]
      ^ query)
  in
  run standin read;
  match Dynarray.to_list standin.violations with
  | [] -> ()
  | violations -> failwith (String.concat "\n" violations)

let by_accept () =
  with_standin @@ fun standin read ->
  Accept.each_case ~holding:(Standin.holding standin) (fun id case ->
      Accept.holds case.why id case
        (read ~headers:(Accept.headers case.accept) id)
        ~described:(fun () -> Hashtbl.find standin.descriptions id))

(* A paper, a picture of it, and a read that asks for the picture. *)
let paper = "a paper"
let picture = "a picture of it"
let asking = Accept.headers [ "image/png" ]

let paper_and_picture (standin : Standin.t) =
  Hashtbl.replace standin.resources "res-1"
    (Standin.display "file://paper.pdf" "application/pdf");
  Hashtbl.replace standin.content "file://paper.pdf" paper;
  Standin.hold_beside standin "res-1"
    (Standin.file_as ~rel:"thumbnail" "file://paper.png" "image/png")
    picture;
  "res-1"

let by_checksum () =
  with_standin @@ fun standin read ->
  let id = paper_and_picture standin in
  let checksum = Standin.sha256 paper in
  let reply = read ~query:("?checksum=" ^ checksum) ~headers:asking id in
  check "it is given" (reply.status = 200 && reply.text = paper);
  Accept.says_which "the paper" ~named:true checksum reply

let by_range () =
  with_standin @@ fun standin read ->
  let id = paper_and_picture standin in
  let reply = read ~headers:(("range", "bytes=2-8") :: asking) id in
  Byte_range.holds "a range" ~media_type:"image/png" ~bytes:picture
    (Part (2, 8))
    reply;
  Accept.says_which "a range" ~named:false (Standin.sha256 picture) reply

(* A text is of what the paper is now, or it is not the paper's. *)
let with_a_text () =
  with_standin @@ fun standin read ->
  let id = paper_and_picture standin in
  let reply () =
    read ~headers:(Accept.headers [ Page_anchored_text.media_type ]) id
  and hold read_from text =
    Standin.hold_beside standin id
      (Standin.anchored_text id (Standin.sha256 read_from))
      text
  in
  let earlier = Page_anchored_text.saying "what it said"
  and present = Page_anchored_text.saying "what it says" in
  hold "the paper as it was" earlier;
  let refused = reply () in
  check
    (Printf.sprintf "the text of what it was is answered 406, not %d"
       refused.status)
    (refused.status = 406);
  hold paper present;
  let given = reply () in
  check "it is given the text of what it is"
    (given.status = 200 && given.text = present)

let with_no_display () =
  with_standin @@ fun standin read ->
  let id = paper_and_picture standin in
  Hashtbl.remove standin.content "file://paper.pdf";
  let reply = read ~headers:asking id in
  check
    (Printf.sprintf "it is answered 404, not %d" reply.status)
    (reply.status = 404);
  let described = Standin.description id "Described" in
  Hashtbl.replace standin.descriptions id described;
  Accept.describes "its description" described
    (read
       ~headers:
         (Accept.headers
            [ Definitions_schemas.Get_resource_response.media_type ])
       id)

let tests =
  List.map
    (fun (name, case) ->
      Testo.create ~category:[ "a read of the stand-in's bytes" ] name case)
    [
      ("is given what its Accept prefers, or a 406", by_accept);
      ("is given what its checksum names, whatever its Accept", by_checksum);
      ("is given a range of what its Accept prefers", by_range);
      ( "is given an anchored text of its present content, and of no other",
        with_a_text );
      ( "is given nothing in place of a display, but the description",
        with_no_display );
    ]
