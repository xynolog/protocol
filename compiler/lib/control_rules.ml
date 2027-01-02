(* control/methods.json names each schema of the control API by its [$id],
   as a [$ref] does: the version's, the error data's, each method's params and
   result, and each notification's params. Each names a schema some file
   states, and that schema is control/'s. A name not under [Decode.base] is
   its table's schema's to refuse, by its pattern. Each notification a method
   sends is one the table states, from the launcher.

   control/RunService.json, the services a run runs, names the seven
   service-telemetry/telemetry.json names, in its order. That list is in the
   table's schema, which no control schema refers to, so it is stated twice
   and held so.

   A method gives up its turn only where it has one: where it is exclusive.

   control/service-groups.json states each service role's group. Its groups,
   in order, are control/ServiceGroup.json's, and its roles, read in order,
   are control/ServiceRole.json's: each role in exactly one group, the enum
   and the table stated twice and held so. RunService's services are roles.

   control/RootsInitParams.json's [inference], the providers a local stack
   is generated for, names some of components/schemas/InferenceProvider.json's,
   each once: it is a subset stated by hand, and held to the vocabulary.

   control/rpc-codes.json states each JSON-RPC code the API answers with,
   each once. Each control code of errors/codes.json is answered under one
   of them, its [rpc]. The code of an answer that a table of cases states
   (request-cases.json, sequence-cases.json, lean-sequence-cases.json) is one
   of them, and its data is what the code's row says:
   - under a code with [data] (-32603, E4), that data, of a control code;
   - under a code some control code is answered under (-32602, -32000: V1,
     P1, E2), a control code answered under it, retryable as that code is
     (E3);
   - under any other, none.
   An answer's data has [mayStillRun] where its code is control.cancelled,
   and nowhere else.

   A request case whose line is a JSON object naming a method names one the
   methods table states, or a notification it states: only a case answered
   with -32601 (F4) names neither.

   A line of a sequence is a JSON-RPC 2.0 message: a request of a method the
   table states, under an id that RequestId.json has, or a notification from
   the client, under none. Its params are what that one's schema has. A
   request that is answered under no id is refused for its id alone, so
   nothing is asked of its method, nor of its params. Whether each step can
   happen, and what comes of it, is Lean's to say (lean/). *)

let file = "control/methods.json"
let area = "control/"
let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token
let run_service = "control/RunService.json"
let telemetry = "service-telemetry/ServiceTelemetryTelemetry.json"

let telemetry_services =
  "/properties/spans/items/properties/services/items/enum"

let words = function
  | Some (`List items) ->
      Some (List.filter_map (function `String s -> Some s | _ -> None) items)
  | _ -> None

let shown = function
  | Some names -> "[" ^ String.concat "," names ^ "]"
  | None -> "none"

let run_services ~(read_json : string -> Yojson.Safe.t option) =
  let at file pointer =
    words (Option.bind (read_json file) (Decode.at_pointer pointer))
  in
  let named = at run_service "/enum"
  and owned = at telemetry telemetry_services in
  if named <> None && named = owned then []
  else
    [
      {
        Decode.file = run_service;
        pointer = "/enum";
        message =
          Printf.sprintf "names %s, where %s names %s" (shown named) telemetry
            (shown owned);
      };
    ]

let service_groups = "control/service-groups.json"
let service_role = "control/ServiceRole.json"

