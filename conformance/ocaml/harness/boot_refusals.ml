(* What a service writes when it will not start on its document or its
   environment, as definitions/tables/service_environment/boot_refusals.ml
   states it: a refusal, word for word, each placeholder filled as its row
   says. A placeholder whose value varies (a path the harness did not
   choose, a system's or a parser's reason) is held to be some text on
   its line; every other is filled from what the case gives. *)

open Xynolog_protocol
module Table = Tables.Service_environment_boot_refusals
module Fault_words = Tables.Client_fault_words

let table () = (Protocol.tables ()).service_environment_boot_refusals

let refusal name =
  match
    List.find_opt
      (fun (r : Table.refusals_item) -> r.name = name)
      (table ()).refusals
  with
  | Some r -> r.refusal
  | None ->
      failwith
        ("definitions/tables/service_environment/boot_refusals.ml states no \
          refusal " ^ name)

(* A document's first fault: its reason, and the way to the member at fault,
   the names on it joined by dots. *)
type fault = Fault_words.frame_refusal_reason * string

let lacks member : fault = (Lacks, member)
let malformed member : fault = (Malformed, member)

(* What every SDK says of [fault], as definitions/tables/client/fault_words.ml
   states it. *)
let said ((reason, member) : fault) =
  match
    List.find_opt
      (fun (f : Fault_words.faults_item) ->
        f.reason = reason && f.of_member = (member <> ""))
      (Protocol.tables ()).client_fault_words.faults
  with
  | Some f -> Protocol.fill_template f.said [ ("member", member) ]
  | None ->
      failwith
        (Printf.sprintf
           "definitions/tables/client/fault_words.ml has no words for a fault \
            of %S"
           member)

let exit_code () = (table ()).exit_code
let placeholder = Re.Perl.compile_pat {|\{([A-Za-z]+)\}|}

(* [template] as a pattern: its text as it is, each placeholder [fill] gives
   as its value or [held] as a pattern, and any other as some text on one
   line. *)
let pattern_of ?(held = []) template fill =
  let rec pieces at =
    match Re.exec_opt ~pos:at placeholder template with
    | None -> [ Re.str (String.sub template at (String.length template - at)) ]
    | Some found ->
        let start = Re.Group.start found 0 and stop = Re.Group.stop found 0 in
        let name = Re.Group.get found 1 in
        Re.str (String.sub template at (start - at))
        :: (match (List.assoc_opt name fill, List.assoc_opt name held) with
        | Some value, _ -> Re.str value
        | None, Some pattern -> pattern
        | None, None -> Re.rep1 (Re.compl [ Re.char '\n' ]))
        :: pieces stop
  in
  Re.seq (pieces 0)

(* What fills the refusal [name] as [service] writes it: the service's own
   name, its document's schema, [fill], and the document's first [fault],
   which a refusal that says one is never asked for without. *)
let fill_of ?fault ~service ~schema name fill =
  let says_fault = Re.execp (Re.compile (Re.str "{fault}")) (refusal name) in
  [
    ("service", Protocol.Service_rows.services_item_value service);
    ("schema", schema);
  ]
  @ (match (fault, says_fault) with
    | Some fault, true -> [ ("fault", said fault) ]
    | None, false -> []
    | None, true ->
        failwith ("the refusal " ^ name ^ " is held without the fault it says")
    | Some _, false -> failwith ("the refusal " ^ name ^ " says no fault"))
  @ fill

(* The refusal [name] as a pattern, as [service] writes it. *)
let refusal_pattern ?fault ~service ~schema name fill =
  pattern_of (refusal name) (fill_of ?fault ~service ~schema name fill)

(* The refusal [name] as [service] writes it, in its line. *)
let line_pattern ?fault ~service ~schema name fill =
  pattern_of
    ~held:[ ("refusal", refusal_pattern ?fault ~service ~schema name fill) ]
    (table ()).line []

let shown_fill fill =
  String.concat ", " (List.map (fun (k, v) -> Printf.sprintf "%s=%S" k v) fill)

(* Fail unless [output] holds the refusal [name] of [service], to the end of
   its line: the refusal alone, or, with [line], the line it is written in. *)
let holds ?(line = false) ?fault ~service ~schema name fill output =
  let pattern =
    (if line then line_pattern else refusal_pattern)
      ?fault ~service ~schema name fill
  in
  if not (Re.execp (Re.compile (Re.seq [ pattern; Re.eol ])) output) then
    failwith
      (Printf.sprintf "its output holds no %s %S, given %s:\n%s"
         (if line then "line " ^ (table ()).line ^ " of the refusal"
          else "refusal")
         (refusal name)
         (shown_fill (fill_of ?fault ~service ~schema name fill))
         output)
