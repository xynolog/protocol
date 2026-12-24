(* mcp/tools.json, the tools `xynolog mcp` serves, against the client surface
   and the components it names.

   Each method a tool calls, and each its [leftOut] names, is a method of
   client/surface.json, as <namespace>.<method>; no method is both called and
   left out, and every method of the surface is one or the other. No two tools
   share a name.

   Each component a tool names ([from], [schema], [listOf], [component]) is a
   file of components/schemas/, and each [member] a property it states (the
   schema's pattern refuses one whose name starts with `_`, the gateway's). A
   member is [optional] only where its component requires it. The table's own
   schemas, [kb] and each [own], refer to nothing. A tool's arguments are
   named once each, and a tool that calls a method names none [kb], the
   argument every such tool is given. None is an instrument
   (bus/registry.json's [instrument]), which is the application that calls the
   tool, and read of it. *)

module T = Tables.Mcp_tools

let file = "mcp/tools.json"
let components = "components/schemas/"
let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token
let refusal pointer message = { Decode.file; pointer; message }
let indexed items = List.mapi (fun index item -> (index, item)) items

let surface_methods (surface : Tables.Client_surface.t) =
  List.concat_map
    (fun (namespace : Tables.Client_surface.namespaces_item) ->
      List.map
        (fun (method_ : Tables.Client_surface.methods_item) ->
          namespace.namespace ^ "." ^ method_.method_)
        namespace.methods)
    surface.namespaces

let census (surface : Tables.Client_surface.t) (table : T.t) =
  let methods = surface_methods surface in
  let called =
    List.concat_map
      (fun (t, (tool : T.tools_item)) ->
        List.mapi
          (fun c name ->
            ("" / "tools" / string_of_int t / "calls" / string_of_int c, name))
          tool.calls)
      (indexed table.tools)
  in
  let unknown =
    List.filter_map
      (fun (pointer, name) ->
        if List.mem name methods then None
        else
          Some (refusal pointer (name ^ " is no method of client/surface.json")))
      called
  and unknown_left =
    List.filter_map
      (fun (name, _) ->
        if List.mem name methods then None
        else
          Some
            (refusal
               ("" / "leftOut" / name)
               "is no method of client/surface.json"))
      table.left_out
  and both =
    List.filter_map
      (fun (pointer, name) ->
        if List.mem_assoc name table.left_out then
          Some
            (refusal pointer (name ^ " is called, and leftOut leaves it out"))
        else None)
      called
  and neither =
    List.filter_map
      (fun name ->
        if
          List.exists (fun (_, called) -> called = name) called
          || List.mem_assoc name table.left_out
        then None
        else
          Some
            (refusal "/leftOut"
               (name
              ^ " is a method of client/surface.json no tool calls, and \
                 leftOut gives no reason for leaving it out")))
      methods
  in
  unknown @ unknown_left @ both @ neither

let twice_named (table : T.t) =
  let rec twice seen = function
    | [] -> []
    | (t, (tool : T.tools_item)) :: rest ->
        (if List.mem tool.name seen then
           [
             refusal
               ("" / "tools" / string_of_int t / "name")
               ("names " ^ tool.name ^ ", which another tool is named");
           ]
         else [])
        @ twice (tool.name :: seen) rest
  in
  twice [] (indexed table.tools)

(* A component's JSON, by its name; or the refusal of a name that is none. *)
let component ~(read_json : string -> Yojson.Safe.t option) pointer name =
  match read_json (components ^ name ^ ".json") with
  | Some json -> Ok json
  | None ->
      Error
        [
          refusal pointer
            (name ^ " is no component: components/schemas/ has no " ^ name
           ^ ".json");
        ]

let field name = function
  | `Assoc members -> List.assoc_opt name members
  | _ -> None

(* A member of a component: whether the component requires it, or the
   refusal of a member it does not state. *)
let member ~read_json pointer ~from ~member =
  match component ~read_json (pointer / "from") from with
  | Error refusals -> Error refusals
  | Ok json -> (
      match Option.bind (field "properties" json) (field member) with
      | None ->
          Error
            [
              refusal (pointer / "member")
                (from ^ " states no property " ^ member);
            ]
      | Some _ ->
          Ok
            (match field "required" json with
            | Some (`List names) -> List.mem (`String member) names
            | _ -> false))

let refused = function Ok _ -> [] | Error refusals -> refusals
let named ~read_json pointer name = refused (component ~read_json pointer name)

let argument_name = function
  | T.Argument_member { member; _ } -> member
  | Component { name; _ } | Component_list { name; _ } | Own { name; _ } -> name

let tool_refusals ~read_json ~(registry : Tables.Bus_registry.t)
    (t, (tool : T.tools_item)) =
  let at = "" / "tools" / string_of_int t in
  let arguments =
    List.concat_map
      (fun (a, (argument : T.arguments_item)) ->
        let pointer = at / "arguments" / string_of_int a in
        match argument with
        | Argument_member { from; member = name; optional } -> (
            match member ~read_json pointer ~from ~member:name with
            | Error refusals -> refusals
            | Ok requires when optional <> None && not requires ->
                [
                  refusal (pointer / "optional")
                    (from ^ " does not require " ^ name
                   ^ ", so the tool leaves out nothing");
                ]
            | Ok _ -> [])
        | Component { schema; _ } ->
            named ~read_json (pointer / "schema") schema
        | Component_list { list_of = String name; _ } ->
            named ~read_json (pointer / "listOf") name
        | Component_list { list_of = Object { from; member = name }; _ } ->
            refused (member ~read_json (pointer / "listOf") ~from ~member:name)
        | Own _ -> [])
      (indexed tool.arguments)
  in
  let names =
    (if tool.calls = [] then [] else [ "kb" ])
    @ List.map argument_name tool.arguments
  in
  let instrument =
    List.filter_map
      (fun (a, argument) ->
        if argument_name argument = registry.instrument.field then
          Some
            (refusal
               (at / "arguments" / string_of_int a)
               "is the instrument, which is the application that calls the \
                tool: the server reads it, and asks its caller for none")
        else None)
      (indexed tool.arguments)
  in
  let twice =
    List.filter_map
      (fun name ->
        if List.length (List.filter (( = ) name) names) > 1 then
          Some
            (refusal (at / "arguments")
               ("names the argument " ^ name ^ " twice"
               ^
               if name = "kb" then
                 ", one of them the kb every tool that calls a method is given"
               else ""))
        else None)
      (List.sort_uniq String.compare names)
  in
  let result =
    match tool.result with
    | None -> []
    | Some (Whole { component = name }) ->
        named ~read_json (at / "result" / "component") name
    | Some (Members { members }) ->
        List.concat_map
          (fun (key, (value : T.members_value)) ->
            let pointer = at / "result" / "members" / key in
            match value with
            | Result_member { from; member = name; _ } ->
                refused (member ~read_json pointer ~from ~member:name)
            | Result_component { schema; _ } ->
                named ~read_json (pointer / "schema") schema
            | Result_component_list { list_of = String name; _ } ->
                named ~read_json (pointer / "listOf") name
            | Result_component_list
                { list_of = Object { from; member = name }; _ } ->
                refused
                  (member ~read_json (pointer / "listOf") ~from ~member:name)
            | Result_own _ -> [])
          members
  in
  arguments @ instrument @ twice @ result

(* The table's own schemas, [kb] and each [own]: the MCP layer's, which a
   tool's schema carries as the table writes them, so each refers to
   nothing. *)
let own_refusals ~(read_json : string -> Yojson.Safe.t option) (table : T.t) =
  let rec refs pointer (json : Yojson.Safe.t) =
    match json with
    | `Assoc members ->
        List.concat_map
          (fun (key, value) ->
            if key = "$ref" then
              [
                refusal (pointer / key)
                  "refers to a schema from the MCP layer's own";
              ]
            else refs (pointer / key) value)
          members
    | `List items ->
        List.concat
          (List.mapi (fun i v -> refs (pointer / string_of_int i) v) items)
    | _ -> []
  in
  match read_json file with
  | None -> []
  | Some json ->
      let own pointer =
        match Decode.at_pointer pointer json with
        | Some value -> refs pointer value
        | None -> []
      in
      own "/kb"
      @ List.concat_map
          (fun (t, (tool : T.tools_item)) ->
            let at = "" / "tools" / string_of_int t in
            List.concat_map
              (fun (a, (argument : T.arguments_item)) ->
                match argument with
                | Own _ -> own (at / "arguments" / string_of_int a / "own")
                | Argument_member _ | Component _ | Component_list _ -> [])
              (indexed tool.arguments)
            @
            match tool.result with
            | Some (Members { members }) ->
                List.concat_map
                  (fun (key, (value : T.members_value)) ->
                    match value with
                    | Result_own _ ->
                        own (at / "result" / "members" / key / "own")
                    | Result_member _ | Result_component _
                    | Result_component_list _ ->
                        [])
                  members
            | Some (Whole _) | None -> [])
          (indexed table.tools)

let refusals ~read_json ~(registry : Tables.Bus_registry.t)
    ~(surface : Tables.Client_surface.t) (table : T.t) =
  census surface table @ twice_named table
  @ List.concat_map (tool_refusals ~read_json ~registry) (indexed table.tools)
  @ own_refusals ~read_json table
