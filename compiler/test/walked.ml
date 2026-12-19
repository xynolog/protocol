(* walked.exe: the walk over the model ([Spec.stamp]), as definitions/ writes
   it, gives each JSON Schema and each reference the model holds where its
   file holds it. At the pointer it is given, the file as the printer writes
   it holds that schema, its members in any order, or that reference's
   "$ref"; every "$ref" the files hold is one the walk gives; and every
   schema a member [schema], [calls], [returns], [stream] or [list] holds, a
   lone "$ref" or one that states a "type", is one the walk gives, but within
   the body a provider is sent: its members are the provider's own. *)

let failures = ref 0

let fail fmt =
  Printf.ksprintf
    (fun message ->
      incr failures;
      prerr_endline message)
    fmt

let spec =
  match Definitions.spec with
  | Ok spec -> spec
  | Error errors ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
      exit 1

let printed = Spec.files spec
let schemas = ref []
let references = ref []

let () =
  ignore
    (Spec.stamp
       {
         Author.reference =
           (fun file pointer reference ->
             references := (file, pointer, reference) :: !references;
             reference);
         schema =
           (fun file pointer schema ->
             schemas := (file, pointer, schema) :: !schemas);
       }
       spec)

let at file pointer =
  Option.bind (List.assoc_opt file printed) (Decode.at_pointer pointer)

(* [json] as the printer spells it with each object's members in order of
   name: two values spelled the same are the same JSON. *)
let spelled json = Repository.canonical (Yojson.Safe.sort json)

let () =
  List.iter
    (fun (file, pointer, schema) ->
      if
        Option.map spelled (at file pointer)
        <> Some (spelled (Schema.encode schema))
      then
        fail "%s: %s: the walk gives a schema the file does not hold there" file
          pointer)
    !schemas;
  List.iter
    (fun (file, pointer, (reference : Decode.reference)) ->
      if at file pointer <> Some (`String reference.target) then
        fail "%s: %s: the walk gives a reference the file does not hold there"
          file pointer)
    !references

(* Every "$ref" of [json] that names something, in [file], by its pointer: a
   property of that name is a schema, and names nothing. *)
let rec written file pointer (json : Yojson.Safe.t) =
  match json with
  | `Assoc members ->
      List.concat_map
        (fun (key, value) ->
          let at = pointer ^ "/" ^ Decode.escape key in
          (match (key, value) with
            | "$ref", `String _ -> [ (file, at) ]
            | _ -> [])
          @ written file at value)
        members
  | `List items ->
      List.concat
        (List.mapi
           (fun i item -> written file (pointer ^ "/" ^ string_of_int i) item)
           items)
  | _ -> []

(* Every schema of [json] that a member [schema], [calls], [returns],
   [stream] or [list] holds, a lone "$ref" or one that states a "type", in
   [file], by its pointer, but for what a provider is sent. *)
let rec stated file pointer (json : Yojson.Safe.t) =
  match json with
  | `Assoc members ->
      List.concat_map
        (fun (key, value) ->
          let at = pointer ^ "/" ^ Decode.escape key in
          (match (key, value) with
            | ( ("schema" | "calls" | "returns" | "stream" | "list"),
                `Assoc schema )
              when List.mem_assoc "type" schema
                   || List.map fst schema = [ "$ref" ] ->
                [ (file, at) ]
            | _ -> [])
          @
          if file = "inference/driver-cases.json" && key = "body" then []
          else stated file at value)
        members
  | `List items ->
      List.concat
        (List.mapi
           (fun i item -> stated file (pointer ^ "/" ^ string_of_int i) item)
           items)
  | _ -> []

let () =
  let given = Hashtbl.create 65536 in
  List.iter
    (fun (file, pointer, _) -> Hashtbl.replace given (file, pointer) ())
    !schemas;
  List.iter
    (fun (file, pointer) ->
      if not (Hashtbl.mem given (file, pointer)) then
        fail "%s: %s: holds a schema the walk does not give" file pointer)
    (List.concat_map (fun (file, json) -> stated file "" json) printed)

let () =
  let walked =
    List.sort compare
      (List.map (fun (file, pointer, _) -> (file, pointer)) !references)
  in
  let held =
    List.sort compare
      (List.concat_map (fun (file, json) -> written file "" json) printed)
  in
  List.iter
    (fun (file, pointer) ->
      if not (List.mem (file, pointer) walked) then
        fail "%s: %s: holds a $ref the walk does not give" file pointer)
    held;
  if List.length walked <> List.length held then
    fail "the walk gives %d references, and the files hold %d"
      (List.length walked) (List.length held);
  if !schemas = [] then fail "the walk gives no schema";
  if !failures > 0 then (
    Printf.eprintf "%d failures\n" !failures;
    exit 1)
