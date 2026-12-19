(* What the suites hold a refused document to: the refusal, to the end of its
   line, with the fault's whole way and its reason. *)

open Xynolog_conformance
open Expect

let schema = "SmelterConfig"

let holds ?fault name =
  Boot_refusals.holds ~line:true ?fault ~service:Smelter ~schema name []

(* The line a Smelter refuses a document with [fault] in. *)
let refused_for fault =
  Protocol.fill_template (Boot_refusals.table ()).line
    [
      ( "refusal",
        Protocol.fill_template
          (Boot_refusals.refusal "invalid")
          [
            ("path", "/etc/xynolog/smelter.json");
            ("service", "smelter");
            ("schema", schema);
            ("fault", Boot_refusals.said fault);
          ] );
    ]

let holds_the_fault () =
  let fault = Boot_refusals.lacks "kb.domain" in
  let line = refused_for fault in
  let refuses what said = fails what "its output holds no line" said in
  holds ~fault "invalid" ("starting\n" ^ line ^ "\n");
  List.iter
    (fun (what, other) ->
      refuses what (fun () -> holds ~fault:other "invalid" line))
    [
      ("the member it is in", Boot_refusals.lacks "kb");
      ("the member by its last name", Boot_refusals.lacks "domain");
      ("the member for another reason", Boot_refusals.malformed "kb.domain");
      ("the document itself", Boot_refusals.malformed "");
    ];
  refuses "more than the fault on the line" (fun () ->
      holds ~fault "invalid" (line ^ ", and more"))

let is_asked_for_the_fault () =
  let line = refused_for (Boot_refusals.lacks "kb") in
  fails "invalid, with no fault" "held without the fault it says" (fun () ->
      holds "invalid" line);
  fails "a refusal that says no fault, with one" "says no fault" (fun () ->
      holds ~fault:(Boot_refusals.lacks "kb") "unnamed" line);
  fails "a fault the table has no words for" "has no words for a fault"
    (fun () -> Boot_refusals.said (Boot_refusals.lacks ""))

let tests =
  List.map
    (fun (name, case) ->
      Testo.create ~category:[ "a refused document" ] name case)
    [
      ( "is held to its first fault, by the whole way to it and its reason",
        holds_the_fault );
      ("is held to no refusal without the fault it says", is_asked_for_the_fault);
    ]