let grouped_roles ~(read_json : string -> Yojson.Safe.t option)
    (table : Tables.Control_service_groups.t) =
  let module T = Tables.Control_service_groups in
  let refuse file pointer message = { Decode.file; pointer; message } in
  let groups = List.map (fun (row : T.groups_item) -> row.group) table.groups
  and roles =
    List.concat_map (fun (row : T.groups_item) -> row.roles) table.groups
  in
  let names value items = shown (Some (List.map value items)) in
  (if groups = T.service_group_all then []
   else
     [
       refuse service_groups "/groups"
         (Printf.sprintf "names the groups %s, where ServiceGroup names %s"
            (names T.service_group_value groups)
            (names T.service_group_value T.service_group_all));
     ])
  @ (if roles = T.service_role_all then []
     else
       [
         refuse service_groups "/groups"
           (Printf.sprintf "names the roles %s, where ServiceRole names %s"
              (names T.service_role_value roles)
              (names T.service_role_value T.service_role_all));
       ])
  @
  let role_names = List.map T.service_role_value T.service_role_all in
  match
    words (Option.bind (read_json run_service) (Decode.at_pointer "/enum"))
  with
  | Some run when List.for_all (fun s -> List.mem s role_names) run -> []
  | run ->
      [
        refuse run_service "/enum"
          (Printf.sprintf "names %s, which are not some of %s's %s" (shown run)
             service_role (shown (Some role_names)));
      ]

let roots_init_params = "control/RootsInitParams.json"
let inference_provider = "components/schemas/InferenceProvider.json"

let local_providers ~(read_json : string -> Yojson.Safe.t option) =
  let at file pointer =
    words (Option.bind (read_json file) (Decode.at_pointer pointer))
  in
  let named = at roots_init_params "/properties/inference/enum"
  and providers = at inference_provider "/enum" in
  match (named, providers) with
  | Some named, Some providers
    when named <> []
         && List.for_all (fun p -> List.mem p providers) named
         && List.length (List.sort_uniq compare named) = List.length named ->
      []
  | _ ->
      [
        {
          Decode.file = roots_init_params;
          pointer = "/properties/inference/enum";
          message =
            Printf.sprintf "names %s, which are not some of %s's %s"
              (shown named) inference_provider (shown providers);
        };
      ]

let turns (table : Tables.Control_methods.t) =
  List.concat
    (List.mapi
       (fun m (method_ : Tables.Control_methods.methods_item) ->
         if method_.gives_up_turn && not method_.exclusive then
           [
             {
               Decode.file;
               pointer = "" / "methods" / string_of_int m / "givesUpTurn";
               message =
                 method_.name
                 ^ " is not exclusive, so it has no turn to give up";
             };
           ]
         else [])
       table.methods)

let named_refusals ~ids (table : Tables.Control_methods.t) =
  let named pointer target =
    if not (String.starts_with ~prefix:Decode.base target) then []
    else
      let refuse fmt =
        Printf.ksprintf
          (fun message -> [ { Decode.file; pointer; message } ])
          fmt
      in
      match Decode.names ids { target; file; pointer } with
      | None -> refuse "names %s, an $id no JSON Schema states" target
      | Some (schema, _) when not (String.starts_with ~prefix:area schema) ->
          refuse "names %s, %s, which is not a schema of %s" target schema area
      | Some _ -> []
  in
  named "/apiVersion" table.api_version
  @ named "/errorData" table.error_data
  @ List.concat
      (List.mapi
         (fun m (method_ : Tables.Control_methods.methods_item) ->
           let at = "" / "methods" / string_of_int m in
           named (at / "params") method_.params
           @ named (at / "result") method_.result)
         table.methods)
  @ List.concat
      (List.mapi
         (fun m (method_ : Tables.Control_methods.methods_item) ->
           List.concat
             (List.mapi
                (fun s sent ->
                  let pointer =
                    "" / "methods" / string_of_int m / "sends" / string_of_int s
                  in
                  let refuse message =
                    [
                      { Decode.file; pointer; message = sent ^ ", " ^ message };
                    ]
                  in
                  match
                    List.find_opt
                      (fun (n : Tables.Control_methods.notifications_item) ->
                        n.name = sent)
                      table.notifications
                  with
                  | None -> refuse "which the table states no notification of"
                  | Some { from = Client; _ } ->
                      refuse "which the client sends, not the launcher"
                  | Some { from = Launcher; _ } -> [])
                method_.sends))
         table.methods)
  @ List.concat
      (List.mapi
         (fun n (notification : Tables.Control_methods.notifications_item) ->
           named
             ("" / "notifications" / string_of_int n / "params")
             notification.params)
         table.notifications)

let rpc_table = "control/rpc-codes.json"
let codes_table = "errors/codes.json"
let request_cases = "control/request-cases.json"

(* The tables of sequences: that by hand, and that which Lean writes. *)
let sequence_cases =
  [ "control/sequence-cases.json"; "control/lean-sequence-cases.json" ]

let at = Decode.at_pointer
let items = function Some (`List items) -> items | _ -> []

(* What [f] makes of each thing of the list [member] of [json], at [pointer]. *)
let each member f (pointer, json) =
  List.concat
    (List.mapi
       (fun i item -> f (pointer / member / string_of_int i, item))
       (items (at ("/" ^ member) json)))

let table ~read_json file = ("", Option.value ~default:`Null (read_json file))

(* Each answer that a table of cases states: its table, where it is there, and
   what it is. *)
let answers ~(read_json : string -> Yojson.Safe.t option) =
  let answer file (pointer, json) =
    match at "/answer" json with
    | Some answer -> [ (file, pointer / "answer", answer) ]
    | None -> []
  in
  each "cases" (answer request_cases) (table ~read_json request_cases)
  @ List.concat_map
      (fun file ->
        each "cases"
          (each "steps" (each "seen" (answer file)))
          (table ~read_json file))
      sequence_cases

let cancelled = `String "control.cancelled"

let rpc_codes ~(read_json : string -> Yojson.Safe.t option) =
  let found = ref [] in
  let refuse file pointer fmt =
    Printf.ksprintf
      (fun message -> found := { Decode.file; pointer; message } :: !found)
      fmt
  in
  (match (read_json rpc_table, read_json codes_table) with
  | None, _ -> refuse rpc_table "" "is missing"
  | _, None ->
      refuse codes_table "" "is missing: control/rpc-codes.json names it"
  | Some rpc, Some codes ->
      let rows = List.mapi (fun i row -> (i, row)) (items (at "/codes" rpc)) in
      let number row =
        match at "/number" row with Some (`Int n) -> Some n | _ -> None
      in
      let row_of n = List.find_opt (fun (_, row) -> number row = Some n) rows in
      List.iter
        (fun (i, row) ->
          List.iter
            (fun key ->
              let value = at ("/" ^ key) row in
              if
                List.exists
                  (fun (j, other) -> j < i && at ("/" ^ key) other = value)
                  rows
              then
                refuse rpc_table
                  ("" / "codes" / string_of_int i / key)
                  "is %s, which an earlier code states"
                  (Option.fold ~none:"nothing" ~some:Yojson.Safe.to_string value))
            [ "number"; "name" ])
        rows;
      let control =
        List.mapi (fun i code -> (i, code)) (items (at "/control/codes" codes))
      in
      let control_code name =
        List.find_opt
          (fun (_, code) -> at "/code" code = Some (`String name))
          control
      in
      List.iter
        (fun (i, code) ->
          match at "/rpc" code with
          | Some (`Int n) when row_of n <> None -> ()
          | stated ->
              refuse codes_table
                ("" / "control" / "codes" / string_of_int i / "rpc")
                "is %s, which is no code of %s"
                (Option.fold ~none:"nothing" ~some:Yojson.Safe.to_string stated)
                rpc_table)
        control;
      List.iter
        (fun (i, row) ->
          match at "/data/code" row with
          | None -> ()
          | Some (`String name) when control_code name <> None -> ()
          | Some stated ->
              refuse rpc_table
                ("" / "codes" / string_of_int i / "data" / "code")
                "is %s, which is no control code of %s"
                (Yojson.Safe.to_string stated)
                codes_table)
        rows;
      List.iter
        (fun (file, pointer, answer) ->
          let error = pointer / "error" in
          match at "/error/code" answer with
          | None -> ()
          | Some stated -> (
              let data = at "/error/data" answer in
              let data_at = error / "data" in
              let is_cancelled = at "/error/data/code" answer = Some cancelled
              and says = at "/error/data/mayStillRun" answer <> None in
              if is_cancelled && not says then
                refuse file data_at
                  "does not say mayStillRun, which every control.cancelled says";
              if says && not is_cancelled then
                refuse file (data_at / "mayStillRun")
                  "is stated, and only control.cancelled says it";
              let shown = Yojson.Safe.to_string stated in
              match
                Option.bind
                  (match stated with `Int n -> Some n | _ -> None)
                  row_of
              with
              | None ->
                  refuse file (error / "code") "is %s, which is no code of %s"
                    shown rpc_table
              | Some (r, row) -> (
                  let answered =
                    List.filter
                      (fun (_, code) -> at "/rpc" code = Some stated)
                      control
                  in
                  match (at "/data" row, answered, data) with
                  | Some fixed, _, Some data ->
                      List.iter
                        (fun key ->
                          if at ("/" ^ key) data <> at ("/" ^ key) fixed then
                            refuse file (data_at / key)
                              "is %s, where %s states every answer under %s \
                               carries %s (/codes/%d/data)"
                              (Option.fold ~none:"nothing"
                                 ~some:Yojson.Safe.to_string
                                 (at ("/" ^ key) data))
                              rpc_table shown
                              (Option.fold ~none:"nothing"
                                 ~some:Yojson.Safe.to_string
                                 (at ("/" ^ key) fixed))
                              r)
                        [ "code"; "retryable" ]
                  | Some _, _, None | None, _ :: _, None ->
                      refuse file error
                        "carries no data, and every answer under %s carries a \
                         control code"
                        shown
                  | None, [], Some _ ->
                      refuse file data_at
                        "is stated, and no control code of %s is answered \
                         under %s"
                        codes_table shown
                  | None, _ :: _, Some data -> (
                      match at "/code" data with
                      | Some (`String name) -> (
                          match control_code name with
                          | None ->
                              refuse file (data_at / "code")
                                "is %s, which is no control code of %s" name
                                codes_table
                          | Some (k, code) ->
                              if at "/rpc" code <> Some stated then
                                refuse file (data_at / "code")
                                  "is %s, which %s answers under %s, not %s \
                                   (/control/codes/%d/rpc)"
                                  name codes_table
                                  (Option.fold ~none:"nothing"
                                     ~some:Yojson.Safe.to_string
                                     (at "/rpc" code))
                                  shown k
                              else if
                                at "/retryable" data <> at "/retryable" code
                              then
                                refuse file (data_at / "retryable")
                                  "is %s, where %s states %s is %s \
                                   (/control/codes/%d/retryable)"
                                  (Option.fold ~none:"nothing"
                                     ~some:Yojson.Safe.to_string
                                     (at "/retryable" data))
                                  codes_table name
                                  (Option.fold ~none:"nothing"
                                     ~some:Yojson.Safe.to_string
                                     (at "/retryable" code))
                                  k)
                      | _ -> ())
                  | None, [], None -> ())))
        (answers ~read_json));
  List.rev !found

let case_methods ~(read_json : string -> Yojson.Safe.t option)
    (table : Tables.Control_methods.t) =
  let cases = items (Option.bind (read_json request_cases) (at "/cases")) in
  let stated name =
    List.exists
      (fun (m : Tables.Control_methods.methods_item) -> m.name = name)
      table.methods
    || List.exists
         (fun (n : Tables.Control_methods.notifications_item) -> n.name = name)
         table.notifications
  in
  let named case =
    match at "/line" case with
    | Some (`String line) -> (
        match Yojson.Safe.from_string line with
        | `Assoc members -> (
            match List.assoc_opt "method" members with
            | Some (`String name) -> Some name
            | _ -> None)
        | _ -> None
        | exception Yojson.Json_error _ -> None)
    | _ -> None
  in
  List.concat
    (List.mapi
       (fun c case ->
         let not_found = at "/answer/error/code" case = Some (`Int (-32601)) in
         match named case with
         | Some name when stated name = not_found ->
             let message =
               if not_found then
                 Printf.sprintf
                   "names %s, which %s states, and is answered as no method \
                    (-32601)"
                   name file
               else
                 Printf.sprintf
                   "names %s, which %s states no method or notification of" name
                   file
             in
             [
               {
                 Decode.file = request_cases;
                 pointer = "" / "cases" / string_of_int c / "line";
                 message;
               };
             ]
         | _ -> [])
       cases)

(* The schema of a request's id. *)
let request_id = Decode.base ^ "RequestId.json"

(* Whether [json] is a JSON-RPC 2.0 message, whatever it asks for. *)
let is_message = function
  | `Assoc members ->
      List.assoc_opt "jsonrpc" members = Some (`String "2.0")
      && List.for_all
           (fun (member, _) ->
             List.mem member [ "jsonrpc"; "id"; "method"; "params" ])
           members
  | _ -> false

(* What a client's message is of, by its [method]: a method, or a notification
   from the client, with the schema of its params. *)
type sent = Method of string | Notification of string

let sent_as (methods : Tables.Control_methods.t) name =
  let method_ =
    List.find_opt
      (fun (m : Tables.Control_methods.methods_item) -> m.name = name)
      methods.methods
  and notification =
    List.find_opt
      (fun (n : Tables.Control_methods.notifications_item) ->
        n.name = name && n.from = Client)
      methods.notifications
  in
  match (method_, notification) with
  | Some method_, _ -> Some (Method method_.params)
  | None, Some notification -> Some (Notification notification.params)
  | None, None -> None

let sequence_lines ~ids ~codes ~schema_at ~read_json methods =
  let held file (pointer, step) =
    let pointer = pointer / "does" / "line" in
    let refuse message = [ { Decode.file; pointer; message } ] in
    let not_ target what json =
      List.concat_map
        (fun (at_, why) ->
          refuse
            (Printf.sprintf "has %s not %s's, at %S: %s" what target at_ why))
        (Validate.errors ids ~codes schema_at
           (Schema
              { Schema.empty with ref_ = Some { Decode.target; file; pointer } })
           json "")
    in
    let is_refused =
      List.exists
        (fun seen -> at "/answer/id" seen = Some `Null)
        (items (at "/seen" step))
    in
    match at "/does/line" step with
    | Some (`String line) -> (
        match Yojson.Safe.from_string line with
        | exception Yojson.Json_error _ -> refuse "is not JSON"
        | message -> (
            let id = at "/id" message in
            let named =
              match at "/method" message with
              | Some (`String name) -> name
              | _ -> "nothing"
            in
            if not (is_message message) then
              refuse
                "is no JSON-RPC 2.0 message: control/request-cases.json has \
                 what is answered to such a line"
            else
              match (sent_as methods named, id) with
              | _, Some id when is_refused -> not_ request_id "an id that is" id
              | None, _ ->
                  refuse
                    (Printf.sprintf
                       "names %s, which control/methods.json states no method \
                        of, nor a notification from the client"
                       named)
              | Some (Notification _), Some _ ->
                  refuse (Printf.sprintf "gives %s an id" named)
              | Some (Method _), None ->
                  refuse (Printf.sprintf "asks for %s under no id" named)
              | Some (Method target | Notification target), _ ->
                  Option.fold ~none:[]
                    ~some:(not_ request_id "an id that is")
                    id
                  @ not_ target "params that are"
                      (Option.value ~default:`Null (at "/params" message))))
    | _ -> []
  in
  List.concat_map
    (fun file ->
      each "cases" (each "steps" (held file)) (table ~read_json file))
    sequence_cases

let refusals ~ids ~codes ~schema_at ~read_json ~service_groups table =
  run_services ~read_json
  @ grouped_roles ~read_json service_groups
  @ local_providers ~read_json @ rpc_codes ~read_json
  @ case_methods ~read_json table
  @ sequence_lines ~ids ~codes ~schema_at ~read_json table
  @ turns table @ named_refusals ~ids table
