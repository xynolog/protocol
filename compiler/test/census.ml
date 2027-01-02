(* census.exe: the model, as definitions/ writes it, refuses itself changed to
   say what Protocol does not. *)

let id name = Decode.base ^ name
let failures = ref 0

(* The census's cases, each a change to the model; the census asserts each
   one. *)
let classified_on_the_model = 528
let asserted_on_the_model = ref 0

(* The model, changed, must be refused with this refusal among those it
   gives. *)
let model_refused spec ~why change expected =
  incr asserted_on_the_model;
  let found = List.map Decode.error_to_string (Spec.refusals (change spec)) in
  if not (List.mem expected found) then (
    Printf.eprintf "A model that %s was not refused with:\n  %s\nbut with:\n"
      why expected;
    List.iter (Printf.eprintf "  %s\n") found;
    incr failures)

let members f = function
  | `Assoc members -> `Assoc (f members)
  | _ -> failwith "not an object"

(* [json] with the value at [place], a pointer's tokens, changed. *)
let rec update place change (json : Yojson.Safe.t) =
  match (place, json) with
  | [], value -> change value
  | token :: rest, `Assoc members ->
      `Assoc
        (List.map
           (fun (key, value) ->
             if key = token then (key, update rest change value)
             else (key, value))
           members)
  | token :: rest, `List items ->
      `List
        (List.mapi
           (fun index item ->
             if string_of_int index = token then update rest change item
             else item)
           items)
  | _ -> failwith "no such place"

(* [items] with the one at [index] changed. *)
let nth index change items =
  if index >= List.length items then
    failwith (Printf.sprintf "no item %d" index);
  List.mapi (fun i item -> if i = index then change item else item) items

(* [members] with the value named [name] changed. *)
let named name change members =
  if not (List.mem_assoc name members) then failwith ("no member " ^ name);
  List.map
    (fun (key, value) -> (key, if key = name then change value else value))
    members

(* [members] without the one named [name]. *)
let without name members =
  if not (List.mem_assoc name members) then failwith ("no member " ^ name);
  List.remove_assoc name members

let some what change = function
  | Some value -> Some (change value)
  | None -> failwith (what ^ " is absent")

(* A JSON Schema's keywords, changed. *)
let keywords change : Schema.t -> Schema.t = function
  | Schema layer -> Schema (change layer)
  | Boolean_schema _ -> failwith "a boolean schema"

let schema file change (spec : Spec.t) =
  { spec with schemas = named file (keywords change) spec.schemas }

let properties change (layer : Schema.schema) =
  { layer with properties = some "properties" change layer.properties }

let property name change = properties (named name (keywords change))
let tables change (spec : Spec.t) = { spec with tables = change spec.tables }

(* The first event the first of the fold's cases gives a Weaver, changed. *)
let given_to_a_weaver change =
  tables (fun (t : Tables.t) ->
      let fold = t.weaver_fold_cases in
      {
        t with
        weaver_fold_cases =
          {
            fold with
            cases =
              nth 0
                (fun (case : Tables.Weaver_fold_cases.cases_item) ->
                  { case with history = nth 0 (members change) case.history })
                fold.cases;
          };
      })

module Surface = Tables.Client_surface

let client_surface change =
  tables (fun (t : Tables.t) ->
      { t with client_surface = change t.client_surface })

let method_ namespace index change =
  client_surface (fun (s : Surface.t) ->
      {
        s with
        namespaces =
          nth namespace
            (fun (n : Surface.namespaces_item) ->
              { n with methods = nth index change n.methods })
            s.namespaces;
      })

let worker_member handed index change =
  client_surface (fun (s : Surface.t) ->
      {
        s with
        worker =
          nth handed
            (fun (w : Surface.worker_item) ->
              { w with members = nth index change w.members })
            s.worker;
      })

let unit_member unit index change =
  client_surface (fun (s : Surface.t) ->
      {
        s with
        state_units =
          nth unit
            (fun (u : Surface.state_units_item) ->
              { u with members = nth index change u.members })
            s.state_units;
      })

let wire_member index change =
  client_surface (fun (s : Surface.t) ->
      {
        s with
        wire = { s.wire with members = nth index change s.wire.members };
      })

let signature change : Surface.gives -> Surface.gives = function
  | Function f -> Function { signature = some "signature" change f.signature }
  | _ -> failwith "no function"

let parameter_schema change : Surface.parameters_item -> Surface.parameters_item
    = function
  | Value v -> Value { v with schema = some "schema" change v.schema }
  | Callback _ | Handed _ -> failwith "no value"

let decided change : Surface.schema -> Surface.schema = function
  | Decided { decided = d } -> Decided { decided = change d }
  | _ -> failwith "not decided"

(* What a value or a watched member gives, its schema changed. *)
let gives_schema change : Surface.gives -> Surface.gives = function
  | Value g -> Value { g with schema = some "schema" change g.schema }
  | Watched g -> Watched { g with schema = some "schema" change g.schema }
  | _ -> failwith "neither a value nor watched"

let refer target : Surface.schema -> Surface.schema = function
  | Reference r -> Reference { r with ref = { r.ref with target } }
  | _ -> failwith "no reference"

let query_value target :
    Tables.Client_refresh.queries_item -> Tables.Client_refresh.queries_item =
  function
  | Asks q -> Asks { q with value = { ref = { q.value.ref with target } } }
  | Reads q -> Reads { q with value = { ref = { q.value.ref with target } } }

let option_default index change =
  tables (fun (t : Tables.t) ->
      {
        t with
        client_option_defaults =
          {
            t.client_option_defaults with
            defaults = nth index change t.client_option_defaults.defaults;
          };
      })

let state_units_case index change =
  tables (fun (t : Tables.t) ->
      {
        t with
        client_state_units =
          {
            t.client_state_units with
            cases = nth index change t.client_state_units.cases;
          };
      })

let state_units_step case index change =
  state_units_case case (fun (c : Tables.Client_state_units.cases_item) ->
      { c with steps = nth index change c.steps })

let refresh_query index change =
  tables (fun (t : Tables.t) ->
      {
        t with
        client_refresh =
          {
            t.client_refresh with
            queries = nth index change t.client_refresh.queries;
          };
      })

let mcp change =
  tables (fun (t : Tables.t) -> { t with mcp_tools = change t.mcp_tools })

let mcp_tool index change =
  mcp (fun (t : Tables.Mcp_tools.t) ->
      { t with tools = nth index change t.tools })

let method_case namespace index case change =
  method_ namespace index (fun (m : Surface.methods_item) ->
      { m with cases = nth case change m.cases })

let path_item file change (spec : Spec.t) =
  { spec with path_items = named file change spec.path_items }

let operations change (item : Openapi.path_item) =
  {
    Openapi.get = Option.map change item.get;
    put = Option.map change item.put;
    post = Option.map change item.post;
  }

let gateway_schemas change (spec : Spec.t) =
  {
    spec with
    gateway =
      {
        spec.gateway with
        components =
          {
            spec.gateway.components with
            schemas = change spec.gateway.components.schemas;
          };
      };
  }

let control_methods change =
  tables (fun (t : Tables.t) ->
      { t with control_methods = change t.control_methods })

let service_groups change =
  tables (fun (t : Tables.t) ->
      { t with control_service_groups = change t.control_service_groups })

let errors_codes change =
  tables (fun (t : Tables.t) -> { t with errors_codes = change t.errors_codes })

(* The error a control request case is answered with, changed. *)
let request_answer index change =
  tables (fun (t : Tables.t) ->
      {
        t with
        control_request_cases =
          {
            t.control_request_cases with
            cases =
              nth index
                (fun (c : Tables.Control_request_cases.cases_item) ->
                  match c.answer with
                  | Some (Error e) ->
                      { c with answer = Some (Error (change e)) }
                  | _ -> failwith "no error answer")
                t.control_request_cases.cases;
          };
      })

(* The line a control request case sends, changed. *)
let request_line index line =
  tables (fun (t : Tables.t) ->
      {
        t with
        control_request_cases =
          {
            t.control_request_cases with
            cases =
              nth index
                (fun (c : Tables.Control_request_cases.cases_item) ->
                  { c with line })
                t.control_request_cases.cases;
          };
      })

(* What happens at a step of a control sequence, and what is seen of it,
   changed. *)
let sequence_step case step change =
  tables (fun (t : Tables.t) ->
      {
        t with
        control_sequence_cases =
          {
            t.control_sequence_cases with
            cases =
              nth case
                (fun (c : Tables.Control_sequence_cases.cases_item) ->
                  { c with steps = nth step change c.steps })
                t.control_sequence_cases.cases;
          };
      })

(* The same, where the client sends [line]. *)
let sequence_line case step line =
  sequence_step case step (fun step -> { step with does = Line { line } })

let rpc_code index change =
  tables (fun (t : Tables.t) ->
      {
        t with
        control_rpc_codes =
          {
            t.control_rpc_codes with
            codes = nth index change t.control_rpc_codes.codes;
          };
      })

let retry_rules change =
  tables (fun (t : Tables.t) -> { t with retry_rules = change t.retry_rules })

let binary_case index change =
  tables (fun (t : Tables.t) ->
      {
        t with
        json_binary_cases =
          {
            t.json_binary_cases with
            cases = nth index change t.json_binary_cases.cases;
          };
      })

let media_type index change =
  tables (fun (t : Tables.t) ->
      {
        t with
        media_types_registry =
          {
            t.media_types_registry with
            media_types = nth index change t.media_types_registry.media_types;
          };
      })

let svg_size_case index change =
  tables (fun (t : Tables.t) ->
      {
        t with
        annotations_svg_size_cases =
          {
            t.annotations_svg_size_cases with
            cases = nth index change t.annotations_svg_size_cases.cases;
          };
      })

let tag_case index change =
  tables (fun (t : Tables.t) ->
      {
        t with
        locales_tag_cases =
          {
            t.locales_tag_cases with
            cases = nth index change t.locales_tag_cases.cases;
          };
      })

let locale index change =
  tables (fun (t : Tables.t) ->
      {
        t with
        locales_registry =
          {
            t.locales_registry with
            locales = nth index change t.locales_registry.locales;
          };
      })

let shape_case index change =
  tables (fun (t : Tables.t) ->
      {
        t with
        client_shape_cases =
          {
            t.client_shape_cases with
            cases = nth index change t.client_shape_cases.cases;
          };
      })

let read_fragment index change =
  tables (fun (t : Tables.t) ->
      {
        t with
        annotations_media_fragment_cases =
          {
            t.annotations_media_fragment_cases with
            read = nth index change t.annotations_media_fragment_cases.read;
          };
      })

let written_fragment index change =
  tables (fun (t : Tables.t) ->
      {
        t with
        annotations_media_fragment_cases =
          {
            t.annotations_media_fragment_cases with
            written =
              nth index change t.annotations_media_fragment_cases.written;
          };
      })

let read_pdf_fragment index change =
  tables (fun (t : Tables.t) ->
      {
        t with
        annotations_pdf_fragment_cases =
          {
            t.annotations_pdf_fragment_cases with
            read = nth index change t.annotations_pdf_fragment_cases.read;
          };
      })

let written_pdf_fragment index change =
  tables (fun (t : Tables.t) ->
      {
        t with
        annotations_pdf_fragment_cases =
          {
            t.annotations_pdf_fragment_cases with
            written = nth index change t.annotations_pdf_fragment_cases.written;
          };
      })

let located_in_a_pdf index change =
  tables (fun (t : Tables.t) ->
      {
        t with
        annotations_pdf_locate_cases =
          {
            t.annotations_pdf_locate_cases with
            cases = nth index change t.annotations_pdf_locate_cases.cases;
          };
      })

let reply_bounds change =
  tables (fun (t : Tables.t) ->
      {
        t with
        bus_reply_bounds =
          {
            t.bus_reply_bounds with
            replies = change t.bus_reply_bounds.replies;
          };
      })

let string_schema = Schema.Schema { Schema.empty with type_ = Some [ String ] }

(* A schema that is a reference, naming [target] instead. *)
let retarget target (layer : Schema.schema) =
  {
    layer with
    ref_ =
      some "$ref" (fun (r : Decode.reference) -> { r with target }) layer.ref_;
  }

let response file change (spec : Spec.t) =
  { spec with responses = named file change spec.responses }

let inline_response change : Openapi.response Openapi.or_ref -> _ = function
  | Inline response -> Openapi.Inline (change response)
  | Ref _ -> failwith "a referenced response"

let limits change : Openapi.limit -> Openapi.limit = function
  | Limits named -> Limits (change named)
  | _ -> failwith "no limits"

let get change (item : Openapi.path_item) =
  { item with get = some "get" change item.get }

let post change (item : Openapi.path_item) =
  { item with post = some "post" change item.post }

let emit_on_bus change = path_item "paths/emit-on-bus.json" (post change)

let gateway_server change (spec : Spec.t) =
  {
    spec with
    gateway = { spec.gateway with servers = nth 0 change spec.gateway.servers };
  }

let gateway_paths change (spec : Spec.t) =
  {
    spec with
    gateway = { spec.gateway with paths = change spec.gateway.paths };
  }

let graph change =
  tables (fun (t : Tables.t) -> { t with graph_schema = change t.graph_schema })

let worker_messages change =
  tables (fun (t : Tables.t) ->
      { t with worker_messages = change t.worker_messages })

let mark_prompt index change =
  tables (fun (t : Tables.t) ->
      {
        t with
        worker_prompt_cases =
          {
            t.worker_prompt_cases with
            cases =
              nth index
                (function
                  | Tables.Worker_prompt_cases.Mark prompt ->
                      Mark (change prompt)
                  | Yield _ -> failwith "a yield job's prompt")
                t.worker_prompt_cases.cases;
          };
      })

let identifier_kind index change =
  tables (fun (t : Tables.t) ->
      {
        t with
        identifiers_kinds =
          {
            t.identifiers_kinds with
            kinds = nth index change t.identifiers_kinds.kinds;
          };
      })

let service_telemetry change =
  tables (fun (t : Tables.t) ->
      {
        t with
        service_telemetry_telemetry = change t.service_telemetry_telemetry;
      })

let drop_last_value
    (attribute : Tables.Service_telemetry_telemetry.attributes_item) =
  {
    attribute with
    values =
      some "values"
        (fun values ->
          List.filteri (fun i _ -> i < List.length values - 1) values)
        attribute.values;
  }

let reconcile_case index change =
  tables (fun (t : Tables.t) ->
      {
        t with
        annotations_reconcile_cases =
          {
            t.annotations_reconcile_cases with
            cases = nth index change t.annotations_reconcile_cases.cases;
          };
      })

let timing_row index change =
  tables (fun (t : Tables.t) ->
      {
        t with
        client_timing =
          {
            t.client_timing with
            timing = nth index change t.client_timing.timing;
          };
      })

let () =
  let spec =
    match Definitions.spec with
    | Ok spec -> spec
    | Error errors ->
        List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
        Printf.eprintf "definitions/ has %d refusals\n" (List.length errors);
        exit 1
  in
  let refuses ~why file change expected =
    model_refused spec ~why change (file ^ ": " ^ expected)
  in
  (* A table's value is of the type its schema states, through a reference
     into another table's schema too: content.get's content.stream, which
     sdk-telemetry states through service-telemetry's attribute, is the
     boolean true. *)
  let content_get =
    List.find
      (fun (span : Tables.Sdk_telemetry_telemetry.spans_item) ->
        span.name = "content.get")
      spec.tables.sdk_telemetry_telemetry.spans
  in
  (match
     List.find_map
       (fun (attribute :
              Tables.Sdk_telemetry_telemetry
              .service_telemetry_telemetry_attributes_item) ->
         if attribute.key = "content.stream" then Some attribute.values
         else None)
       content_get.attributes
   with
  | Some (Some [ Boolean true ]) -> ()
  | _ ->
      prerr_endline
        "sdk-telemetry/telemetry.json: content.get's content.stream is not the \
         boolean true";
      exit 1);
  refuses ~why:"has a service's area with no schema of the service's" "weaver"
    (fun (spec : Spec.t) ->
      {
        spec with
        schemas =
          List.filter
            (fun (file, _) ->
              not
                (List.mem file
                   [ "weaver/WeaverConfig.json"; "weaver/WeaverHealth.json" ]))
            spec.schemas;
      })
    "/: is a service's area (Places.services) and holds no schema of the \
     service's";
  refuses ~why:"has a reference naming nothing"
    "components/schemas/Dangling.json"
    (fun (spec : Spec.t) ->
      let file = "components/schemas/Dangling.json" in
      let target = id "Nowhere.json" in
      {
        spec with
        schemas =
          spec.schemas
          @ [
              ( file,
                Schema.Schema
                  {
                    Schema.empty with
                    schema = Some ();
                    id = Some (id "Dangling.json");
                    ref_ = Some { target; file; pointer = "/$ref" };
                  } );
            ];
      })
    "/$ref: names https://xynolog.org/protocol/Nowhere.json, an $id no JSON \
     Schema states";
  (* A schema of its own whose [$ref] names [target]. *)
  let referring target (spec : Spec.t) =
    let file = "components/schemas/Fragment.json" in
    {
      spec with
      schemas =
        spec.schemas
        @ [
            ( file,
              Schema.Schema
                {
                  Schema.empty with
                  schema = Some ();
                  id = Some (id "Fragment.json");
                  ref_ = Some { target; file; pointer = "/$ref" };
                } );
          ];
    }
  in
  refuses ~why:"has a reference into a schema at a place that holds nothing"
    "components/schemas/Fragment.json"
    (referring (id "ErrorResponse.json#/properties/nowhere"))
    "/$ref: names \
     https://xynolog.org/protocol/ErrorResponse.json#/properties/nowhere, \
     which is nothing in a JSON Schema";
  refuses ~why:"has a reference into a schema at a place that is no schema"
    "components/schemas/Fragment.json"
    (referring (id "ErrorResponse.json#/required"))
    "/$ref: names https://xynolog.org/protocol/ErrorResponse.json#/required, \
     which is not a JSON Schema";
  refuses ~why:"has a schema name a property twice"
    "components/schemas/ErrorResponse.json"
    (schema "components/schemas/ErrorResponse.json" (fun layer ->
         {
           layer with
           properties =
             Option.map
               (fun properties -> properties @ [ List.hd properties ])
               layer.properties;
         }))
    "/: holds the key \"error\", written twice, which the printer cannot spell";
  refuses ~why:"has a schema state no $id" "components/schemas/JobId.json"
    (schema "components/schemas/JobId.json" (fun layer ->
         { layer with id = None }))
    "/: states no $id: its $id is https://xynolog.org/protocol/JobId.json";
  refuses ~why:"has a schema state an $id not its name"
    "components/schemas/JobId.json"
    (schema "components/schemas/JobId.json" (fun layer ->
         { layer with id = Some (id "TaskId.json") }))
    "/$id: is \"https://xynolog.org/protocol/TaskId.json\", and a JSON \
     Schema's $id is its name under https://xynolog.org/protocol/: \
     https://xynolog.org/protocol/JobId.json";
  refuses ~why:"has a schema state no dialect" "components/schemas/JobId.json"
    (schema "components/schemas/JobId.json" (fun layer ->
         { layer with schema = None }))
    "/: states no $schema: a JSON Schema states \
     https://json-schema.org/draft/2020-12/schema";
  refuses ~why:"has an $id within a schema"
    "components/schemas/JobDeclined.json"
    (schema "components/schemas/JobDeclined.json"
       (property "reason" (fun layer ->
            { layer with id = Some (id "Reason.json") })))
    "/properties/reason: states $id, which only a JSON Schema's file states, \
     at its root";
  refuses ~why:"has an $id within a table" "client/registry.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           client_registry =
             {
               t.client_registry with
               types =
                 named "ConnectionIdentity"
                   (keywords (fun layer ->
                        { layer with id = Some (id "ConnectionIdentity.json") }))
                   t.client_registry.types;
             };
         }))
    "/types/ConnectionIdentity: states $id, which only a JSON Schema's file \
     states, at its root";
  refuses ~why:"gives two schemas one $id" "jobs/JobId.json"
    (fun (spec : Spec.t) ->
      {
        spec with
        schemas =
          spec.schemas
          @ [
              ( "jobs/JobId.json",
                List.assoc "components/schemas/JobId.json" spec.schemas );
            ];
      })
    "/$id: states the $id https://xynolog.org/protocol/JobId.json, which \
     components/schemas/JobId.json states too";
  refuses ~why:"has a parameter name an $id no schema states"
    "client/surface.json"
    (method_ 0 0 (fun (m : Surface.methods_item) ->
         {
           m with
           parameters =
             nth 0 (parameter_schema (refer (id "Nowhere.json"))) m.parameters;
         }))
    "/namespaces/0/methods/0/parameters/0/schema/$ref: names \
     https://xynolog.org/protocol/Nowhere.json, an $id no JSON Schema states";
  refuses ~why:"has a parameter name a service's schema" "client/surface.json"
    (method_ 0 0 (fun (m : Surface.methods_item) ->
         {
           m with
           parameters =
             nth 0
               (parameter_schema (refer (id "WorkerConfig.json")))
               m.parameters;
         }))
    "/namespaces/0/methods/0/parameters/0/schema/$ref: names \
     https://xynolog.org/protocol/WorkerConfig.json, worker/WorkerConfig.json, \
     which is not a component or a client type";
  refuses ~why:"has a client send the page the service defaults"
    "client/surface.json"
    (method_case 1 1 0 (fun c ->
         { c with sends = `Assoc [ ("limit", `Int 100); ("offset", `Int 0) ] }))
    "/namespaces/1/methods/1/cases/0/sends/limit: is sent, and the request's \
     schema states its default, 50: a client sends nothing its caller left out";
  refuses ~why:"has a client send a default other than the table's"
    "client/surface.json"
    (method_case 4 1 0 (fun c ->
         {
           c with
           sends = update [ "options"; "depth" ] (fun _ -> `Int 3) c.sends;
         }))
    "/namespaces/4/methods/1/cases/0/sends: gives none of gather.resource's \
     defaulted parameters, and sends 3 at /options/depth, not \
     option-defaults.json's 2 (/defaults/2)";
  refuses ~why:"has a client send what it was not given" "client/surface.json"
    (method_case 1 19 0 (fun c ->
         {
           c with
           sends = members (fun m -> m @ [ ("extra", `Bool true) ]) c.sends;
         }))
    "/namespaces/1/methods/19/cases/0/sends/extra: is neither an argument nor \
     a default of option-defaults.json";
  refuses ~why:"defaults a parameter its method does not take"
    "client/option-defaults.json"
    (option_default 0 (fun d -> { d with parameter = "path" }))
    "/defaults/0/parameter: browse.files takes no parameter path";
  refuses ~why:"defaults an option to a value its schema refuses"
    "client/option-defaults.json"
    (option_default 2 (fun d -> { d with value = `Int 9 }))
    "/defaults/2/value: /depth: is more than 3";
  refuses ~why:"gives a method's default a schema of its own"
    "client/option-defaults.json"
    (option_default 6 (fun d ->
         {
           d with
           schema =
             Some
               (Scalar
                  {
                    type_ = Integer;
                    minimum = Some 0;
                    maximum = Some 9007199254740991;
                    format = None;
                    description = "x";
                  });
         }))
    "/defaults/6/schema: states a schema, and surface.json states \
     match.search's";
  refuses ~why:"has a method return an $id no schema states"
    "client/surface.json"
    (method_ 1 0 (fun (m : Surface.methods_item) ->
         {
           m with
           returns = some "returns" (refer (id "Nowhere.json")) m.returns;
         }))
    "/namespaces/1/methods/0/returns/$ref: names \
     https://xynolog.org/protocol/Nowhere.json, an $id no JSON Schema states";
  refuses ~why:"has a method lack the instrument its request may state"
    "client/surface.json"
    (method_ 2 2 (fun (m : Surface.methods_item) ->
         { m with parameters = [ List.hd m.parameters ] }))
    "/namespaces/2/methods/2/parameters: lack instrument: mark:archive, which \
     mark.archive sends, takes an instrument, and its caller is to be able to \
     state one";
  refuses ~why:"has a method send a command with no way to state its instrument"
    "client/surface.json"
    (method_ 2 2 (fun (m : Surface.methods_item) ->
         {
           m with
           via = Emit { emit = "mark:archive" };
           parameters = [ List.hd m.parameters ];
         }))
    "/namespaces/2/methods/2/parameters: lack instrument: mark:archive, which \
     mark.archive sends, takes an instrument, and its caller is to be able to \
     state one";
  refuses ~why:"has a method take an instrument before something else"
    "client/surface.json"
    (method_ 2 2 (fun (m : Surface.methods_item) ->
         { m with parameters = List.rev m.parameters }))
    "/namespaces/2/methods/2/parameters/0: is the instrument, and not the last \
     thing mark.archive takes";
  refuses ~why:"has a caller unable to leave an instrument out"
    "client/surface.json"
    (method_ 2 2 (fun (m : Surface.methods_item) ->
         {
           m with
           parameters =
             nth 1
               (fun (parameter : Surface.parameters_item) :
                    Surface.parameters_item ->
                 match parameter with
                 | Value v -> Value { v with required = true }
                 | Callback _ | Handed _ -> failwith "no value")
               m.parameters;
         }))
    "/namespaces/2/methods/2/parameters/1: is the instrument, and not as \
     mark:archive has it: \
     https://xynolog.org/protocol/MarkArchiveCommand.json#/properties/instrument, \
     which a caller may leave out";
  refuses ~why:"has a method take the instrument of another's request"
    "client/surface.json"
    (method_ 2 2 (fun (m : Surface.methods_item) ->
         {
           m with
           parameters =
             nth 1
               (parameter_schema
                  (refer
                     (id "MarkUnarchiveCommand.json#/properties/instrument")))
               m.parameters;
         }))
    "/namespaces/2/methods/2/parameters/1: is the instrument, and not as \
     mark:archive has it: \
     https://xynolog.org/protocol/MarkArchiveCommand.json#/properties/instrument, \
     which a caller may leave out";
  refuses ~why:"has a method take an instrument its request takes none of"
    "client/surface.json"
    (method_ 2 2 (fun (m : Surface.methods_item) ->
         { m with via = Request { request = "browse:resource-requested" } }))
    "/namespaces/2/methods/2/parameters/1: is the instrument, and \
     browse:resource-requested, which mark.archive sends, takes none";
  refuses ~why:"has a method return a service's schema" "client/surface.json"
    (method_ 1 0 (fun (m : Surface.methods_item) ->
         {
           m with
           returns = some "returns" (refer (id "WorkerConfig.json")) m.returns;
         }))
    "/namespaces/1/methods/0/returns/$ref: names \
     https://xynolog.org/protocol/WorkerConfig.json, worker/WorkerConfig.json, \
     which is not a component or a client type";
  refuses ~why:"has a handed name a record no client type is"
    "client/surface.json"
    (client_surface (fun (s : Surface.t) ->
         {
           s with
           worker =
             nth 2
               (fun (w : Surface.worker_item) ->
                 { w with record = Some "Nowhere" })
               s.worker;
         }))
    "/worker/2/record: names Nowhere, which is no client type";
  refuses ~why:"has a handed's members out of its record's order"
    "client/surface.json"
    (client_surface (fun (s : Surface.t) ->
         {
           s with
           worker =
             nth 2
               (fun (w : Surface.worker_item) ->
                 match w.members with
                 | first :: second :: rest ->
                     { w with members = second :: first :: rest }
                 | _ -> failwith "heldJob has no two members")
               s.worker;
         }))
    "/worker/2/record: names HeldJobRecord, whose properties are not, in its \
     order, the first members, taking nothing";
  refuses ~why:"has a member of a handed's record take what a verb takes"
    "client/surface.json"
    (worker_member 2 7 (fun (m : Surface.members_item) ->
         { m with takes = Some [ ("mark", "MarkJobResult") ] }))
    "/worker/2/record: names HeldJobRecord, whose properties are not, in its \
     order, the first members, taking nothing";
  refuses ~why:"has a member of a handed's record give what it is not"
    "client/surface.json"
    (worker_member 2 0 (fun (m : Surface.members_item) ->
         match m.gives with
         | Value g ->
             { m with gives = Watched { schema = g.schema; absent = g.absent } }
         | _ -> failwith "jobId is no value"))
    "/worker/2/members/0/gives: is not \
     {\"form\":\"value\",\"schema\":{\"$ref\":\"https://xynolog.org/protocol/HeldJobRecord.json#/properties/jobId\"}}, \
     what HeldJobRecord's jobId is";
  refuses ~why:"has a member that takes what a verb takes state what it takes"
    "client/surface.json"
    (worker_member 2 16 (fun (m : Surface.members_item) ->
         {
           m with
           gives =
             Function
               {
                 signature =
                   Some { parameters = []; returns = None; absent = None };
               };
         }))
    "/worker/2/members/16/gives: is neither a function one of whose parameters \
     is decided in its takes nor a value decided in them, and the member takes \
     what a verb takes";
  refuses
    ~why:"has a value that takes what a verb takes hold what is not decided"
    "client/surface.json"
    (worker_member 2 9 (fun (m : Surface.members_item) ->
         {
           m with
           gives =
             gives_schema
               (fun _ ->
                 Reference
                   {
                     ref =
                       {
                         Decode.target =
                           "https://xynolog.org/protocol/JobParams.json";
                         file = "client/surface.json";
                         pointer = "/worker/2/members/9/gives/schema";
                       };
                     type_arguments = None;
                   })
               m.gives;
         }))
    "/worker/2/members/9/gives: is neither a function one of whose parameters \
     is decided in its takes nor a value decided in them, and the member takes \
     what a verb takes";
  refuses ~why:"has a value's takes miss a value of what decides it"
    "client/surface.json"
    (worker_member 2 9 (fun (m : Surface.members_item) ->
         { m with takes = Some [ ("mark", "MarkJobParams") ] }))
    "/worker/2/members/9/takes: states [\"mark\"], not, each once and in \
     order, the values of jobType, [\"mark\",\"yield\"]";
  refuses ~why:"names a type parameter its unit does not declare"
    "client/surface.json"
    (unit_member 8 1 (fun (m : Surface.item_members_item) ->
         {
           m with
           gives =
             signature
               (fun s ->
                 {
                   s with
                   returns = Some (Type_parameter { type_parameter = "W" });
                 })
               m.gives;
         }))
    "/stateUnits/8/members/1/gives/signature/returns: names the type parameter \
     W, which cache does not declare";
  refuses ~why:"has a unit declare a type parameter none of it names"
    "client/surface.json"
    (client_surface (fun (s : Surface.t) ->
         {
           s with
           state_units =
             nth 6
               (fun (u : Surface.state_units_item) ->
                 {
                   u with
                   type_parameters =
                     some "typeParameters"
                       (fun declared ->
                         declared
                         @ [ { Surface.name = "S"; docs = "Unnamed." } ])
                       u.type_parameters;
                 })
               s.state_units;
         }))
    "/stateUnits/6/typeParameters/1: declares S, which none of search's \
     members names";
  refuses ~why:"has the cache declare its type parameters out of order"
    "client/surface.json"
    (client_surface (fun (s : Surface.t) ->
         {
           s with
           state_units =
             nth 8
               (fun (u : Surface.state_units_item) ->
                 {
                   u with
                   type_parameters =
                     some "typeParameters"
                       (function
                         | [ k; v ] -> [ v; k ]
                         | _ -> failwith "the cache declares no two")
                       u.type_parameters;
                 })
               s.state_units;
         }))
    "/stateUnits/8/typeParameters: declares [\"V\",\"K\"]: a cache declares K, \
     what a query is keyed by, and V, what it holds, in that order";
  refuses ~why:"names a type parameter outside a state unit"
    "client/surface.json"
    (worker_member 2 14 (fun (m : Surface.members_item) ->
         {
           m with
           gives =
             signature
               (fun s ->
                 {
                   s with
                   parameters =
                     nth 0
                       (parameter_schema (fun _ ->
                            Type_parameter { type_parameter = "V" }))
                       s.parameters;
                 })
               m.gives;
         }))
    "/worker/2/members/14/gives/signature/parameters/0/schema: names the type \
     parameter V, and only a state unit's members name one, which their unit \
     declares";
  refuses ~why:"gives a generic client type other type arguments"
    "client/surface.json"
    (unit_member 6 1 (fun (m : Surface.item_members_item) ->
         {
           m with
           gives =
             gives_schema
               (function
                 | Reference r ->
                     Reference
                       {
                         r with
                         type_arguments =
                           Some
                             [ ("S", Type_parameter { type_parameter = "R" }) ];
                       }
                 | _ -> failwith "state is no reference")
               m.gives;
         }))
    "/stateUnits/6/members/1/gives/schema: gives SearchState the type \
     arguments [\"S\"], and it is generic over [\"R\"]";
  refuses ~why:"has a schema decided by no member beside it"
    "client/surface.json"
    (worker_member 2 16 (fun (m : Surface.members_item) ->
         {
           m with
           gives =
             signature
               (fun s ->
                 {
                   s with
                   parameters =
                     nth 0
                       (parameter_schema
                          (decided (fun d ->
                               { d with by = By_member { member = "verb" } })))
                       s.parameters;
                 })
               m.gives;
         }))
    "/worker/2/members/16/gives/signature/parameters/0/schema/decided/by/member: \
     names verb, which is no member beside it";
  refuses ~why:"has a schema decided by a member that holds no enum's"
    "client/surface.json"
    (worker_member 2 16 (fun (m : Surface.members_item) ->
         {
           m with
           gives =
             signature
               (fun s ->
                 {
                   s with
                   parameters =
                     nth 0
                       (parameter_schema
                          (decided (fun d ->
                               { d with by = By_member { member = "attempt" } })))
                       s.parameters;
                 })
               m.gives;
         }))
    "/worker/2/members/16/gives/signature/parameters/0/schema/decided/by/member: \
     names attempt, which holds no enum's value";
  refuses ~why:"has takes miss a value of what decides it" "client/surface.json"
    (worker_member 2 16 (fun (m : Surface.members_item) ->
         { m with takes = Some [ ("mark", "MarkJobResult") ] }))
    "/worker/2/members/16/takes: states [\"mark\"], not, each once and in \
     order, the values of jobType, [\"mark\",\"yield\"]";
  refuses ~why:"has a schema decided outside what a function takes"
    "client/surface.json"
    (method_ 0 0 (fun (m : Surface.methods_item) ->
         {
           m with
           parameters =
             nth 0
               (parameter_schema (fun _ ->
                    Decided
                      {
                        decided =
                          { by = By_member { member = "get" }; in_ = Takes };
                      }))
               m.parameters;
         }))
    "/namespaces/0/methods/0/parameters/0/schema: is decided, and only what a \
     function takes or returns, or what a value holds, is";
  refuses ~why:"has a schema decided by no other parameter"
    "client/surface.json"
    (wire_member 0 (fun (m : Surface.wire_members_item) ->
         {
           m with
           gives =
             signature
               (fun s ->
                 {
                   s with
                   parameters =
                     nth 1
                       (parameter_schema
                          (decided (fun d ->
                               {
                                 d with
                                 by = By_parameter { parameter = "kind" };
                               })))
                       s.parameters;
                 })
               m.gives;
         }))
    "/wire/members/0/gives/signature/parameters/1/schema/decided/by/parameter: \
     names kind, which is no other parameter of emit";
  refuses ~why:"has a schema decided in channels by an operation's name"
    "client/surface.json"
    (wire_member 3 (fun (m : Surface.wire_members_item) ->
         {
           m with
           gives =
             signature
               (fun s ->
                 {
                   s with
                   returns =
                     some "returns"
                       (fun (returns : Surface.returns) : Surface.returns ->
                         match returns with
                         | Decided { decided = d } ->
                             Decided { decided = { d with in_ = Channels } }
                         | _ -> failwith "not decided")
                       s.returns;
                 })
               m.gives;
         }))
    "/wire/members/3/gives/signature/returns/decided/by/parameter: names \
     operation, which is no channel's name: what is decided in channels is \
     decided by a ChannelName, an UnscopedChannelName or a ScopedChannelName";
  refuses ~why:"has a parameter decide in takes" "client/surface.json"
    (wire_member 0 (fun (m : Surface.wire_members_item) ->
         {
           m with
           gives =
             signature
               (fun s ->
                 {
                   s with
                   parameters =
                     nth 1
                       (parameter_schema
                          (decided (fun d -> { d with in_ = Takes })))
                       s.parameters;
                 })
               m.gives;
         }))
    "/wire/members/0/gives/signature/parameters/1/schema/decided/in: is takes, \
     and a parameter decides only in channels, request or result";
  refuses ~why:"has a member beside a function decide in channels"
    "client/surface.json"
    (worker_member 2 16 (fun (m : Surface.members_item) ->
         {
           m with
           gives =
             signature
               (fun s ->
                 {
                   s with
                   parameters =
                     nth 0
                       (parameter_schema
                          (decided (fun d -> { d with in_ = Channels })))
                       s.parameters;
                 })
               m.gives;
         }))
    "/worker/2/members/16/gives/signature/parameters/0/schema/decided/in: is \
     channels, and a member beside the function decides only in takes";
  refuses ~why:"has a stream give a refused frame as other than a FrameRefusal"
    "client/surface.json"
    (wire_member 1 (fun (m : Surface.wire_members_item) ->
         {
           m with
           gives =
             signature
               (fun s ->
                 {
                   s with
                   returns =
                     some "returns"
                       (fun (returns : Surface.returns) : Surface.returns ->
                         match returns with
                         | Stream r ->
                             Stream
                               {
                                 r with
                                 refused =
                                   some "refused"
                                     (fun (f : Surface.reference) ->
                                       {
                                         f with
                                         ref =
                                           {
                                             f.ref with
                                             target = id "Fault.json";
                                           };
                                       })
                                     r.refused;
                               }
                         | _ -> failwith "no stream")
                       s.returns;
                 })
               m.gives;
         }))
    "/wire/members/1/gives/signature/returns/refused: is not FrameRefusal, \
     which a refused frame is given as";
  refuses ~why:"names a channel the registry does not have"
    "client/types/ChannelName.json"
    (schema "client/types/ChannelName.json" (fun s ->
         {
           s with
           enum =
             some "enum"
               (nth 0 (fun _ -> Schema.String_literal "nowhere:here"))
               s.enum;
         }))
    "/enum/0: is nowhere:here, where bus/registry.json's channels, each once \
     and in its order, have yield:created";
  refuses ~why:"leaves out a channel a resource's scope carries"
    "client/types/ScopedChannelName.json"
    (schema "client/types/ScopedChannelName.json" (fun s ->
         {
           s with
           enum =
             some "enum"
               (fun names ->
                 List.filteri (fun i _ -> i < List.length names - 1) names)
               s.enum;
         }))
    "/enum/14: is nothing, where bus/registry.json's channels audience.scoped \
     lists, each once and in its order, have job:cancelled";
  refuses ~why:"names an operation the registry does not have"
    "client/types/OperationName.json"
    (schema "client/types/OperationName.json" (fun s ->
         {
           s with
           enum =
             some "enum" (nth 0 (fun _ -> Schema.String_literal "x:y")) s.enum;
         }))
    "/enum/0: is x:y, where bus/registry.json's operations, by their requests, \
     each once and in its order, have bind:update-body";
  refuses ~why:"has a method take what is the SDK's own" "client/surface.json"
    (method_ 0 0 (fun (m : Surface.methods_item) ->
         {
           m with
           parameters =
             nth 0
               (fun (p : Surface.parameters_item) : Surface.parameters_item ->
                 match p with
                 | Value v -> Value { v with schema = None }
                 | Callback _ | Handed _ -> failwith "no value")
               m.parameters;
         }))
    "/namespaces/0/methods/0/parameters/0: states no schema, and a method \
     takes only what Protocol states";
  refuses ~why:"has a case give a parameter that is the SDK's own"
    "client/surface.json"
    (method_ 0 0 (fun (m : Surface.methods_item) ->
         {
           m with
           parameters =
             nth 0
               (fun (p : Surface.parameters_item) : Surface.parameters_item ->
                 match p with
                 | Value v -> Value { v with schema = None }
                 | Callback _ | Handed _ -> failwith "no value")
               m.parameters;
         }))
    "/namespaces/0/methods/0/cases/0/args/type: is the SDK's own, which a case \
     cannot give";
  refuses ~why:"tells CacheState's branches apart by other statuses"
    "client/types/CacheState.json"
    (schema "client/types/CacheState.json" (fun s ->
         {
           s with
           one_of =
             some "oneOf"
               (nth 0
                  (keywords
                     (property "status" (fun status ->
                          {
                            status with
                            enum =
                              some "enum"
                                (nth 0 (fun _ -> Schema.String_literal "stale"))
                                status.enum;
                          }))))
               s.one_of;
         }))
    "/oneOf: is told apart by status [\"stale\",\"ready\",\"failed\"], not, \
     one branch each and in order, CacheStatus's \
     [\"pending\",\"ready\",\"failed\"]";
  refuses ~why:"names a type parameter its client type does not declare"
    "client/types/SearchState.json"
    (schema "client/types/SearchState.json"
       (property "results" (fun results ->
            {
              results with
              items =
                some "items"
                  (keywords (fun items ->
                       { items with type_parameter = Some "S" }))
                  results.items;
            })))
    "/properties/results/items: names the type parameter S, which its \
     x-xynolog-typeParameters does not declare";
  refuses ~why:"declares a type parameter its client type does not name"
    "client/types/SearchState.json"
    (schema "client/types/SearchState.json" (fun s ->
         { s with type_parameters = Some [ "R"; "S" ] }))
    "/x-xynolog-typeParameters/1: declares S, which nothing in it names";
  refuses ~why:"has a member's gives name what is no component or client type"
    "client/surface.json"
    (worker_member 1 3 (fun (m : Surface.members_item) ->
         {
           m with
           gives = gives_schema (refer (id "WorkerConfig.json")) m.gives;
         }))
    "/worker/1/members/3/gives/schema/$ref: names \
     https://xynolog.org/protocol/WorkerConfig.json, worker/WorkerConfig.json, \
     which is not a component or a client type";
  refuses ~why:"has a member a case expects null of always hold one"
    "client/state-units.json"
    (unit_member 4 0 (fun (m : Surface.item_members_item) ->
         match m.gives with
         | Watched g ->
             { m with gives = Watched { g with absent = Some false } }
         | _ -> failwith "hoveredAnnotationId is not watched"))
    "/cases/4/steps/0/expect/unit/hoveredAnnotationId: is null, and beckon's \
     hoveredAnnotationId always holds one";
  refuses ~why:"expects a member to hold what its gives does not"
    "client/state-units.json"
    (state_units_step 45 0 (function
      | Expect { expect } ->
          Expect
            {
              expect =
                named "unit"
                  (named "isGenerating" (fun _ -> `String "no"))
                  expect;
            }
      | _ -> failwith "no expect"))
    "/cases/45/steps/0/expect/unit/isGenerating: is \"no\", which is no boolean";
  refuses ~why:"expects a member its unit does not have"
    "client/state-units.json"
    (state_units_step 45 0 (function
      | Expect { expect } ->
          Expect
            {
              expect =
                named "unit"
                  (fun unit -> unit @ [ ("isGoing", `Bool true) ])
                  expect;
            }
      | _ -> failwith "no expect"))
    "/cases/45/steps/0/expect/unit/isGoing: is no member of yield";
  refuses ~why:"has a case of a unit the surface has not"
    "client/state-units.json"
    (state_units_case 34 (fun c -> { c with unit = "nowhere" }))
    "/cases/34/unit: names nowhere, which is no state unit of \
     client/surface.json";
  refuses ~why:"has a query's value name an $id no schema states"
    "client/refresh.json"
    (refresh_query 0 (query_value (id "Nowhere.json")))
    "/queries/0/value/$ref: names https://xynolog.org/protocol/Nowhere.json, \
     an $id no JSON Schema states";
  refuses ~why:"has a query's value name a client type" "client/refresh.json"
    (refresh_query 0 (query_value (id "DeviceCode.json")))
    "/queries/0/value/$ref: names \
     https://xynolog.org/protocol/DeviceCode.json, \
     client/types/DeviceCode.json, which is not a component";
  refuses ~why:"has an MCP tool call a method the surface has not"
    "mcp/tools.json"
    (mcp_tool 1 (fun t ->
         { t with calls = nth 0 (fun _ -> "match.nowhere") t.calls }))
    "/tools/1/calls/0: match.nowhere is no method of client/surface.json";
  refuses ~why:"has an MCP tool call a method leftOut leaves out"
    "mcp/tools.json"
    (mcp_tool 1 (fun t ->
         { t with calls = nth 0 (fun _ -> "browse.annotation") t.calls }))
    "/tools/1/calls/0: browse.annotation is called, and leftOut leaves it out";
  refuses ~why:"leaves a surface method neither called nor left out"
    "mcp/tools.json"
    (mcp (fun t ->
         { t with left_out = List.remove_assoc "browse.annotation" t.left_out }))
    "/leftOut: browse.annotation is a method of client/surface.json no tool \
     calls, and leftOut gives no reason for leaving it out";
  refuses ~why:"names two MCP tools alike" "mcp/tools.json"
    (mcp_tool 2 (fun t -> { t with name = "match_resources" }))
    "/tools/2/name: names match_resources, which another tool is named";
  refuses ~why:"has an MCP argument from a component that is none"
    "mcp/tools.json"
    (mcp_tool 1 (fun t ->
         {
           t with
           arguments =
             nth 0
               (fun (a : Tables.Mcp_tools.arguments_item) :
                    Tables.Mcp_tools.arguments_item ->
                 match a with
                 | Argument_member a ->
                     Argument_member { a with from = "Nowhere" }
                 | _ -> failwith "no member argument")
               t.arguments;
         }))
    "/tools/1/arguments/0/from: Nowhere is no component: components/schemas/ \
     has no Nowhere.json";
  refuses ~why:"has an MCP argument a member its component lacks"
    "mcp/tools.json"
    (mcp_tool 1 (fun t ->
         {
           t with
           arguments =
             nth 0
               (fun (a : Tables.Mcp_tools.arguments_item) :
                    Tables.Mcp_tools.arguments_item ->
                 match a with
                 | Argument_member a ->
                     Argument_member { a with member = "nowhere" }
                 | _ -> failwith "no member argument")
               t.arguments;
         }))
    "/tools/1/arguments/0/member: MatchResourcesRequest states no property \
     nowhere";
  refuses ~why:"has an MCP tool ask its caller for an instrument"
    "mcp/tools.json"
    (mcp_tool 1 (fun t ->
         {
           t with
           arguments =
             [
               Argument_member
                 {
                   from = "ResourceUpload";
                   member = "instrument";
                   optional = None;
                 };
             ];
         }))
    "/tools/1/arguments/0: is the instrument, which is the application that \
     calls the tool: the server reads it, and asks its caller for none";
  refuses ~why:"has an MCP tool's own schema refer to a schema" "mcp/tools.json"
    (mcp (fun t ->
         {
           t with
           kb =
             keywords
               (fun kb ->
                 {
                   kb with
                   ref_ =
                     Some
                       {
                         Decode.target =
                           "https://xynolog.org/protocol/ResourceId.json";
                         file = "mcp/tools.json";
                         pointer = "/kb/$ref";
                       };
                 })
               t.kb;
         }))
    "/kb/$ref: refers to a schema from the MCP layer's own";
  let control_id =
    "does not match ^https://xynolog\\.org/protocol/[A-Z][A-Za-z]*\\.json$"
  in
  refuses ~why:"has a control method name its params by path"
    "control/methods.json"
    (control_methods (fun t ->
         {
           t with
           methods =
             nth 0
               (fun (m : Tables.Control_methods.methods_item) ->
                 { m with params = "./AboutParams.json" })
               t.methods;
         }))
    ("/methods/0/params: " ^ control_id);
  refuses ~why:"has a control notification name its params by name"
    "control/methods.json"
    (control_methods (fun t ->
         {
           t with
           notifications =
             nth 0
               (fun (n : Tables.Control_methods.notifications_item) ->
                 { n with params = "Progress" })
               t.notifications;
         }))
    ("/notifications/0/params: " ^ control_id);
  refuses ~why:"has a control method name a node within a schema"
    "control/methods.json"
    (control_methods (fun t ->
         {
           t with
           methods =
             nth 0
               (fun (m : Tables.Control_methods.methods_item) ->
                 { m with result = id "AboutResult.json#/properties/version" })
               t.methods;
         }))
    ("/methods/0/result: " ^ control_id);
  refuses ~why:"has a run run a service telemetry names none of"
    "control/RunService.json"
    (schema "control/RunService.json" (fun s ->
         {
           s with
           enum =
             some "enum"
               (nth 0 (fun _ -> Schema.String_literal "collector"))
               s.enum;
         }))
    "/enum: names \
     [collector,dispatcher,gateway,librarian,smelter,weaver,worker], where \
     service-telemetry/ServiceTelemetryTelemetry.json names \
     [archivist,dispatcher,gateway,librarian,smelter,weaver,worker]";
  refuses ~why:"states one service group twice" "control/service-groups.json"
    (service_groups (fun t ->
         {
           t with
           groups =
             nth 1
               (fun (g : Tables.Control_service_groups.groups_item) ->
                 { g with group = Record })
               t.groups;
         }))
    "/groups: names the groups \
     [record,record,issuer,knowledge-workers,providers,telemetry], where \
     ServiceGroup names \
     [record,index,issuer,knowledge-workers,providers,telemetry]";
  refuses ~why:"puts a role in two groups" "control/service-groups.json"
    (service_groups (fun t ->
         {
           t with
           groups =
             nth 0
               (fun (g : Tables.Control_service_groups.groups_item) ->
                 {
                   g with
                   roles =
                     nth 0
                       (fun _ -> Tables.Control_service_groups.Worker)
                       g.roles;
                 })
               t.groups;
         }))
    "/groups: names the roles \
     [worker,archivist,dispatcher,messaging,librarian,smelter,weaver,graph,vectors,identity,identity-store,worker,inference,embedding,collector,traces,metrics], \
     where ServiceRole names \
     [gateway,archivist,dispatcher,messaging,librarian,smelter,weaver,graph,vectors,identity,identity-store,worker,inference,embedding,collector,traces,metrics]";
  refuses ~why:"has a run run a service that is no role"
    "control/RunService.json"
    (schema "control/RunService.json" (fun s ->
         {
           s with
           enum =
             some "enum"
               (nth 0 (fun _ -> Schema.String_literal "forward"))
               s.enum;
         }))
    "/enum: names \
     [forward,dispatcher,gateway,librarian,smelter,weaver,worker], which are \
     not some of control/ServiceRole.json's \
     [gateway,archivist,dispatcher,messaging,librarian,smelter,weaver,graph,vectors,identity,identity-store,worker,inference,embedding,collector,traces,metrics]";
  refuses ~why:"has a local stack generated for a provider none names"
    "control/RootsInitParams.json"
    (schema "control/RootsInitParams.json"
       (property "inference" (fun inference ->
            {
              inference with
              enum =
                some "enum"
                  (nth 1 (fun _ -> Schema.String_literal "bedrock"))
                  inference.enum;
            })))
    "/properties/inference/enum: names [anthropic,bedrock], which are not some \
     of components/schemas/InferenceProvider.json's \
     [anthropic,google,llamacpp,ollama,openai,together,vllm]";
  refuses ~why:"has a control code answered under no JSON-RPC code"
    "errors/codes.json"
    (errors_codes (fun t ->
         {
           t with
           control =
             {
               t.control with
               codes =
                 nth 23
                   (fun (c : Tables.Errors_codes.control_codes_item) ->
                     { c with rpc = -32001 })
                   t.control.codes;
             };
         }))
    "/control/codes/23/rpc: is -32001, which is no code of \
     control/rpc-codes.json";
  refuses ~why:"has a control API answer under no JSON-RPC code"
    "control/request-cases.json"
    (request_answer 11 (fun e ->
         { e with error = { e.error with code = -32099 } }))
    "/cases/11/answer/error/code: is -32099, which is no code of \
     control/rpc-codes.json";
  refuses ~why:"has a control request case name a method the API lacks"
    "control/request-cases.json"
    (request_line 0
       "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"launcher.abouts\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\"}}")
    "/cases/0/line: names launcher.abouts, which control/methods.json states \
     no method or notification of";
  refuses ~why:"has a method the API has be answered as not found"
    "control/request-cases.json"
    (request_line 11
       "{\"jsonrpc\":\"2.0\",\"id\":2,\"method\":\"launcher.about\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\"}}")
    "/cases/11/line: names launcher.about, which control/methods.json states, \
     and is answered as no method (-32601)";
  refuses ~why:"has a refusal of params be retryable"
    "control/request-cases.json"
    (request_answer 12 (fun e ->
         {
           e with
           error =
             {
               e.error with
               data =
                 some "data"
                   (fun (d : Tables.Control_request_cases.data) ->
                     { d with retryable = true })
                   e.error.data;
             };
         }))
    "/cases/12/answer/error/data/retryable: is true, where errors/codes.json \
     states control.invalid-params is false (/control/codes/0/retryable)";
  refuses ~why:"has an operation's failure answered as invalid params"
    "control/request-cases.json"
    (request_answer 12 (fun e ->
         {
           e with
           error =
             {
               e.error with
               data =
                 some "data"
                   (fun (d : Tables.Control_request_cases.data) ->
                     { d with code = "control.invalid-value" })
                   e.error.data;
             };
         }))
    "/cases/12/answer/error/data/code: is control.invalid-value, which \
     errors/codes.json answers under -32000, not -32602 (/control/codes/4/rpc)";
  refuses ~why:"has a method not found carry a control code"
    "control/request-cases.json"
    (request_answer 11 (fun e ->
         {
           e with
           error =
             {
               code = -32601;
               data =
                 Some
                   {
                     code = "control.failed";
                     retryable = true;
                     fields = None;
                     supported = None;
                     may_still_run = None;
                   };
             };
         }))
    "/cases/11/answer/error/data: is stated, and no control code of \
     errors/codes.json is answered under -32601";
  refuses ~why:"has a cancelled answer not say whether it may still run"
    "control/sequence-cases.json"
    (sequence_step 2 2 (fun step ->
         {
           step with
           seen =
             [
               Error
                 {
                   answer =
                     {
                       id = Some (`Int 1);
                       error =
                         {
                           code = -32000;
                           data =
                             Some
                               {
                                 code = "control.cancelled";
                                 retryable = false;
                                 fields = None;
                                 supported = None;
                                 may_still_run = None;
                               };
                         };
                     };
                 };
             ];
         }))
    "/cases/2/steps/2/seen/0/answer/error/data: does not say mayStillRun, \
     which every control.cancelled says";
  refuses ~why:"has a refusal of params say whether it may still run"
    "control/request-cases.json"
    (request_answer 12 (fun e ->
         {
           e with
           error =
             {
               e.error with
               data =
                 some "data"
                   (fun (d : Tables.Control_request_cases.data) ->
                     { d with may_still_run = Some false })
                   e.error.data;
             };
         }))
    "/cases/12/answer/error/data/mayStillRun: is stated, and only \
     control.cancelled says it";
  refuses ~why:"has a sequence ask for a method the API lacks"
    "control/sequence-cases.json"
    (sequence_line 0 0
       "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"workers.lists\",\"params\":{}}")
    "/cases/0/steps/0/does/line: names workers.lists, which \
     control/methods.json states no method of, nor a notification from the \
     client";
  refuses ~why:"has a sequence send what only the launcher does"
    "control/sequence-cases.json"
    (sequence_line 0 0
       "{\"jsonrpc\":\"2.0\",\"method\":\"notifications/progress\",\"params\":{\"requestId\":1,\"kind\":\"log\",\"text\":\"hello\"}}")
    "/cases/0/steps/0/does/line: names notifications/progress, which \
     control/methods.json states no method of, nor a notification from the \
     client";
  refuses ~why:"has a sequence send params its method doesn't take"
    "control/sequence-cases.json"
    (sequence_line 0 0
       "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"workers.list\",\"params\":{}}")
    "/cases/0/steps/0/does/line: has params that are not \
     https://xynolog.org/protocol/WorkersListParams.json's, at \"\": lacks \
     apiVersion";
  refuses ~why:"has a sequence send what is not JSON"
    "control/sequence-cases.json"
    (sequence_line 0 0 "workers.list")
    "/cases/0/steps/0/does/line: is not JSON";
  refuses ~why:"has a sequence send what is no JSON-RPC 2.0"
    "control/sequence-cases.json"
    (sequence_line 0 0
       "{\"id\":1,\"method\":\"workers.list\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\"}}")
    "/cases/0/steps/0/does/line: is no JSON-RPC 2.0 message: \
     control/request-cases.json has what is answered to such a line";
  refuses ~why:"has a sequence ask under an id that is none"
    "control/sequence-cases.json"
    (sequence_line 0 0
       "{\"jsonrpc\":\"2.0\",\"id\":1.5,\"method\":\"workers.list\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\"}}")
    "/cases/0/steps/0/does/line: has an id that is not \
     https://xynolog.org/protocol/RequestId.json's, at \"\": is 1.5, which is \
     no string or integer";
  refuses ~why:"has a sequence ask under no id" "control/sequence-cases.json"
    (sequence_line 0 0
       "{\"jsonrpc\":\"2.0\",\"method\":\"workers.list\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\"}}")
    "/cases/0/steps/0/does/line: asks for workers.list under no id";
  refuses ~why:"has a sequence give a cancellation an id"
    "control/sequence-cases.json"
    (sequence_line 0 0
       "{\"jsonrpc\":\"2.0\",\"id\":5,\"method\":\"notifications/cancelled\",\"params\":{\"requestId\":1}}")
    "/cases/0/steps/0/does/line: gives notifications/cancelled an id";
  refuses ~why:"has a sequence of Lean's ask for a method the API lacks"
    "control/lean-sequence-cases.json"
    (tables (fun (t : Tables.t) ->
         let lean = t.control_lean_sequence_cases in
         {
           t with
           control_lean_sequence_cases =
             {
               lean with
               cases =
                 nth 0
                   (fun (c : Tables.Control_lean_sequence_cases.cases_item) ->
                     {
                       c with
                       steps =
                         nth 0
                           (fun (step :
                                  Tables.Control_lean_sequence_cases
                                  .control_sequence_cases_steps_item) ->
                             {
                               step with
                               does =
                                 Line
                                   {
                                     line =
                                       "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"workers.lists\",\"params\":{}}";
                                   };
                             })
                           c.steps;
                     })
                   lean.cases;
             };
         }))
    "/cases/0/steps/0/does/line: names workers.lists, which \
     control/methods.json states no method of, nor a notification from the \
     client";
  refuses ~why:"has a method that isn't exclusive give up its turn"
    "control/methods.json"
    (control_methods (fun t ->
         {
           t with
           methods =
             nth 0
               (fun (m : Tables.Control_methods.methods_item) ->
                 { m with gives_up_turn = true })
               t.methods;
         }))
    "/methods/0/givesUpTurn: launcher.about is not exclusive, so it has no \
     turn to give up";
  refuses ~why:"has an internal error carry no control code"
    "control/rpc-codes.json"
    (rpc_code 4 (fun c ->
         {
           c with
           data =
             some "data"
               (fun (d : Tables.Control_rpc_codes.error_data) ->
                 { d with code = "control.crashed" })
               c.data;
         }))
    "/codes/4/data/code: is \"control.crashed\", which is no control code of \
     errors/codes.json";
  refuses ~why:"states one JSON-RPC code twice" "control/rpc-codes.json"
    (rpc_code 5 (fun c -> { c with number = -32700 }))
    "/codes/5/number: is -32700, which an earlier code states";
  refuses ~why:"has a control method send a notification none states"
    "control/methods.json"
    (control_methods (fun t ->
         {
           t with
           methods =
             nth 2
               (fun (m : Tables.Control_methods.methods_item) ->
                 {
                   m with
                   sends = nth 0 (fun _ -> "notifications/nowhere") m.sends;
                 })
               t.methods;
         }))
    "/methods/2/sends/0: notifications/nowhere, which the table states no \
     notification of";
  refuses ~why:"has a control method send what the client sends"
    "control/methods.json"
    (control_methods (fun t ->
         {
           t with
           methods =
             nth 2
               (fun (m : Tables.Control_methods.methods_item) ->
                 {
                   m with
                   sends = nth 0 (fun _ -> "notifications/cancelled") m.sends;
                 })
               t.methods;
         }))
    "/methods/2/sends/0: notifications/cancelled, which the client sends, not \
     the launcher";
  refuses ~why:"has control/methods.json name an $id no schema states"
    "control/methods.json"
    (control_methods (fun t -> { t with error_data = id "Nowhere.json" }))
    "/errorData: names https://xynolog.org/protocol/Nowhere.json, an $id no \
     JSON Schema states";
  refuses ~why:"has control/methods.json name a schema outside control/"
    "control/methods.json"
    (control_methods (fun t -> { t with api_version = id "JobId.json" }))
    "/apiVersion: names https://xynolog.org/protocol/JobId.json, \
     components/schemas/JobId.json, which is not a schema of control/";
  refuses ~why:"has a retry set's statuses out of order" "retry/rules.json"
    (retry_rules (fun r -> { r with boot = { statuses = [ 503; 429; 504 ] } }))
    "/boot/statuses: is not in ascending order";
  refuses ~why:"has a retry set name a status its statusFrom covers"
    "retry/rules.json"
    (retry_rules (fun r ->
         { r with job = { r.job with statuses = [ 408; 429; 502 ] } }))
    "/job/statusFrom: is 500, and /job/statuses names 502, which it covers";
  refuses ~why:"has a retry set name a status no row of its rule retries"
    "retry/rules.json"
    (retry_rules (fun r ->
         { r with boot = { statuses = [ 429; 503; 504; 507 ] } }))
    "/boot/statuses/3: is 507, and no row of retry/cases.json's boot rule \
     retries it";
  refuses ~why:"has a base64 case read as bytes other than its own"
    "json/binary-cases.json"
    (binary_case 4 (fun c -> { c with bytes = Some "fe" }))
    "/cases/4: \"/w==\" is read as ff by RFC 4648, where the case says fe";
  refuses ~why:"has a refused base64 case RFC 4648 reads"
    "json/binary-cases.json"
    (binary_case 7 (fun c -> { c with text = "/w==" }))
    "/cases/7: \"/w==\" is read as ff by RFC 4648, where the case says refused";
  refuses ~why:"has a base64 case whose unused bits are not zero"
    "json/binary-cases.json"
    (binary_case 1 (fun c -> { c with text = "YR==" }))
    "/cases/1: \"YR==\" is refused by RFC 4648, where the case says 61";
  refuses ~why:"has a media type's viewer be none of the viewers"
    "media-types/registry.json"
    (media_type 0 (fun m -> { m with render = "picture" }))
    "/mediaTypes/0/render: is \"picture\", which the table's render does not \
     have";
  refuses ~why:"has a media type's anchoring be none of the models"
    "media-types/registry.json"
    (media_type 0 (fun m -> { m with anchoring = "words" }))
    "/mediaTypes/0/anchoring: is \"words\", which the table's anchoring does \
     not have";
  refuses ~why:"has a media type's text come from none of the sources"
    "media-types/registry.json"
    (media_type 0 (fun m -> { m with text_source = "memory" }))
    "/mediaTypes/0/textSource: is \"memory\", which the table's textSource \
     does not have";
  refuses ~why:"has a media type be annotated that has no viewer"
    "media-types/registry.json"
    (media_type 0 (fun m -> { m with render = "none" }))
    "/mediaTypes/0/anchoring: is \"text-selector\", and text/markdown has no \
     viewer to annotate it in: its render is none";
  refuses ~why:"has an SVG be another size than its sides"
    "annotations/svg-size-cases.json"
    (svg_size_case 0 (fun c -> { c with size = { c.size with width = 301. } }))
    "/cases/0/size: is 300 by 200 by SVG 2 and CSS Images 3, where the case \
     says 301 by 200";
  refuses ~why:"has a length in no unit size an SVG"
    "annotations/svg-size-cases.json"
    (svg_size_case 22 (fun c -> { c with width = Some "80dpi" }))
    "/cases/22/size: is 300 by 150 by SVG 2 and CSS Images 3, where the case \
     says 80 by 150";
  refuses ~why:"has an SVG be the size of its viewBox"
    "annotations/svg-size-cases.json"
    (svg_size_case 26 (fun c ->
         { c with size = { width = 600.; height = 400. } }))
    "/cases/26/size: is 225 by 150 by SVG 2 and CSS Images 3, where the case \
     says 600 by 400";
  refuses ~why:"has a viewBox of no width give an SVG a ratio"
    "annotations/svg-size-cases.json"
    (svg_size_case 26 (fun c -> { c with view_box = Some "0 0 0 400" }))
    "/cases/26/size: is 300 by 150 by SVG 2 and CSS Images 3, where the case \
     says 225 by 150";
  refuses ~why:"has a tag of a country name no language"
    "locales/tag-cases.json"
    (tag_case 2 (fun c -> { c with language = None }))
    "/cases/2: is en by the table's comment, where the case says none of the \
     registry's";
  refuses ~why:"has an old code taken for the one the registry has"
    "locales/tag-cases.json"
    (tag_case 22 (fun c -> { c with language = Some "he" }))
    "/cases/22: is none of the registry's by the table's comment, where the \
     case says he";
  refuses ~why:"has a country count over the characters a tag states"
    "locales/tag-cases.json"
    (tag_case 14 (fun c -> { c with traditional_chinese = true }))
    "/cases/14: is zh by the table's comment, where the case says zh, in \
     traditional characters";
  refuses ~why:"has what follows a subtag of one character read"
    "locales/tag-cases.json"
    (tag_case 18 (fun c -> { c with tag = "zh-hant" }))
    "/cases/18: is zh, in traditional characters by the table's comment, where \
     the case says zh";
  refuses ~why:"has a code that a tag is never read as" "locales/registry.json"
    (locale 0 (fun l -> { l with code = "nb" }))
    "/locales/0/code: is nb, which locales/tag-cases.json reads as no";
  refuses ~why:"has a retry row a status set disagrees with" "retry/cases.json"
    (retry_rules (fun r ->
         {
           r with
           transport =
             { r.transport with statuses = [ 408; 413; 429; 500; 502; 503 ] };
         }))
    "/rules/27/retries: is true, and retry/rules.json's transport set says \
     false";
  refuses ~why:"has a retry row the idempotent methods disagree with"
    "retry/cases.json"
    (retry_rules (fun r ->
         {
           r with
           transport =
             { r.transport with idempotent_methods = [ "GET"; "HEAD"; "PUT" ] };
         }))
    "/rules/29/retries: is true, and retry/rules.json's transport set says \
     false";
  refuses ~why:"has a retry row the no-response verdict disagrees with"
    "retry/cases.json"
    (retry_rules (fun r ->
         { r with refresh = { r.refresh with no_response = false } }))
    "/rules/37/retries: is true, and retry/rules.json's refresh set says false";
  refuses ~why:"has a follow row its codes disagree with" "retry/cases.json"
    (retry_rules (fun r ->
         {
           r with
           follow =
             {
               codes = [ "bus.peer-unavailable"; "rate-limited"; "unavailable" ];
             };
         }))
    "/rules/45/retries: is true, and retry/rules.json's follow set says false";
  refuses ~why:"retries at a follow code of no vocabulary it names"
    "retry/rules.json"
    (retry_rules (fun r ->
         {
           r with
           follow = { codes = nth 0 (fun _ -> "job.failed") r.follow.codes };
         }))
    "/follow/codes/0: is job.failed, which is no code of \
     client/types/RequestFailureCode.json's vocabularies (busRequest, \
     transport)";
  refuses ~why:"names its follow codes out of order" "retry/rules.json"
    (retry_rules (fun r ->
         {
           r with
           follow =
             {
               codes =
                 [
                   "unavailable";
                   "bus.timeout";
                   "bus.peer-unavailable";
                   "rate-limited";
                 ];
             };
         }))
    "/follow/codes: is not in the order errors/codes.json states its codes";
  refuses ~why:"has a shape case read that its schema does not allow"
    "client/shape-cases.json"
    (shape_case 0 (function
      | Shape_accepted c -> Shape_accepted { c with value = `Assoc [] }
      | Shape_refused _ -> failwith "the first shape case is refused"))
    "/cases/0: is read, and Runner does not allow its value, by Protocol's \
     validator";
  refuses ~why:"has a shape case refused that its schema allows"
    "client/shape-cases.json"
    (shape_case 2 (function
      | Shape_refused c ->
          Shape_refused
            {
              c with
              value = `Assoc [ ("external", `String "db.example.org:5432") ];
            }
      | Shape_accepted _ -> failwith "the third shape case is read"))
    "/cases/2: is refused, and Runner allows its value, by Protocol's validator";
  (let control_code =
     Yojson.Safe.from_string
       {|{"code":"control.invalid-params","retryable":false}|}
   in
   match
     List.find_index
       (function
         | Tables.Client_shape_cases.Shape_accepted
             { schema = "ErrorData"; value; _ } ->
             value = control_code
         | _ -> false)
       spec.tables.client_shape_cases.cases
   with
   | Some i ->
       refuses ~why:"has a shape case read a code of another vocabulary"
         "client/shape-cases.json"
         (shape_case i (function
           | Shape_accepted c ->
               Shape_accepted
                 {
                   c with
                   value =
                     update [ "code" ] (fun _ -> `String "bus.timeout") c.value;
                 }
           | Shape_refused _ -> failwith "the case is refused"))
         (Printf.sprintf
            "/cases/%d: is read, and ErrorData does not allow its value, by \
             Protocol's validator"
            i)
   | None ->
       failwith "client/shape-cases.json reads no ErrorData of a control code");
  refuses ~why:"has a shape case name no schema file" "client/shape-cases.json"
    (shape_case 0 (function
      | Shape_accepted c -> Shape_accepted { c with schema = "Nowhere" }
      | Shape_refused _ -> failwith "the first shape case is refused"))
    "/cases/0/schema: Nowhere names no schema file";
  refuses ~why:"has a span of a recording end otherwise than its value"
    "annotations/media-fragment-cases.json"
    (read_fragment 0 (fun c ->
         { c with found = Some { start = 10.; end_ = Some 21.; region = None } }))
    "/read/0: is 10 to 20 by Media Fragments URI 1.0, where the case says 10 \
     to 21";
  refuses ~why:"has a moment of a recording found"
    "annotations/media-fragment-cases.json"
    (read_fragment 0 (fun c -> { c with fragment = "t=10,10" }))
    "/read/0: is nothing by Media Fragments URI 1.0, where the case says 10 to \
     20";
  refuses ~why:"has the first of two spans of a recording count"
    "annotations/media-fragment-cases.json"
    (read_fragment 0 (fun c -> { c with fragment = "t=10,20&t=1,2" }))
    "/read/0: is 1 to 2 by Media Fragments URI 1.0, where the case says 10 to \
     20";
  refuses ~why:"has a rectangle of a video's picture unread"
    "annotations/media-fragment-cases.json"
    (read_fragment 0 (fun c -> { c with fragment = "t=10,20&xywh=1,2,3,4" }))
    "/read/0: is 10 to 20 in 1,2,3,4 pixels by Media Fragments URI 1.0, where \
     the case says 10 to 20";
  refuses ~why:"has a span written with a zero at a fraction's end"
    "annotations/media-fragment-cases.json"
    (written_fragment 2 (fun c -> { c with fragment = Some "t=12.50,17" }))
    "/written/2: is t=12.5,17 by the table's comment, where the case says \
     t=12.50,17";
  refuses ~why:"has half a millisecond go down"
    "annotations/media-fragment-cases.json"
    (written_fragment 7 (fun c -> { c with fragment = Some "t=0.062,0.187" }))
    "/written/7: is t=0.063,0.188 by the table's comment, where the case says \
     t=0.062,0.187";
  refuses ~why:"has a moment written as a span"
    "annotations/media-fragment-cases.json"
    (written_fragment 10 (fun c -> { c with fragment = Some "t=10,10" }))
    "/written/10: is nothing by the table's comment, where the case says \
     t=10,10";
  refuses ~why:"has a rectangle of a PDF found on another page than its value's"
    "annotations/pdf-fragment-cases.json"
    (read_pdf_fragment 0 (fun c ->
         {
           c with
           rectangle =
             Some { page = 2; x = 72.; y = 700.; width = 240.; height = 12. };
         }))
    "/read/0: is 72,700,240,12 on page 1 by the table's comment, where the \
     case says 72,700,240,12 on page 2";
  refuses ~why:"has a number of a PDF's rectangle read with an exponent"
    "annotations/pdf-fragment-cases.json"
    (read_pdf_fragment 0 (fun c ->
         {
           c with
           selector =
             update [ "value" ]
               (fun _ -> `String "page=1&viewrect=7.2e1,700,240,12")
               c.selector;
         }))
    "/read/0: is nothing by the table's comment, where the case says \
     72,700,240,12 on page 1";
  let written_with changed :
      Tables.Annotations_pdf_fragment_cases.written_item ->
      Tables.Annotations_pdf_fragment_cases.written_item = function
    | Written c -> Written { c with selector = changed c.selector }
    | Refused _ -> failwith "the case is refused"
  in
  refuses ~why:"has a number of a PDF's rectangle written with an exponent"
    "annotations/pdf-fragment-cases.json"
    (written_pdf_fragment 0
       (written_with
          (update [ "value" ] (fun _ -> `String "page=1&viewrect=72,7e2,240,12"))))
    "/written/0: is \
     {\"conformsTo\":\"http://tools.ietf.org/rfc/rfc3778\",\"type\":\"FragmentSelector\",\"value\":\"page=1&viewrect=72,700,240,12\"} \
     by the table's comment, where the case says \
     {\"conformsTo\":\"http://tools.ietf.org/rfc/rfc3778\",\"type\":\"FragmentSelector\",\"value\":\"page=1&viewrect=72,7e2,240,12\"}";
  refuses ~why:"has a PDF's selector written without its syntax"
    "annotations/pdf-fragment-cases.json"
    (written_pdf_fragment 0
       (written_with (members (List.remove_assoc "conformsTo"))))
    "/written/0: is \
     {\"conformsTo\":\"http://tools.ietf.org/rfc/rfc3778\",\"type\":\"FragmentSelector\",\"value\":\"page=1&viewrect=72,700,240,12\"} \
     by the table's comment, where the case says \
     {\"type\":\"FragmentSelector\",\"value\":\"page=1&viewrect=72,700,240,12\"}";
  refuses ~why:"has a PDF's selector written that finds no rectangle"
    "annotations/pdf-fragment-cases.json"
    (written_pdf_fragment 0 (function
      | Written c ->
          Written
            {
              c with
              rectangle = { c.rectangle with page = 0 };
              selector =
                update [ "value" ]
                  (fun _ -> `String "page=0&viewrect=72,700,240,12")
                  c.selector;
            }
      | Refused _ -> failwith "the case is refused"))
    "/written/0/selector: is nothing by the table's comment, where the case \
     says 72,700,240,12 on page 0";
  refuses ~why:"refuses a rectangle of a PDF that PdfCoordinate has"
    "annotations/pdf-fragment-cases.json"
    (written_pdf_fragment 13 (function
      | Refused c ->
          Refused
            {
              c with
              rectangle = update [ "page" ] (fun _ -> `Int 1) c.rectangle;
            }
      | Written _ -> failwith "the case is written"))
    "/written/13: is refused, and PdfCoordinate allows its rectangle, by \
     Protocol's validator";
  refuses ~why:"has a span of a PDF on a rectangle that its fragment is not of"
    "annotations/pdf-locate-cases.json"
    (located_in_a_pdf 0 (fun c ->
         { c with fragments = [ "page=1&viewrect=106,700,32.0,12" ] }))
    "/cases/0/fragments: is page=1&viewrect=106,700,32,12 by \
     annotations/pdf-fragment-cases.json's comment, where the case says \
     page=1&viewrect=106,700,32.0,12";
  refuses ~why:"names a schema by its path"
    "components/schemas/JobCancelRequest.json"
    (schema "components/schemas/JobCancelRequest.json"
       (property "jobId" (retarget "./JobId.json")))
    "/properties/jobId/$ref: names the JSON Schema ./JobId.json by its path: a \
     JSON Schema is named by its $id, https://xynolog.org/protocol/JobId.json";
  refuses ~why:"maps a discriminator's value to a schema's path"
    "components/schemas/JobDescription.json"
    (schema "components/schemas/JobDescription.json" (fun layer ->
         {
           layer with
           discriminator =
             some "discriminator"
               (fun (d : Schema.discriminator) ->
                 {
                   d with
                   mapping =
                     some "mapping"
                       (named "mark" (fun _ -> "./MarkJobDescription.json"))
                       d.mapping;
                 })
               layer.discriminator;
         }))
    "/discriminator/mapping/mark: maps mark to \"./MarkJobDescription.json\", \
     which is no JSON Schema's $id";
  refuses ~why:"has an integer with no maximum"
    "components/schemas/JobMetadata.json"
    (schema "components/schemas/JobMetadata.json"
       (properties
          (named "retryCount" (fun _ ->
               Schema.Schema
                 {
                   Schema.empty with
                   type_ = Some [ Integer ];
                   minimum = Some 0.;
                 }))))
    "/properties/retryCount: is an integer with no maximum: every integer \
     states one, 9007199254740991 at the most";
  refuses ~why:"has an integer bounded past 2^53 - 1"
    "components/schemas/JobMetadata.json"
    (schema "components/schemas/JobMetadata.json"
       (property "retryCount" (fun count ->
            { count with maximum = Some 9007199254740992. })))
    "/properties/retryCount: is an integer whose maximum is past \
     9007199254740991, the largest every SDK's numbers hold exactly";
  refuses ~why:"has an integer with no minimum"
    "components/schemas/JobMetadata.json"
    (schema "components/schemas/JobMetadata.json"
       (properties
          (named "retryCount" (fun _ ->
               Schema.Schema
                 {
                   Schema.empty with
                   type_ = Some [ Integer ];
                   maximum = Some 9007199254740991.;
                 }))))
    "/properties/retryCount: is an integer with no minimum: every integer \
     states one, -9007199254740991 at the least";
  refuses ~why:"has an integer bounded below -(2^53 - 1)"
    "components/schemas/JobMetadata.json"
    (schema "components/schemas/JobMetadata.json"
       (property "retryCount" (fun count ->
            { count with minimum = Some (-9007199254740992.) })))
    "/properties/retryCount: is an integer whose minimum is below \
     -9007199254740991, the least every SDK's numbers hold exactly";
  refuses ~why:"has an integer with no maximum in a schema a table holds"
    "mcp/tools.json"
    (mcp_tool 21 (fun t ->
         {
           t with
           result =
             some "result"
               (function
                 | Tables.Mcp_tools.Members m ->
                     Tables.Mcp_tools.Members
                       {
                         members =
                           named "reached"
                             (function
                               | Tables.Mcp_tools.Result_own r ->
                                   Tables.Mcp_tools.Result_own
                                     {
                                       r with
                                       own =
                                         keywords
                                           (fun own ->
                                             { own with maximum = None })
                                           r.own;
                                     }
                               | _ -> failwith "not the tool's own")
                             m.members;
                       }
                 | _ -> failwith "no members")
               t.result;
         }))
    "/tools/21/result/members/reached/own: is an integer with no maximum: \
     every integer states one, 9007199254740991 at the most";
  refuses ~why:"bounds a number a model answers with"
    "worker/answer-formats.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           worker_answer_formats =
             {
               t.worker_answer_formats with
               formats =
                 nth 5
                   (fun (f : Tables.Worker_answer_formats.formats_item) ->
                     {
                       f with
                       element =
                         keywords
                           (property "count" (fun count ->
                                { count with minimum = Some 0. }))
                           f.element;
                     })
                   t.worker_answer_formats.formats;
             };
         }))
    "/formats/5/element/properties/count: states minimum, and a schema a model \
     is held to bounds no number: not every provider takes one that does";
  refuses ~why:"lacks a path item a document names" "openapi.json"
    (fun (spec : Spec.t) ->
      { spec with path_items = without "paths/get-health.json" spec.path_items })
    "/paths/~1api~1health/$ref: names paths/get-health.json, which Protocol \
     does not have";
  refuses ~why:"names a path item by what is not its operationId"
    "paths/get-status.json"
    (path_item "paths/get-status.json" (fun item ->
         {
           item with
           get =
             some "get"
               (fun (o : Openapi.operation) ->
                 { o with operation_id = "getState" })
               item.get;
         }))
    "/: is named get-status, and a path item's file is named by its \
     operationId, get-state";
  refuses ~why:"has a path item of two operations" "paths/get-status.json"
    (path_item "paths/get-status.json" (fun item ->
         { item with put = item.get }))
    "/: does not hold exactly one operation, and a path item's file is named \
     by its operation's operationId";
  refuses ~why:"lists a component by what is not its file's name" "openapi.json"
    (gateway_schemas
       (List.map (function
         | "HealthResponse", reference -> ("Health", reference)
         | member -> member)))
    "/components/schemas/Health/$ref: lists \
     components/schemas/HealthResponse.json as Health, and a document lists a \
     component by its file's name, HealthResponse";
  refuses ~why:"names a response's file in kebab case"
    "components/responses/at-capacity.json"
    (fun (spec : Spec.t) ->
      let repoint (reference : Decode.reference) =
        if Filename.basename reference.target = "AtCapacity.json" then
          {
            reference with
            target =
              Filename.concat
                (Filename.dirname reference.target)
                "at-capacity.json";
          }
        else reference
      in
      {
        spec with
        responses =
          List.map
            (function
              | "components/responses/AtCapacity.json", response ->
                  ("components/responses/at-capacity.json", response)
              | named -> named)
            spec.responses;
        gateway =
          {
            spec.gateway with
            components =
              {
                spec.gateway.components with
                responses =
                  Option.map
                    (List.map (fun (name, reference) ->
                         (name, repoint reference)))
                    spec.gateway.components.responses;
              };
          };
      }
      |> path_item "paths/subscribe-to-bus.json"
           (operations (fun o ->
                {
                  o with
                  responses =
                    List.map
                      (fun (status, (response : Openapi.response Openapi.or_ref))
                         ->
                        ( status,
                          match response with
                          | Ref reference -> Openapi.Ref (repoint reference)
                          | response -> response ))
                      o.responses;
                })))
    "/: is named at-capacity, and a response's file is its name in PascalCase";
  refuses ~why:"names a JSON Schema's file in kebab case"
    "components/schemas/lower-case.json"
    (fun (spec : Spec.t) ->
      {
        spec with
        schemas =
          spec.schemas
          @ [
              ( "components/schemas/lower-case.json",
                Schema.Schema
                  {
                    Schema.empty with
                    schema = Some ();
                    id = Some (id "lower-case.json");
                    type_ = Some [ String ];
                  } );
            ];
      })
    "/: is named lower-case, and a JSON Schema's file is its name in PascalCase";
  refuses ~why:"has a directory not named in kebab case" "librarian/Elements"
    (fun (spec : Spec.t) ->
      let from = "librarian/elements/" in
      {
        spec with
        schemas =
          List.map
            (fun (file, schema) ->
              if String.starts_with ~prefix:from file then
                ( "librarian/Elements/"
                  ^ String.sub file (String.length from)
                      (String.length file - String.length from),
                  schema )
              else (file, schema))
            spec.schemas;
      })
    "/: is a directory named Elements, and a directory's name is in kebab case";
  refuses ~why:"has an area not named in kebab case" "Stray_Area"
    (fun (spec : Spec.t) ->
      {
        spec with
        schemas =
          spec.schemas
          @ [
              ( "Stray_Area/Notes.json",
                Schema.Schema
                  {
                    Schema.empty with
                    schema = Some ();
                    id = Some (id "Notes.json");
                    type_ = Some [ Object ];
                  } );
            ];
      })
    "/: is a directory named Stray_Area, and a directory's name is in kebab \
     case";
  refuses ~why:"has two responses of one name"
    "archivist/responses/Unauthorized.json"
    (fun (spec : Spec.t) ->
      {
        spec with
        responses =
          spec.responses
          @ [
              ( "archivist/responses/Unauthorized.json",
                List.assoc "archivist/responses/ArchivistUnauthorized.json"
                  spec.responses );
            ];
      }
      |> path_item "archivist/paths/list-streams.json"
           (operations (fun o ->
                {
                  o with
                  responses =
                    List.map
                      (fun (status, (response : Openapi.response Openapi.or_ref))
                         ->
                        ( status,
                          match response with
                          | Ref r
                            when r.target
                                 = "../responses/ArchivistUnauthorized.json" ->
                              Openapi.Ref
                                {
                                  r with
                                  target = "../responses/Unauthorized.json";
                                }
                          | response -> response ))
                      o.responses;
                })))
    "/: is the response Unauthorized, as \
     components/responses/Unauthorized.json is: a response is named by its \
     file, and no two share a name";
  refuses ~why:"has a table's schema with no table" "retry/RetryLost.json"
    (fun (spec : Spec.t) ->
      let file = "retry/RetryLost.json" in
      {
        spec with
        schemas =
          spec.schemas
          @ [
              ( file,
                Schema.Schema
                  {
                    Schema.empty with
                    schema = Some ();
                    id = Some (id "RetryLost.json");
                    all_of =
                      Some
                        [
                          Schema.Schema
                            {
                              Schema.empty with
                              ref_ =
                                Some
                                  {
                                    target = id "CaseTable.json";
                                    file;
                                    pointer = "/allOf/0/$ref";
                                  };
                            };
                        ];
                  } );
            ];
      })
    "/: is a table's schema, and no table beside it is named for it";
  refuses ~why:"has a table value its schema refuses" "jobs/retry-cases.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           jobs_retry_cases =
             {
               t.jobs_retry_cases with
               cases =
                 nth 0
                   (fun (c : Tables.Jobs_retry_cases.cases_item) ->
                     { c with retry_count = -1 })
                   t.jobs_retry_cases.cases;
             };
         }))
    "/cases/0/retryCount: is less than 0";
  refuses ~why:"has a component a route uses that the gateway does not list"
    "components/schemas/HealthResponse.json"
    (gateway_schemas (List.remove_assoc "HealthResponse"))
    "/: is a component schema, and the gateway's document does not list it";
  refuses ~why:"has a service's schema listed by the gateway" "openapi.json"
    (gateway_schemas (fun schemas ->
         schemas
         @ [
             ( "WorkerConfig",
               {
                 Decode.target = id "WorkerConfig.json";
                 file = "openapi.json";
                 pointer = "/components/schemas/WorkerConfig/$ref";
               } );
           ]))
    "/components/schemas/WorkerConfig/$ref: lists \
     https://xynolog.org/protocol/WorkerConfig.json, worker/WorkerConfig.json, \
     which is no component schema: the gateway's document lists the public \
     schemas alone";
  refuses ~why:"has a gateway route that uses a service's schema"
    "paths/get-health.json"
    (path_item "paths/get-health.json" (fun item ->
         {
           item with
           get =
             some "get"
               (fun (o : Openapi.operation) ->
                 {
                   o with
                   responses =
                     named "200"
                       (function
                         | Openapi.Inline (response : Openapi.response) ->
                             Openapi.Inline
                               {
                                 response with
                                 content =
                                   some "content"
                                     (named "application/json"
                                        (fun (media : Openapi.media_type) ->
                                          {
                                            schema =
                                              keywords
                                                (fun s ->
                                                  {
                                                    s with
                                                    ref_ =
                                                      some "$ref"
                                                        (fun (r :
                                                               Decode.reference)
                                                           ->
                                                          {
                                                            r with
                                                            target =
                                                              id
                                                                "DispatcherHealth.json";
                                                          })
                                                        s.ref_;
                                                  })
                                                media.schema;
                                          }))
                                     response.content;
                               }
                         | Ref _ -> failwith "getHealth's 200 is a reference")
                       o.responses;
                 })
               item.get;
         }))
    "/get/responses/200/content/application~1json/schema/$ref: names \
     https://xynolog.org/protocol/DispatcherHealth.json, \
     dispatcher/DispatcherHealth.json, outside components/schemas: what a \
     gateway route uses is a component schema";
  refuses ~why:"has a gateway operation that takes no trace context"
    "paths/get-health.json"
    (path_item "paths/get-health.json" (fun item ->
         {
           item with
           get =
             some "get"
               (fun (o : Openapi.operation) ->
                 {
                   o with
                   parameters =
                     some "parameters"
                       (function
                         | taken :: _ -> [ taken ]
                         | [] -> failwith "no parameters")
                       o.parameters;
                 })
               item.get;
         }))
    "/: getHealth does not take components/parameters/Tracestate.json, which \
     the gateway's document lists, and each of its operations takes";
  refuses ~why:"has a gateway operation take a parameter Protocol lacks"
    "openapi.json"
    (fun (spec : Spec.t) ->
      {
        spec with
        parameters =
          without "components/parameters/Tracestate.json" spec.parameters;
      })
    "/components/parameters/Tracestate/$ref: names \
     components/parameters/Tracestate.json, which Protocol does not have";
  refuses ~why:"has a list its schema bounds below emptied" "bus/registry.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           bus_registry =
             {
               t.bus_registry with
               docs = { t.bus_registry.docs with event_name = [] };
             };
         }))
    "/docs/eventName: has fewer than 1 items";
  refuses ~why:"has a path item no document names"
    "paths/get-health-at-root.json"
    (fun (spec : Spec.t) ->
      {
        spec with
        gateway = { spec.gateway with paths = without "/" spec.gateway.paths };
      })
    "/: is a path item nothing names";
  refuses ~why:"has a parameter nothing names"
    "components/parameters/Unnamed.json"
    (fun (spec : Spec.t) ->
      {
        spec with
        parameters =
          spec.parameters
          @ [
              ( "components/parameters/Unnamed.json",
                List.assoc "components/parameters/Tracestate.json"
                  spec.parameters );
            ];
      })
    "/: is a parameter nothing names";
  refuses ~why:"has a response nothing names"
    "components/responses/Unnamed.json"
    (fun (spec : Spec.t) ->
      {
        spec with
        responses =
          spec.responses
          @ [
              ( "components/responses/Unnamed.json",
                List.assoc "components/responses/AtCapacity.json" spec.responses
              );
            ];
      })
    "/: is a response nothing names";
  (* What a schema's, a reference's or an OpenAPI value's type admits and
     Protocol does not. *)
  let keyword ~why file change expected =
    refuses ~why file (schema file change) expected
  in
  let resource_id = "components/schemas/ResourceId.json" in
  let annotation = "components/schemas/Annotation.json" in
  let binary = "components/schemas/Binary.json" in
  keyword ~why:"has an enum value not of its type" resource_id
    (fun (l : Schema.schema) -> { l with enum = Some [ Int_literal 1 ] })
    "/enum: holds 1, which is none of string";
  keyword ~why:"has a const not of its type" resource_id
    (fun (l : Schema.schema) -> { l with const = Some (Bool_literal true) })
    "/const: holds true, which is none of string";
  keyword ~why:"has properties under a type that is no object" resource_id
    (fun (l : Schema.schema) -> { l with properties = Some [] })
    "/properties: properties under type string: only object has properties";
  keyword ~why:"has items under a type that is no array" resource_id
    (fun (l : Schema.schema) -> { l with items = Some (Boolean_schema true) })
    "/items: items under type string: only array has items";
  keyword ~why:"has codes under a type that is no string" annotation
    (fun (l : Schema.schema) -> { l with codes = Some [ "x" ] })
    "/x-xynolog-codes: x-xynolog-codes under type object: only string has \
     x-xynolog-codes";
  keyword ~why:"has a stream under a type that is no string" annotation
    (fun (l : Schema.schema) -> { l with stream = Some () })
    "/x-xynolog-stream: x-xynolog-stream under type object: only string has \
     x-xynolog-stream";
  keyword ~why:"has a source under a type that is no string" annotation
    (fun (l : Schema.schema) -> { l with source = Some () })
    "/x-xynolog-source: x-xynolog-source under type object: only string has \
     x-xynolog-source";
  keyword ~why:"states a type of no name" resource_id
    (fun (l : Schema.schema) -> { l with type_ = Some [] })
    "/type: expected a non-empty array";
  keyword ~why:"has an enum of no value" resource_id
    (fun (l : Schema.schema) -> { l with enum = Some [] })
    "/enum: expected a non-empty array";
  keyword ~why:"has no examples in its examples" resource_id
    (fun (l : Schema.schema) -> { l with examples = Some [] })
    "/examples: expected a non-empty array";
  keyword ~why:"has an allOf of no schema" resource_id
    (fun (l : Schema.schema) -> { l with all_of = Some [] })
    "/allOf: expected a non-empty array";
  keyword ~why:"has an anyOf of no schema" resource_id
    (fun (l : Schema.schema) -> { l with any_of = Some [] })
    "/anyOf: expected a non-empty array";
  keyword ~why:"has a oneOf of no schema" resource_id
    (fun (l : Schema.schema) -> { l with one_of = Some [] })
    "/oneOf: expected a non-empty array";
  keyword ~why:"has codes of no code" resource_id
    (fun (l : Schema.schema) -> { l with codes = Some [] })
    "/x-xynolog-codes: expected a non-empty array";
  keyword ~why:"has an empty code among its codes" resource_id
    (fun (l : Schema.schema) -> { l with codes = Some [ "" ] })
    "/x-xynolog-codes/0: expected a non-empty string";
  keyword ~why:"has type parameters of no type" resource_id
    (fun (l : Schema.schema) -> { l with type_parameters = Some [] })
    "/x-xynolog-typeParameters: expected a non-empty array";
  keyword ~why:"has an empty type parameter among its type parameters"
    resource_id
    (fun (l : Schema.schema) -> { l with type_parameters = Some [ "" ] })
    "/x-xynolog-typeParameters/0: expected a non-empty string";
  keyword ~why:"is a value of a type parameter of no name" resource_id
    (fun (l : Schema.schema) -> { l with type_parameter = Some "" })
    "/x-xynolog-typeParameter: expected a non-empty string";
  keyword ~why:"states an empty $id" resource_id
    (fun (l : Schema.schema) -> { l with id = Some "" })
    "/$id: expected a non-empty string";
  keyword ~why:"is a stream of what is not bytes" resource_id
    (fun (l : Schema.schema) -> { l with stream = Some () })
    "/x-xynolog-stream: x-xynolog-stream without format binary: only bytes are \
     a stream";
  keyword ~why:"is a source of what is not bytes" resource_id
    (fun (l : Schema.schema) -> { l with source = Some () })
    "/x-xynolog-source: x-xynolog-source without format binary: only bytes are \
     a source";
  keyword ~why:"is a source beside a stream" binary
    (fun (l : Schema.schema) -> { l with stream = Some (); source = Some () })
    "/x-xynolog-source: x-xynolog-source beside x-xynolog-stream: bytes opened \
     afresh are not bytes read once";
  keyword ~why:"is held and no source" binary
    (fun (l : Schema.schema) -> { l with held = Some () })
    "/x-xynolog-held: x-xynolog-held without x-xynolog-source: only a source \
     of bytes is held by its host";
  keyword ~why:"names nothing by its $ref" resource_id
    (fun (l : Schema.schema) ->
      { l with ref_ = Some { Decode.target = ""; file = ""; pointer = "" } })
    "/$ref: expected a non-empty string";
  refuses ~why:"has an operation with an empty operationId"
    "paths/get-current-user.json"
    (path_item "paths/get-current-user.json"
       (get (fun (o : Openapi.operation) -> { o with operation_id = "" })))
    "/get/operationId: expected a non-empty string";
  refuses ~why:"has a parameter with an empty name"
    "components/parameters/Tracestate.json"
    (fun (spec : Spec.t) ->
      {
        spec with
        parameters =
          named "components/parameters/Tracestate.json"
            (fun (p : Openapi.parameter) -> { p with name = "" })
            spec.parameters;
      })
    "/name: expected a non-empty string";
  refuses ~why:"has an operation's own parameter with an empty name"
    "paths/emit-on-bus.json"
    (emit_on_bus (fun (o : Openapi.operation) ->
         {
           o with
           parameters =
             some "parameters"
               (nth 0 (function
                 | Openapi.Inline (p : Openapi.parameter) ->
                     Openapi.Inline { p with name = "" }
                 | Ref _ -> failwith "parameter 0 is a reference"))
               o.parameters;
         }))
    "/post/parameters/0/name: expected a non-empty string";
  refuses ~why:"has a path item with no operation" "paths/get-current-user.json"
    (path_item "paths/get-current-user.json" (fun _ ->
         { Openapi.get = None; put = None; post = None }))
    "/: a path item with no operation";
  refuses ~why:"has a document with no server" "openapi.json"
    (fun (spec : Spec.t) ->
      { spec with gateway = { spec.gateway with servers = [] } })
    "/servers: expected a non-empty array";
  refuses ~why:"has a table row's schema with an enum of no value"
    "librarian/prompt-cases.json"
    (tables (fun (t : Tables.t) ->
         let cases = t.librarian_prompt_cases in
         {
           t with
           librarian_prompt_cases =
             {
               cases with
               elements =
                 {
                   cases.elements with
                   score =
                     keywords
                       (fun (l : Schema.schema) -> { l with enum = Some [] })
                       cases.elements.score;
                 };
             };
         }))
    "/elements/score/enum: expected a non-empty array";
  refuses ~why:"has an operation's own parameter whose schema states no type"
    "paths/emit-on-bus.json"
    (emit_on_bus (fun (o : Openapi.operation) ->
         {
           o with
           parameters =
             some "parameters"
               (nth 0 (function
                 | Openapi.Inline (p : Openapi.parameter) ->
                     Openapi.Inline
                       {
                         p with
                         schema =
                           keywords
                             (fun (l : Schema.schema) ->
                               { l with type_ = Some [] })
                             p.schema;
                       }
                 | Ref _ -> failwith "parameter 0 is a reference"))
               o.parameters;
         }))
    "/post/parameters/0/schema/type: expected a non-empty array";
  refuses ~why:"has a component schema that refers into a service's area"
    "components/schemas/Stray.json"
    (fun (spec : Spec.t) ->
      {
        spec with
        schemas =
          spec.schemas
          @ [
              ( "components/schemas/Stray.json",
                Schema.Schema
                  {
                    Schema.empty with
                    schema = Some ();
                    id = Some (id "Stray.json");
                    ref_ =
                      Some
                        {
                          Decode.target = id "WorkerConfig.json";
                          file = "components/schemas/Stray.json";
                          pointer = "/$ref";
                        };
                  } );
            ];
      }
      |> gateway_schemas (fun schemas ->
          schemas
          @ [
              ( "Stray",
                {
                  Decode.target = id "Stray.json";
                  file = "openapi.json";
                  pointer = "/components/schemas/Stray/$ref";
                } );
            ]))
    "/$ref: names https://xynolog.org/protocol/WorkerConfig.json, \
     worker/WorkerConfig.json, outside components/schemas: a component schema \
     refers to component schemas alone";
  refuses ~why:"has Archivist's own schema put back among the components"
    "components/schemas/ArchivistHealth.json"
    (fun (spec : Spec.t) ->
      {
        spec with
        schemas =
          List.map
            (fun (file, schema) ->
              ( (if file = "archivist/ArchivistHealth.json" then
                   "components/schemas/ArchivistHealth.json"
                 else file),
                schema ))
            spec.schemas;
      }
      |> gateway_schemas (fun schemas ->
          schemas
          @ [
              ( "ArchivistHealth",
                {
                  Decode.target = id "ArchivistHealth.json";
                  file = "openapi.json";
                  pointer = "/components/schemas/ArchivistHealth/$ref";
                } );
            ]))
    "/: is reached by Archivist's document alone, not by a gateway route or \
     the bus: it is Archivist's own, so its place is archivist/";
  refuses ~why:"may return nothing, and returns nothing at all"
    "client/surface.json"
    (unit_member 9 9 (fun (m : Surface.item_members_item) ->
         {
           m with
           gives = signature (fun s -> { s with returns = None }) m.gives;
         }))
    "/stateUnits/9/members/9/gives/signature/absent: says it may return \
     nothing, and it returns nothing at all: a function that may return \
     nothing returns something when it does";
  refuses ~why:"returns a handed worker has not" "client/surface.json"
    (worker_member 1 0 (fun (m : Surface.members_item) ->
         {
           m with
           gives =
             signature
               (fun s ->
                 { s with returns = Some (Handed { handed = "nobody" }) })
               m.gives;
         }))
    "/worker/1/members/0/gives/signature/returns/handed: names nobody, which \
     is no handed of worker";
  refuses ~why:"returns a function as a member that is none"
    "client/surface.json"
    (unit_member 9 10 (fun (m : Surface.item_members_item) ->
         {
           m with
           gives =
             signature
               (fun s ->
                 { s with returns = Some (Function { function_ = "token" }) })
               m.gives;
         }))
    "/stateUnits/9/members/10/gives/signature/returns/function: names token, \
     which is no function";
  refuses ~why:"gives a method an argument it does not take"
    "client/surface.json"
    (method_case 8 1 0 (fun c ->
         {
           c with
           args =
             members (fun args -> args @ [ ("jobID", `String "job-1") ]) c.args;
         }))
    "/namespaces/8/methods/1/cases/0/args/jobID: is no parameter of job.status";
  refuses ~why:"lacks an argument a method requires" "client/surface.json"
    (method_case 2 1 0 (fun c ->
         { c with args = members (List.remove_assoc "annotationId") c.args }))
    "/namespaces/2/methods/1/cases/0/args: lacks annotationId, which \
     mark.delete requires";
  refuses ~why:"gives an argument its parameter's schema refuses"
    "client/surface.json"
    (method_case 7 4 0 (fun c ->
         { c with args = update [ "annotationId" ] (fun _ -> `Int 5) c.args }))
    "/namespaces/7/methods/4/cases/0/args/annotationId: is none of the anyOf";
  refuses ~why:"misspells a member of an object argument" "client/surface.json"
    (method_case 5 0 1 (fun c ->
         {
           c with
           args =
             update [ "options" ]
               (members
                  (List.map (function
                    | "limit", value -> ("limmit", value)
                    | member -> member)))
               c.args;
         }))
    "/namespaces/5/methods/0/cases/1/args/options/limmit: is a member the \
     schema does not state";
  refuses ~why:"answers a request with a payload in place of its response"
    "client/surface.json"
    (method_case 0 1 0 (fun c ->
         {
           c with
           answers =
             Some (`Assoc [ ("response", `Assoc [ ("changed", `Bool true) ]) ]);
         }))
    "/namespaces/0/methods/1/cases/0/answers: lacks changed";
  refuses ~why:"answers a request with no response where its result has one"
    "client/surface.json"
    (method_case 0 1 0 (fun c -> { c with answers = Some `Null }))
    "/namespaces/0/methods/1/cases/0/answers: is null, which is no object";
  refuses ~why:"answers a request with a response its result does not carry"
    "client/surface.json"
    (method_case 2 2 0 (fun c -> { c with answers = Some (`Assoc []) }))
    "/namespaces/2/methods/2/cases/0/answers: is answered on mark:archive-ok, \
     which carries no response";
  refuses ~why:"answers a call that requests nothing" "client/surface.json"
    (method_case 7 1 0 (fun c -> { c with answers = Some `Null }))
    "/namespaces/7/methods/1/cases/0/answers: beckon.click requests nothing to \
     be answered";
  refuses ~why:"gives an argument below its scalar's minimum"
    "client/surface.json"
    (method_ 6 6 (fun m ->
         {
           m with
           parameters =
             m.parameters
             @ [
                 Value
                   {
                     parameter = "atMost";
                     schema =
                       Some
                         (Scalar
                            {
                              type_ = Integer;
                              minimum = Some 0;
                              maximum = Some 9007199254740991;
                              format = None;
                              description = "How many at most.";
                            });
                     required = false;
                     absent = None;
                     refused = None;
                   };
               ];
           cases =
             nth 0
               (fun (c : Surface.cases_item) ->
                 { c with args = `Assoc [ ("atMost", `Int (-1)) ] })
               m.cases;
         }))
    "/namespaces/6/methods/6/cases/0/args/atMost: is less than 0";
  refuses ~why:"has a fixture name itself through another"
    "client/state-units.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           client_state_units =
             {
               t.client_state_units with
               fixtures =
                 {
                   t.client_state_units.fixtures with
                   context = `Assoc [ ("$fixture", `String "generation") ];
                 };
             };
         }))
    "/cases/45/steps/1/args/params/context: names the fixture generation, \
     which names itself";
  refuses ~why:"answers a request with what its reply does not carry"
    "client/state-units.json"
    (state_units_step 67 3 (function
      | Answer a ->
          Answer
            {
              a with
              payload =
                update [ "response"; "total" ] (fun _ -> `Int (-1)) a.payload;
            }
      | _ -> failwith "no answer"))
    "/cases/67/steps/3/payload/response/total: is less than 0";
  refuses ~why:"answers what is no operation's request"
    "client/state-units.json"
    (state_units_step 67 3 (function
      | Answer a -> Answer { a with answer = "job:announce" }
      | _ -> failwith "no answer"))
    "/cases/67/steps/3/answer: names job:announce, which is no operation's \
     request";
  refuses ~why:"answers a request on a channel that is none of its replies"
    "client/state-units.json"
    (state_units_step 67 3 (function
      | Answer a -> Answer { a with reply = "job:status-result" }
      | _ -> failwith "no answer"))
    "/cases/67/steps/3/reply: names job:status-result, which does not answer \
     job:list-requested";
  refuses ~why:"invokes a unit's member with an argument it does not take"
    "client/state-units.json"
    (state_units_step 17 0 (function
      | Invoke i ->
          Invoke { i with args = i.args @ [ ("contextWindow", `Int 500) ] }
      | _ -> failwith "no invoke"))
    "/cases/17/steps/0/args/contextWindow: is no parameter of \
     gather.gatherAnnotation";
  refuses ~why:"invokes a unit's member without an argument it requires"
    "client/state-units.json"
    (state_units_step 17 0 (function
      | Invoke i ->
          Invoke { i with args = List.remove_assoc "annotationId" i.args }
      | _ -> failwith "no invoke"))
    "/cases/17/steps/0/args: lacks annotationId, which gather.gatherAnnotation \
     requires";
  refuses ~why:"invokes a unit's member with an argument its schema refuses"
    "client/state-units.json"
    (state_units_step 17 0 (function
      | Invoke i ->
          Invoke { i with args = named "annotationId" (fun _ -> `Int 5) i.args }
      | _ -> failwith "no invoke"))
    "/cases/17/steps/0/args/annotationId: is 5, which is no string";
  refuses
    ~why:"invokes a unit's member with null where its parameter is not absent"
    "client/state-units.json"
    (state_units_step 7 0 (function
      | Invoke i ->
          Invoke { i with args = named "annotationId" (fun _ -> `Null) i.args }
      | _ -> failwith "no invoke"))
    "/cases/7/steps/0/args/annotationId: is null, which is no string";
  refuses ~why:"has a case invoke a unit's member with what is the SDK's own"
    "client/state-units.json"
    (unit_member 4 1 (fun (m : Surface.item_members_item) ->
         {
           m with
           gives =
             signature
               (fun s ->
                 {
                   s with
                   parameters =
                     nth 0
                       (fun (p : Surface.parameters_item) :
                            Surface.parameters_item ->
                         match p with
                         | Value v -> Value { v with schema = None }
                         | Callback _ | Handed _ -> failwith "no value")
                       s.parameters;
                 })
               m.gives;
         }))
    "/cases/7/steps/0/args/annotationId: is the SDK's own, which a case cannot \
     give";
  refuses ~why:"names a fixture the table has not" "client/surface.json"
    (method_case 5 0 0 (fun c ->
         {
           c with
           args =
             update [ "context" ]
               (fun _ -> `Assoc [ ("$fixture", `String "nowhere") ])
               c.args;
         }))
    "/namespaces/5/methods/0/cases/0/args/context: names the fixture nowhere, \
     which the table has not";
  refuses ~why:"gives a callback as an argument" "client/surface.json"
    (method_ 8 1 (fun (m : Surface.methods_item) ->
         {
           m with
           parameters =
             (match m.parameters with
             | [ Value { schema = Some calls; _ } ] ->
                 [
                   Callback
                     {
                       parameter = "jobId";
                       calls;
                       required = true;
                       returns = None;
                     };
                 ]
             | _ -> failwith "job.status takes one parameter");
         }))
    "/namespaces/8/methods/1/cases/0/args/jobId: is a callback, which a case \
     cannot give";
  refuses ~why:"has a method take a parameter twice" "client/surface.json"
    (method_ 8 1 (fun (m : Surface.methods_item) ->
         {
           m with
           parameters =
             (match m.parameters with
             | [ parameter ] -> [ parameter; parameter ]
             | _ -> failwith "job.status takes one parameter");
         }))
    "/namespaces/8/methods/1/parameters/1: names jobId, which job.status takes \
     already";
  refuses ~why:"has a signal return a value" "client/surface.json"
    (method_ 1 21 (fun (m : Surface.methods_item) ->
         {
           m with
           returns =
             Some
               (Reference
                  {
                    ref =
                      {
                        Decode.target = id "ResourceId.json";
                        file = "client/surface.json";
                        pointer = "/namespaces/1/methods/21/returns";
                      };
                    type_arguments = None;
                  });
         }))
    "/namespaces/1/methods/21/returns: is a value, and browse.click is a \
     signal, whose shape says all it gives: it returns null";
  refuses ~why:"has a count return a value" "client/surface.json"
    (method_ 7 0 (fun (m : Surface.methods_item) ->
         {
           m with
           returns =
             Some
               (Scalar
                  {
                    type_ = Integer;
                    minimum = Some 0;
                    maximum = Some 9007199254740991;
                    format = None;
                    description = "How many.";
                  });
         }))
    "/namespaces/7/methods/0/returns: is a value, and beckon.attention is a \
     count, whose shape says all it gives: it returns null";
  refuses ~why:"has a stream return nothing" "client/surface.json"
    (method_ 4 0 (fun (m : Surface.methods_item) -> { m with returns = None }))
    "/namespaces/4/methods/0/returns: is null, and gather.annotation is a \
     stream, which gives a value";
  refuses ~why:"has an events method return another channel's schema"
    "client/surface.json"
    (method_ 8 0 (fun (m : Surface.methods_item) ->
         {
           m with
           returns = some "returns" (refer (id "JobReply.json")) m.returns;
         }))
    "/namespaces/8/methods/0/returns: is not \
     https://xynolog.org/protocol/JobAnnouncement.json, the schema \
     bus/registry.json states for the channel job.announce observes";
  refuses ~why:"takes a thing of its caller's that no handed is"
    "client/surface.json"
    (method_ 8 9 (fun (m : Surface.methods_item) ->
         {
           m with
           parameters =
             nth 0
               (fun (p : Surface.parameters_item) : Surface.parameters_item ->
                 match p with
                 | Handed h -> Handed { h with handed = "nobody" }
                 | Value _ | Callback _ -> failwith "worker is no handed")
               m.parameters;
         }))
    "/namespaces/8/methods/9/parameters/0/handed: names nobody, which \
     job.claim takes, and is no handed of worker";
  refuses ~why:"claims for no worker of its caller's" "client/surface.json"
    (method_case 8 9 0 (fun c ->
         { c with args = members (List.remove_assoc "worker") c.args }))
    "/namespaces/8/methods/9/cases/0/args: lacks worker, which job.claim \
     requires";
  refuses ~why:"takes the instrument of a message it does not send"
    "client/surface.json"
    (method_ 8 5 (fun (m : Surface.methods_item) ->
         {
           m with
           parameters =
             nth 2
               (parameter_schema
                  (refer (id "JobTakeCommand.json#/properties/instrument")))
               m.parameters;
         }))
    "/namespaces/8/methods/5/parameters/2: is the instrument, and not as \
     job:settle has it: \
     https://xynolog.org/protocol/CompletedJobSettleCommand.json#/properties/instrument \
     or \
     https://xynolog.org/protocol/FailedJobSettleCommand.json#/properties/instrument \
     or \
     https://xynolog.org/protocol/ReleasedJobSettleCommand.json#/properties/instrument, \
     which a caller may leave out";
  refuses ~why:"names a reply of no operation" "bus/reply-bounds.json"
    (reply_bounds (fun replies ->
         replies
         @ [
             ( "nowhere:requested",
               [
                 ("response", Tables.Bus_reply_bounds.Grows { grows = "always" });
               ] );
           ]))
    "/replies/nowhere:requested: names nowhere:requested, which is no \
     operation of the registry";
  refuses ~why:"leaves a reply's unbounded list unnamed"
    "components/schemas/GetEntityTypesResponse.json"
    (reply_bounds (List.remove_assoc "browse:entity-types-requested"))
    "/properties/entityTypes: is response.entityTypes of \
     browse:entity-types-result, a list with no bound that \
     bus/reply-bounds.json does not name: bound it in its schema, or say what \
     bounds it";
  refuses ~why:"names a list its schema bounds" "bus/reply-bounds.json"
    (schema "components/schemas/GetEntityTypesResponse.json"
       (property "entityTypes" (fun types -> { types with max_items = Some 64 })))
    "/replies/browse:entity-types-requested/response.entityTypes: names \
     response.entityTypes of browse:entity-types-result, which its schema \
     bounds";
  refuses ~why:"names a list a reply does not carry" "bus/reply-bounds.json"
    (reply_bounds
       (named "browse:entity-types-requested" (fun entries ->
            entries
            @ [
                ( "response.nothing",
                  Tables.Bus_reply_bounds.Grows { grows = "always" } );
              ])))
    "/replies/browse:entity-types-requested/response.nothing: names \
     response.nothing of browse:entity-types-result, which it does not carry";
  refuses ~why:"bounds a list by no member of its request"
    "bus/reply-bounds.json"
    (reply_bounds
       (named "match:search-requested"
          (named "response" (fun _ ->
               Tables.Bus_reply_bounds.By { by = "nowhere" }))))
    "/replies/match:search-requested/response/by: is nowhere, which is no \
     member of match:search-requested";
  refuses ~why:"bounds a list by a member that bounds nothing"
    "bus/reply-bounds.json"
    (reply_bounds
       (named "match:search-requested"
          (named "response" (fun _ ->
               Tables.Bus_reply_bounds.By { by = "useSemanticScoring" }))))
    "/replies/match:search-requested/response/by: is useSemanticScoring of \
     match:search-requested, which is neither an array nor an integer with a \
     maximum";
  let excluded_by by =
    reply_bounds
      (named "gather:resource-requested"
         (named "response.semanticContext.excludedEntityTypes" (fun _ ->
              Tables.Bus_reply_bounds.By { by })))
  in
  refuses ~why:"bounds a list by no member within a member of its request"
    "bus/reply-bounds.json"
    (excluded_by "options.nowhere")
    "/replies/gather:resource-requested/response.semanticContext.excludedEntityTypes/by: \
     is options.nowhere, which is no member of gather:resource-requested";
  refuses ~why:"bounds a list by a member within another that bounds nothing"
    "bus/reply-bounds.json"
    (excluded_by "options.includeContent")
    "/replies/gather:resource-requested/response.semanticContext.excludedEntityTypes/by: \
     is options.includeContent of gather:resource-requested, which is neither \
     an array nor an integer with a maximum";
  refuses ~why:"says a reply never states a list its schema bounds"
    "bus/reply-bounds.json"
    (reply_bounds
       (named "gather:requested" (fun entries ->
            entries
            @ [
                ( "response.graph.nodes",
                  Tables.Bus_reply_bounds.Never { never = "since it is none" }
                );
              ])))
    "/replies/gather:requested/response.graph.nodes: names \
     response.graph.nodes of gather:complete, which its schema bounds";
  refuses ~why:"has a description of an offset leave its unit out"
    "components/schemas/TextPositionSelector.json"
    (schema "components/schemas/TextPositionSelector.json"
       (property "start" (fun start ->
            { start with description = Some "Where the selection starts." })))
    "/properties/start: carries an offset or a length of text, and its \
     description does not say that it counts code points";
  refuses ~why:"loses a member that carries an offset"
    "client/types/TextSpan.json"
    (schema "client/types/TextSpan.json" (fun s ->
         {
           s with
           defs =
             some "$defs"
               (named "Members"
                  (keywords (fun members ->
                       {
                         members with
                         all_of =
                           some "allOf"
                             (nth 0
                                (keywords
                                   (properties (List.remove_assoc "end"))))
                             members.all_of;
                       })))
               s.defs;
         }))
    "/$defs/Members/allOf/0/properties/end: is listed as carrying an offset or \
     a length of text, and is not there";
  refuses ~why:"has a new description speak of characters"
    "components/schemas/UnitCursor.json"
    (schema "components/schemas/UnitCursor.json"
       (property "size" (fun size ->
            {
              size with
              description = Some "How many characters the piece was cut at.";
            })))
    "/properties/size: speaks of an offset or of characters and does not say \
     \"code points\": \"How many characters the piece was cut at.\"";
  refuses ~why:"has a counting table hold no astral character"
    "text/offset-cases.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           text_offset_cases =
             {
               t.text_offset_cases with
               cases =
                 List.filter
                   (fun case ->
                     not
                       (String.exists
                          (fun c -> Char.code c >= 0xF0)
                          (Yojson.Safe.to_string
                             (Tables.Text_offset_cases.encode_cases_item case))))
                   t.text_offset_cases.cases;
             };
         }))
    "/: counts offsets or lengths of text and has no character outside the \
     Basic Multilingual Plane to tell code points from UTF-16 code units or \
     bytes";
  refuses ~why:"lets a stop name more than a job"
    "components/schemas/JobCancelRequest.json"
    (schema "components/schemas/JobCancelRequest.json"
       (properties (fun m -> m @ [ ("reason", string_schema) ])))
    "/: is not exactly one required jobId, a JobId, beside its emitter's \
     _userId and instrument: a stop names one job, and selects no other way";
  refuses ~why:"tells filters apart by another property"
    "components/schemas/JobFilter.json"
    (schema "components/schemas/JobFilter.json" (fun s ->
         {
           s with
           discriminator =
             some "discriminator"
               (fun (d : Schema.discriminator) ->
                 { d with property_name = "kind" })
               s.discriminator;
         }))
    "/discriminator: JobFilter is not told apart by jobType";
  refuses ~why:"maps a job description to no yield job"
    "components/schemas/JobDescription.json"
    (schema "components/schemas/JobDescription.json" (fun s ->
         {
           s with
           discriminator =
             some "discriminator"
               (fun (d : Schema.discriminator) ->
                 {
                   d with
                   mapping =
                     some "mapping" (List.remove_assoc "yield") d.mapping;
                 })
               s.discriminator;
         }))
    "/discriminator/mapping: JobDescription is told apart by [mark], JobType \
     is [mark,yield]";
  refuses ~why:"has a filter select the other job type"
    "components/schemas/MarkJobFilter.json"
    (schema "components/schemas/MarkJobFilter.json"
       (property "jobType" (fun t ->
            { t with enum = Some [ String_literal "yield" ] })))
    "/properties/jobType: JobFilter selects \
     https://xynolog.org/protocol/MarkJobFilter.json by jobType mark, whose \
     jobType is [yield]";
  refuses ~why:"opens a motivation's parameters"
    "components/schemas/HighlightingJobParams.json"
    (schema "components/schemas/HighlightingJobParams.json" (fun s ->
         { s with additional_properties = None }))
    "/: a highlighting job's parameters are open: a parameter it does not take \
     would be accepted";
  refuses ~why:"has a yield job yield what no parameters are stated for"
    "components/schemas/YieldJobParams.json"
    (schema "components/schemas/YieldJobParams.json" (fun s ->
         {
           s with
           discriminator =
             some "discriminator"
               (fun (d : Schema.discriminator) ->
                 {
                   d with
                   mapping =
                     some "mapping"
                       (List.remove_assoc "anchored-text")
                       d.mapping;
                 })
               s.discriminator;
         }))
    "/discriminator/mapping: YieldJobParams is told apart by [resource], \
     JobYield is [resource,anchored-text]";
  refuses ~why:"has nobody told what a text job is asked for"
    "components/schemas/YieldJobRequest.json"
    (schema "components/schemas/YieldJobRequest.json" (fun s ->
         {
           s with
           discriminator =
             some "discriminator"
               (fun (d : Schema.discriminator) ->
                 {
                   d with
                   mapping =
                     some "mapping"
                       (List.remove_assoc "anchored-text")
                       d.mapping;
                 })
               s.discriminator;
         }))
    "/discriminator/mapping: YieldJobRequest is told apart by [resource], \
     JobYield is [resource,anchored-text]";
  refuses ~why:"opens a text job's parameters"
    "components/schemas/AnchoredTextJobParams.json"
    (schema "components/schemas/AnchoredTextJobParams.json" (fun s ->
         { s with additional_properties = None }))
    "/: a text job's parameters are open: a parameter it does not take would \
     be accepted";
  refuses ~why:"has a text job of a file nobody derives a text from"
    "components/schemas/DerivedTextMediaType.json"
    (schema "components/schemas/DerivedTextMediaType.json" (fun s ->
         {
           s with
           enum =
             some "enum"
               (fun types -> types @ [ Schema.String_literal "text/markdown" ])
               s.enum;
         }))
    "/enum: the types are [application/pdf,text/markdown], and the types whose \
     text media-types/registry.json calls derived are [application/pdf]";
  refuses ~why:"states a yield job's parameters in three parts"
    "components/schemas/GenerationJobParams.json"
    (schema "components/schemas/GenerationJobParams.json" (fun s ->
         {
           s with
           all_of =
             some "allOf"
               (fun parts ->
                 parts
                 @ [
                     Schema.Schema { Schema.empty with type_ = Some [ Object ] };
                   ])
               s.all_of;
         }))
    "/allOf: a yield job's parameters are not stated as what is asked for and \
     its input";
  refuses ~why:"gives a yield job an input beside its context"
    "components/schemas/GenerationJobParams.json"
    (schema "components/schemas/GenerationJobParams.json" (fun s ->
         {
           s with
           all_of =
             some "allOf"
               (nth 1
                  (keywords
                     (properties (fun m -> m @ [ ("more", string_schema) ]))))
               s.all_of;
         }))
    "/allOf/1: a yield job's input is [context,more], and what everybody is \
     told leaves out exactly its context";
  refuses ~why:"opens a filter" "components/schemas/YieldJobFilter.json"
    (schema "components/schemas/YieldJobFilter.json" (fun s ->
         { s with additional_properties = None }))
    "/: a yield filter is open";
  refuses ~why:"has a filter name what a job does not have"
    "components/schemas/YieldJobFilter.json"
    (schema "components/schemas/YieldJobFilter.json"
       (properties (fun m -> m @ [ ("nowhere", string_schema) ])))
    "/properties/nowhere: a yield filter names nowhere, which a yield job \
     description does not have";
  refuses ~why:"lets a mark filter leave out its motivation"
    "components/schemas/MarkJobFilter.json"
    (schema "components/schemas/MarkJobFilter.json"
       (property "params" (fun p -> { p with required = Some [] })))
    "/properties/params: a mark filter does not always state its motivation";
  refuses ~why:"lets a yield filter leave out what is yielded"
    "components/schemas/YieldJobFilter.json"
    (schema "components/schemas/YieldJobFilter.json"
       (property "params" (fun p -> { p with required = Some [] })))
    "/properties/params: a yield filter does not always state what is yielded";
  refuses ~why:"has a yield filter name a parameter no yield job has"
    "components/schemas/YieldJobFilter.json"
    (schema "components/schemas/YieldJobFilter.json"
       (property "params"
          (properties (fun m -> m @ [ ("nowhere", string_schema) ]))))
    "/properties/params/properties/nowhere: a yield filter names \
     params.nowhere, which a yield job does not have";
  refuses ~why:"gives JobResult a discriminant"
    "components/schemas/JobResult.json"
    (schema "components/schemas/JobResult.json" (fun s ->
         {
           s with
           discriminator = Some { property_name = "kind"; mapping = None };
         }))
    "/discriminator: JobResult has a discriminant of its own";
  refuses ~why:"opens a result" "components/schemas/JobDeclined.json"
    (schema "components/schemas/JobDeclined.json" (fun s ->
         { s with additional_properties = None }))
    "/: https://xynolog.org/protocol/JobDeclined.json is open: another member \
     of JobResult would decode as it";
  refuses ~why:"opens what was made" "components/schemas/AnnotationsMade.json"
    (schema "components/schemas/AnnotationsMade.json" (fun s ->
         { s with additional_properties = None }))
    "/: https://xynolog.org/protocol/AnnotationsMade.json is open: another \
     member of JobMade would decode as it";
  refuses ~why:"has a result state a kind" "components/schemas/JobDeclined.json"
    (schema "components/schemas/JobDeclined.json"
       (properties (fun m -> m @ [ ("kind", string_schema) ])))
    "/properties/kind: https://xynolog.org/protocol/JobDeclined.json states a \
     kind";
  refuses ~why:"has two results require one member"
    "components/schemas/JobDeclined.json"
    (schema "components/schemas/JobDeclined.json" (fun s ->
         let s =
           properties
             (fun m ->
               m
               @ [
                   ( "found",
                     Schema.Schema
                       {
                         Schema.empty with
                         type_ = Some [ Integer ];
                         minimum = Some 0.;
                         maximum = Some 9007199254740991.;
                       } );
                 ])
             s
         in
         {
           s with
           required = some "required" (fun r -> r @ [ "found" ]) s.required;
         }))
    "/required: https://xynolog.org/protocol/JobDeclined.json and \
     https://xynolog.org/protocol/MarkJobDone.json both require found";
  refuses ~why:"has JobResult hold a result no verb reports"
    "components/schemas/JobResult.json"
    (schema "components/schemas/JobResult.json" (fun s ->
         {
           s with
           one_of =
             some "oneOf"
               (fun rs ->
                 rs
                 @ [
                     Schema.Schema
                       {
                         Schema.empty with
                         ref_ =
                           Some
                             {
                               Decode.target = id "JobPending.json";
                               file = "components/schemas/JobResult.json";
                               pointer =
                                 "/oneOf/"
                                 ^ string_of_int (List.length rs)
                                 ^ "/$ref";
                             };
                       };
                   ])
               s.one_of;
         }))
    "/oneOf: the verbs report \
     [https://xynolog.org/protocol/AnchoredTextJobDone.json,https://xynolog.org/protocol/JobDeclined.json,https://xynolog.org/protocol/MarkJobDone.json,https://xynolog.org/protocol/YieldJobDone.json], \
     JobResult is \
     [https://xynolog.org/protocol/MarkJobDone.json,https://xynolog.org/protocol/YieldJobDone.json,https://xynolog.org/protocol/AnchoredTextJobDone.json,https://xynolog.org/protocol/JobDeclined.json,https://xynolog.org/protocol/JobPending.json]";
  refuses ~why:"names a storage record that is no schema" "jobs/storage.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           jobs_storage =
             {
               t.jobs_storage with
               bucket = { t.jobs_storage.bucket with record = "Nowhere" };
             };
         }))
    "/bucket/record: the storage layout's record Nowhere is not a schema";
  refuses ~why:"names a storage record of the workers that is no schema"
    "jobs/storage.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           jobs_storage =
             {
               t.jobs_storage with
               workers = { t.jobs_storage.workers with record = "Nowhere" };
             };
         }))
    "/workers/record: the storage layout's record Nowhere is not a schema";
  refuses ~why:"leaves a job type without a retry budget" "jobs/budgets.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           jobs_budgets =
             {
               t.jobs_budgets with
               budgets =
                 (match t.jobs_budgets.budgets with
                 | first :: _ -> [ first ]
                 | [] -> failwith "no budgets");
             };
         }))
    "/budgets: the budgets are of [mark], and a job is one of \
     [mark,yield/anchored-text,yield/resource]";
  refuses ~why:"leaves what a yield job yields without a retry budget"
    "jobs/budgets.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           jobs_budgets =
             {
               t.jobs_budgets with
               budgets =
                 List.filter
                   (fun (row : Tables.Jobs_budgets.budgets_item) ->
                     row.yields <> Some Anchored_text)
                   t.jobs_budgets.budgets;
             };
         }))
    "/budgets: the budgets are of [mark,yield/resource], and a job is one of \
     [mark,yield/anchored-text,yield/resource]";
  let worded change =
    tables (fun (t : Tables.t) ->
        { t with steward_words = change t.steward_words })
  in
  refuses ~why:"has no row for a fact" "steward/words.json"
    (worded (fun words ->
         {
           words with
           facts =
             List.filter
               (fun (row : Tables.Steward_words.facts_item) ->
                 row.word <> Derived)
               words.facts;
         }))
    "/facts: the rows are of [resource,archived,content,decoded,anchored], and \
     the facts are [resource,archived,content,decoded,derived,anchored]";
  refuses ~why:"has two rows for whom a job is for" "steward/words.json"
    (worded (fun words -> { words with people = words.people @ words.people }))
    "/people: creator does not have one row";
  let ruling change =
    tables (fun (t : Tables.t) ->
        {
          t with
          steward_rules =
            { t.steward_rules with rules = change t.steward_rules.rules };
        })
  in
  (* The rule for texts, changed. *)
  let ruled change = ruling (List.map change) in
  let refused_rule ~why change =
    refuses ~why "steward/rules.json" (ruled change)
  in
  refuses ~why:"states a rule twice" "steward/rules.json"
    (ruling (fun rules -> rules @ rules))
    "/rules: the rules are [resource-text,resource-text], and JobRule names \
     [resource-text]";
  refused_rule ~why:"gives a word a variable too many"
    (fun rule -> { rule with for_ = { of_ = [ "r"; "c" ] } })
    "/rules/0/for/of: creator is of 2, and takes 1";
  refused_rule ~why:"has a variable stand for two sorts of thing"
    (fun rule ->
      {
        rule with
        where =
          rule.where @ [ { not = None; word = "archived"; of_ = [ "c" ] } ];
      })
    "/rules/0/where/4/of/0: c is a resource here, and a content elsewhere";
  refused_rule ~why:"concludes something of what no part of it finds"
    (fun rule ->
      {
        rule with
        where =
          List.filter
            (fun (part : Tables.Steward_rules.steward_rule_part) ->
              part.word <> "content" && part.word <> "textual")
            rule.where;
      })
    "/rules/0/holds/of/1: c is in no part of where that says what it is";
  refused_rule ~why:"denies something of what no part of it finds"
    (fun rule ->
      {
        rule with
        where =
          rule.where @ [ { not = Some (); word = "text"; of_ = [ "r"; "d" ] } ];
      })
    "/rules/0/where/4/of/1: d is in no part of where that says what it is";
  refused_rule ~why:"concludes what no job makes so"
    (fun rule -> { rule with holds = { word = "archived"; of_ = [ "r" ] } })
    "/rules/0/holds/word: no job makes archived so";
  refused_rule ~why:"asks for a job that does not make its conclusion so"
    (fun rule ->
      { rule with make = { rule.make with job_type = Mark; yields = None } })
    "/rules/0/make: text is made so by a yield/anchored-text job, and not by a \
     mark";
  refused_rule ~why:"asks for a job of another thing"
    (fun rule -> { rule with make = { rule.make with of_ = [ "r"; "r" ] } })
    "/rules/0/make/of: is of other variables than holds is";
  refused_rule ~why:"is about a word there is not"
    (fun rule ->
      {
        rule with
        where = rule.where @ [ { not = None; word = "silent"; of_ = [ "c" ] } ];
      })
    "/rules/0/where/4/word: silent is no fact, and nothing before this defines \
     it";
  refused_rule ~why:"concludes a word there is not"
    (fun rule -> { rule with holds = { rule.holds with word = "read" } })
    "/rules/0/holds/word: read is no fact, and nothing defines it";
  let defining change =
    tables (fun (t : Tables.t) ->
        {
          t with
          steward_rules =
            {
              t.steward_rules with
              definitions = change t.steward_rules.definitions;
            };
        })
  in
  let refused_definition ~why change =
    refuses ~why "steward/rules.json" (defining change)
  in
  refused_definition ~why:"defines a word before one that it is made of"
    (List.map (fun (d : Tables.Steward_rules.definitions_item) ->
         if d.word <> "textual" then d
         else
           {
             d with
             ways =
               List.map
                 (fun (way : Tables.Steward_rules.ways_item) ->
                   {
                     way with
                     where =
                       way.where
                       @ [ { not = None; word = "text"; of_ = [ "c"; "c" ] } ];
                   })
                 d.ways;
           }))
    "/definitions/0/ways/0/where/1/word: text is no fact, and nothing before \
     this defines it";
  refused_definition ~why:"makes a word of itself"
    (List.map (fun (d : Tables.Steward_rules.definitions_item) ->
         {
           d with
           ways =
             d.ways
             @ [
                 {
                   name = "again";
                   where = [ { not = None; word = d.word; of_ = d.of_ } ];
                 };
               ];
         }))
    "/definitions/0/ways/2/where/0/word: textual is no fact, and nothing \
     before this defines it";
  refused_definition ~why:"defines a word twice"
    (fun definitions -> definitions @ definitions)
    "/definitions/2/word: textual is a fact, or is defined before this";
  refused_definition ~why:"defines a fact"
    (List.map (fun (d : Tables.Steward_rules.definitions_item) ->
         { d with word = "content" }))
    "/definitions/0/word: content is a fact, or is defined before this";
  (* The definition of `text`, whose first way is changed. *)
  let refused_way ~why change =
    refused_definition ~why
      (List.map (fun (d : Tables.Steward_rules.definitions_item) ->
           if d.word <> "text" then d
           else { d with ways = change (List.hd d.ways) :: List.tl d.ways }))
  in
  refused_way ~why:"has a word be so of what nothing says"
    (fun way -> { way with where = List.tl way.where })
    "/definitions/1/ways/0/of/0: r is in no part of where that says what it is";
  refused_way ~why:"has a way that is of something the word is not of"
    (fun way ->
      {
        way with
        where = way.where @ [ { not = None; word = "archived"; of_ = [ "s" ] } ];
      })
    "/definitions/1/ways/0/where/2/of/0: text is of no s";
  refused_way ~why:"gives a word of a way a variable too many"
    (fun way ->
      {
        way with
        where =
          way.where @ [ { not = None; word = "textual"; of_ = [ "c"; "r" ] } ];
      })
    "/definitions/1/ways/0/where/2/of: textual is of 2, and takes 1";
  refused_way ~why:"has a way that takes a variable for another sort of thing"
    (fun way ->
      {
        way with
        where = way.where @ [ { not = None; word = "archived"; of_ = [ "c" ] } ];
      })
    "/definitions/1/ways/0/where/2/of/0: c is a resource here, and a content \
     elsewhere";
  refused_way ~why:"has two ways of one name"
    (fun way -> { way with name = "read" })
    "/definitions/1/ways: has two ways of one name";
  refuses ~why:"has a rule in the cases that no Steward could carry out"
    "steward/rule-cases.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           steward_rule_cases =
             {
               t.steward_rule_cases with
               rules =
                 List.map
                   (fun (rule :
                          Tables.Steward_rule_cases.steward_rules_rules_item) ->
                     { rule with where = List.tl rule.where })
                   t.steward_rule_cases.rules
                 |> List.map
                      (fun
                        (rule :
                          Tables.Steward_rule_cases.steward_rules_rules_item)
                      -> { rule with where = List.tl rule.where });
             };
         }))
    "/rules/0/holds/of/1: b is in no part of where that says what it is";
  refuses ~why:"has a definition in the cases of a word that a rule's has"
    "steward/rule-cases.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           steward_rule_cases =
             {
               t.steward_rule_cases with
               definitions =
                 List.map
                   (fun (d :
                          Tables.Steward_rule_cases
                          .steward_rules_definitions_item) ->
                     { d with word = "text" })
                   t.steward_rule_cases.definitions;
             };
         }))
    "/definitions/0/word: text is a fact, or is defined before this";
  refuses ~why:"has a rule that no case asks by" "steward/rule-cases.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           steward_rule_cases =
             {
               t.steward_rule_cases with
               cases =
                 List.map
                   (fun (case : Tables.Steward_rule_cases.cases_item) ->
                     {
                       case with
                       lacks =
                         List.filter
                           (fun (lack : Tables.Steward_rule_cases.lacks_item) ->
                             lack.rule <> "archived-text")
                           case.lacks;
                     })
                   t.steward_rule_cases.cases;
             };
         }))
    "/cases: the cases ask by [resource-text], and the rules are \
     [archived-text,resource-text]";
  (* The streams that what each event changes is held to. *)
  let module Cases = Tables.Archivist_event_rule_cases in
  let streams = spec.tables.archivist_event_rule_cases.cases in
  let first_that_comes_to chosen =
    match
      List.find_index
        (fun (case : Cases.cases_item) -> chosen case.comes_to)
        streams
    with
    | Some i -> i
    | None -> failwith "no stream comes to it"
  in
  let a_view =
    first_that_comes_to (function Cases.View _ -> true | _ -> false)
  and a_vocabulary =
    first_that_comes_to (function Cases.Vocabulary _ -> true | _ -> false)
  in
  let refused_stream ~why index change expected =
    refuses ~why "archivist/event-rule-cases.json"
      (tables (fun (t : Tables.t) ->
           {
             t with
             archivist_event_rule_cases =
               {
                 t.archivist_event_rule_cases with
                 cases = nth index change t.archivist_event_rule_cases.cases;
               };
           }))
      (Printf.sprintf "/cases/%d/%s" index expected)
  in
  let events_of i = (List.nth streams i).events in
  let set place value = nth 0 (update place (fun _ -> value)) in
  refused_stream ~why:"has a stream with an event no channel records" a_view
    (fun case ->
      { case with events = set [ "type" ] (`String "mark:shelved") case.events })
    "events/0/type: names no recorded event";
  refused_stream ~why:"has a stream whose event is numbered otherwise" a_view
    (fun case ->
      {
        case with
        events = set [ "metadata"; "sequenceNumber" ] (`Int 7) case.events;
      })
    "events/0: is not numbered 1";
  refused_stream ~why:"has events of two streams in a case" a_view
    (fun case -> { case with events = case.events @ events_of a_vocabulary })
    "events: are not of one stream";
  refused_stream ~why:"has a stream in two cases" (a_view + 1)
    (fun case -> { case with events = events_of a_view })
    "events: are of a stream that is another case's too";
  refused_stream ~why:"has two events of one id" (a_view + 1)
    (fun case -> { case with events = events_of a_view })
    "events/0/id: is another event's too";
  refused_stream ~why:"has a resource's stream come to a vocabulary" a_view
    (fun case ->
      { case with comes_to = (List.nth streams a_vocabulary).comes_to })
    "comesTo: is not what a resource's stream comes to";
  refused_stream ~why:"has a view that is none" a_view
    (fun case -> { case with comes_to = View { view = `Assoc [] } })
    "comesTo/view: is not as ResourceView has it: lacks resource";
  refuses ~why:"has a stream of a case by hand in one that Lean writes"
    "archivist/lean-event-rule-cases.json"
    (tables (fun (t : Tables.t) ->
         let lean = t.archivist_lean_event_rule_cases in
         {
           t with
           archivist_lean_event_rule_cases =
             {
               lean with
               cases =
                 nth 0
                   (fun (case :
                          Tables.Archivist_lean_event_rule_cases.cases_item) ->
                     { case with events = events_of a_view })
                   lean.cases;
             };
         }))
    "/cases/0/events: are of a stream that is another case's too";
  (* What is asked, which what the Archivist accepts is held to. *)
  let module Asks = Tables.Archivist_ask_cases in
  let asks = spec.tables.archivist_ask_cases.cases in
  let first_ask chosen =
    match List.find_index chosen asks with
    | Some i -> i
    | None -> failwith "no case asks it"
  in
  let is_recorded (case : Asks.cases_item) =
    match case.comes_to with
    | Recorded { recorded } -> recorded <> []
    | Refused _ -> false
  in
  let a_recorded = first_ask is_recorded
  and an_end =
    first_ask (fun case ->
        is_recorded case && case.asked.operation = "conversation:end-run")
  and a_refused =
    first_ask (fun case ->
        match case.comes_to with
        | Refused { refusal; _ } -> refusal = "run-not-found"
        | Recorded _ -> false)
  in
  let asking change =
    tables (fun (t : Tables.t) ->
        { t with archivist_ask_cases = change t.archivist_ask_cases })
  in
  let refused_asks ~why change expected =
    refuses ~why "archivist/ask-cases.json" (asking change) expected
  in
  let refused_ask ~why index change expected =
    refused_asks ~why
      (fun table -> { table with cases = nth index change table.cases })
      (Printf.sprintf "/cases/%d/%s" index expected)
  in
  let asked change (case : Asks.cases_item) =
    { case with asked = change case.asked }
  in
  let recorded change (case : Asks.cases_item) : Asks.cases_item =
    match case.comes_to with
    | Recorded { recorded } ->
        { case with comes_to = Recorded { recorded = nth 0 change recorded } }
    | Refused _ -> failwith "nothing is recorded"
  in
  let refused change (case : Asks.cases_item) : Asks.cases_item =
    match case.comes_to with
    | Refused { refusal; filled } ->
        { case with comes_to = change refusal filled }
    | Recorded _ -> failwith "it is not refused"
  in
  refused_asks
    ~why:"has a conversation's event among the resources that are there"
    (fun table ->
      { table with resources = table.resources @ (List.nth asks an_end).events })
    "/resources: has an event of no resource";
  refused_ask ~why:"asks about another conversation than its events are of"
    an_end
    (asked (fun its ->
         {
           its with
           payload =
             update [ "conversationId" ]
               (fun _ -> `String "another")
               its.payload;
         }))
    "events: are not of the conversation that is asked about";
  refused_ask ~why:"asks about one conversation in two cases" (a_recorded + 1)
    (fun _ -> List.nth asks a_recorded)
    "asked/payload: is about a conversation that is another case's too";
  refused_ask ~why:"asks what is no command about a conversation" a_recorded
    (asked (fun its -> { its with operation = "mark:archive" }))
    "asked/operation: is no command about a conversation";
  refused_ask ~why:"asks what the command's schema refuses" an_end
    (asked (fun its ->
         {
           its with
           payload = update [ "outcome" ] (fun _ -> `String "gone") its.payload;
         }))
    "asked/payload/outcome: is not as ConversationEndRunCommand has it: is \
     \"gone\", which is none of [\"failed\",\"stopped\"]";
  refused_ask ~why:"asks with who sent it in the command" an_end
    (asked (fun its ->
         match its.payload with
         | `Assoc members ->
             {
               its with
               payload = `Assoc (("_userId", `String its.user_id) :: members);
             }
         | _ -> its))
    "asked/payload: says who sent it, which the gateway does";
  refused_ask ~why:"records an event of somebody who did not ask" a_recorded
    (recorded (fun event ->
         { event with user_id = "did:web:kestrel-harbour.example:users:cara" }))
    "comesTo/recorded/0/userId: is not who asks";
  refused_ask ~why:"records what it was not asked with" a_recorded
    (recorded (fun event -> { event with instrument = None }))
    "comesTo/recorded/0/instrument: is not what it is asked with";
  refused_ask ~why:"records an event of another conversation" a_recorded
    (recorded (fun event ->
         {
           event with
           payload =
             update [ "conversationId" ]
               (fun _ -> `String "another")
               event.payload;
         }))
    "comesTo/recorded/0: is not of the conversation that is asked about";
  refused_ask ~why:"has a refusal that is another command's" a_refused
    (refused (fun _ filled -> Refused { refusal = "content-fixed"; filled }))
    ("comesTo/refusal: is no refusal of "
   ^ (List.nth asks a_refused).asked.operation);
  refused_ask ~why:"fills what a refusal has no place for" a_refused
    (refused (fun refusal filled ->
         Refused { refusal; filled = ("other", "x") :: filled }))
    "comesTo/filled: is not of [runId]";
  refused_asks ~why:"has no case of a refusal of a command"
    (fun table ->
      {
        table with
        cases =
          List.filter
            (fun (case : Asks.cases_item) ->
              match case.comes_to with
              | Refused { refusal; _ } -> refusal <> "call-not-found"
              | Recorded _ -> true)
            table.cases;
      })
    "/cases: none has conversation:return-tool refused as call-not-found";
  refuses
    ~why:"asks about a conversation of a case by hand in one that Lean writes"
    "archivist/lean-ask-cases.json"
    (tables (fun (t : Tables.t) ->
         let lean = t.archivist_lean_ask_cases in
         let its = (List.nth asks an_end).asked in
         {
           t with
           archivist_lean_ask_cases =
             {
               lean with
               cases =
                 nth 0
                   (fun (case : Tables.Archivist_lean_ask_cases.cases_item) ->
                     {
                       case with
                       events = [];
                       asked =
                         {
                           operation = its.operation;
                           user_id = its.user_id;
                           payload = its.payload;
                         };
                     })
                   lean.cases;
             };
         }))
    "/cases/0/asked/payload: is about a conversation that is another case's too";
  let looking change =
    tables (fun (t : Tables.t) ->
        {
          t with
          steward_look_cases =
            {
              t.steward_look_cases with
              cases = List.filter change t.steward_look_cases.cases;
            };
        })
  in
  refuses ~why:"has no look at a resource that never has a text"
    "steward/look-cases.json"
    (looking (fun (case : Tables.Steward_look_cases.cases_item) ->
         match case.resource with
         | Some resource -> resource.text_source <> "none"
         | None -> true))
    "/cases: the cases are of a textSource of [decode,derived], and the \
     registry's are [decode,derived,none]";
  refuses ~why:"has no look after a failure of one class"
    "steward/look-cases.json"
    (looking (fun (case : Tables.Steward_look_cases.cases_item) ->
         List.for_all
           (fun (event : Tables.Steward_look_cases.log_item) ->
             event.failure_class <> Some Withheld)
           case.log))
    "/cases: the cases have a last failure of the class \
     [deterministic,none,transient], and one is of \
     [deterministic,none,transient,withheld]";
  refuses ~why:"has no look by the rule that is nobody's"
    "steward/look-cases.json"
    (looking (fun (case : Tables.Steward_look_cases.cases_item) ->
         case.rule <> "archived-text"))
    "/cases: the looks are by [resource-text], and the rules are \
     [archived-text,resource-text]";
  let pausing change =
    tables (fun (t : Tables.t) ->
        {
          t with
          steward_pause_cases =
            {
              t.steward_pause_cases with
              cases = change t.steward_pause_cases.cases;
            };
        })
  in
  refuses ~why:"does not say of a rule how much it asks for"
    "steward/pause-cases.json"
    (pausing
       (nth 0 (fun (case : Tables.Steward_pause_cases.cases_item) ->
            { case with rules = List.tl case.rules })))
    "/cases/0/rules: says how much [archived-text] ask for, and the rules are \
     [archived-text,resource-text]";
  refuses ~why:"has no case in which a rule pauses and waits for its own job"
    "steward/pause-cases.json"
    (pausing
       (List.filter (fun (case : Tables.Steward_pause_cases.cases_item) ->
            not
              (List.exists
                 (fun (rule : Tables.Steward_pause_cases.rules_item) ->
                   rule.rule = "archived-text" && rule.asks_for = Nothing)
                 case.rules))))
    "/cases: archived-text asks for nothing in none";
  refuses ~why:"has the dispatcher refuse an operation it does not answer"
    "dispatcher/messages.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           dispatcher_messages =
             {
               t.dispatcher_messages with
               refusals =
                 nth 0
                   (fun (r : Tables.Dispatcher_messages.refusals_item) ->
                     { r with operations = [ "browse:resource-requested" ] })
                   t.dispatcher_messages.refusals;
             };
         }))
    "/refusals/0/operations/0: browse:resource-requested is no operation the \
     registry says the dispatcher answers";
  refuses ~why:"has the Archivist refuse an operation it does not answer"
    "archivist/messages.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           archivist_messages =
             {
               t.archivist_messages with
               refusals =
                 nth 0
                   (fun (r : Tables.Archivist_messages.refusals_item) ->
                     {
                       r with
                       operations = nth 0 (fun _ -> "job:create") r.operations;
                     })
                   t.archivist_messages.refusals;
             };
         }))
    "/refusals/0/operations/0: job:create is no operation the registry says \
     the Archivist answers";
  refuses ~why:"has a relationship of the graph go to no kind of node"
    "graph/schema.json"
    (graph (fun g ->
         {
           g with
           relationships =
             {
               g.relationships with
               tagged_as = { g.relationships.tagged_as with to_ = "tag" };
             };
         }))
    "/relationships/taggedAs/to: tag is no kind of node under /nodes";
  refuses ~why:"makes the graph's stub of no kind of node" "graph/schema.json"
    (graph (fun g -> { g with stub = { g.stub with node = "link" } }))
    "/stub/node: link is no kind of node under /nodes";
  refuses ~why:"gives a node of the graph a row the codec does not store"
    "graph/schema.json"
    (graph (fun g ->
         {
           g with
           nodes =
             {
               g.nodes with
               annotation =
                 { g.nodes.annotation with row = Some "annotationRead" };
             };
         }))
    "/nodes/annotation/row: annotationRead is no part of \
     graph/codec-cases.json that stores a row";
  refuses ~why:"keys a node of the graph by a property its row may lack"
    "graph/schema.json"
    (graph (fun g ->
         {
           g with
           nodes =
             {
               g.nodes with
               resource = { g.nodes.resource with key = "storageUri" };
             };
         }))
    "/nodes/resource/key: storageUri is no property resourceStored's row \
     requires";
  refuses ~why:"finds a node of the graph by a property its row lacks"
    "graph/schema.json"
    (graph (fun g ->
         {
           g with
           nodes =
             {
               g.nodes with
               annotation =
                 {
                   g.nodes.annotation with
                   lookups =
                     nth 0 (fun _ -> "resource") g.nodes.annotation.lookups;
                 };
             };
         }))
    "/nodes/annotation/lookups/0: resource is no property of \
     annotationStored's row";
  refuses ~why:"finds a node without a row by more than its key"
    "graph/schema.json"
    (graph (fun g ->
         {
           g with
           nodes =
             {
               g.nodes with
               entity_type = { g.nodes.entity_type with lookups = [ "label" ] };
             };
         }))
    "/nodes/entityType/lookups: a node without a row holds its key alone, and \
     is found by nothing else";
  refuses ~why:"marks the graph's stub by a property of its row"
    "graph/schema.json"
    (graph (fun g -> { g with stub = { g.stub with marker = "archived" } }))
    "/stub/marker: archived is a property of resourceStored's row";
  refuses ~why:"has the Archivist answer an error of a route it lacks"
    "archivist/messages.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           archivist_messages =
             {
               t.archivist_messages with
               http =
                 nth 0
                   (fun (h : Tables.Archivist_messages.http_item) ->
                     { h with method_ = Put })
                   t.archivist_messages.http;
             };
         }))
    "/http/0/route: PUT /events is no operation of the Archivist's API";
  refuses ~why:"has the worker log a message every service logs"
    "worker/messages.json"
    (worker_messages (fun w ->
         {
           w with
           logged =
             nth 0
               (fun (l : Tables.Worker_messages.smelter_messages_logged_item) ->
                 { l with message = "Knowledge base confirmed" })
               w.logged;
         }))
    "/logged/0/message: \"Knowledge base confirmed\" is \
     service-telemetry/messages.json's, which every service it names logs from \
     there";
  refuses ~why:"has the worker carry a fact by a name the logger writes"
    "worker/messages.json"
    (worker_messages (fun w ->
         {
           w with
           logged =
             nth 0
               (fun (l : Tables.Worker_messages.smelter_messages_logged_item) ->
                 { l with carries = [ "requestId" ] })
               w.logged;
         }))
    "/logged/0/carries/0: requestId is a name the logger writes itself \
     (service-telemetry/log-lines.json)";
  refuses ~why:"has every service log a fact by a name the logger writes"
    "service-telemetry/messages.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           service_telemetry_messages =
             {
               t.service_telemetry_messages with
               logged =
                 nth 0
                   (fun (l :
                          Tables.Service_telemetry_messages
                          .smelter_messages_logged_item) ->
                     { l with fields = [ ("trace_id", "{trace}") ] })
                   t.service_telemetry_messages.logged;
             };
         }))
    "/logged/0/fields/trace_id: trace_id is a name the logger writes itself \
     (service-telemetry/log-lines.json)";
  refuses ~why:"has the Smelter apply a channel the registry lacks"
    "smelter/applied.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           smelter_applied =
             {
               t.smelter_applied with
               events = nth 0 (fun _ -> "yield:forged") t.smelter_applied.events;
             };
         }))
    "/events/0: yield:forged is no channel bus/registry.json declares";
  refuses ~why:"has the Weaver fold a channel the registry lacks"
    "weaver/folded.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           weaver_folded =
             {
               t.weaver_folded with
               events = nth 0 (fun _ -> "yield:forged") t.weaver_folded.events;
             };
         }))
    "/events/0: yield:forged is no channel bus/registry.json declares";
  refuses ~why:"has the Librarian follow a channel the registry lacks"
    "librarian/followed.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           librarian_followed =
             {
               t.librarian_followed with
               signals =
                 nth 0 (fun _ -> "weave:forged") t.librarian_followed.signals;
             };
         }))
    "/signals/0: weave:forged is no channel bus/registry.json declares";
  refuses ~why:"has the Smelter apply an event that is not recorded"
    "smelter/applied.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           smelter_applied =
             {
               t.smelter_applied with
               events =
                 nth 0 (fun _ -> "smelt:settled") t.smelter_applied.events;
             };
         }))
    "/events/0: smelt:settled is no recorded event: bus/registry.json's \
     channel carries no stored event";
  refuses ~why:"has the Weaver fold an event that is not recorded"
    "weaver/folded.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           weaver_folded =
             {
               t.weaver_folded with
               events = nth 0 (fun _ -> "weave:applied") t.weaver_folded.events;
             };
         }))
    "/events/0: weave:applied is no recorded event: bus/registry.json's \
     channel carries no stored event";
  refuses ~why:"gives a Weaver an event whose payload is not its channel's"
    "weaver/fold-cases.json"
    (given_to_a_weaver (named "payload" (members (without "generator"))))
    "/cases/0/history/0/payload: is not as ResourceCreatedPayload has it: \
     lacks generator";
  refuses ~why:"gives a Weaver an event no record holds"
    "weaver/fold-cases.json"
    (given_to_a_weaver (named "type" (fun _ -> `String "weave:applied")))
    "/cases/0/history/0/type: names no recorded event";
  refuses ~why:"has the Librarian follow a recorded event"
    "librarian/followed.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           librarian_followed =
             {
               t.librarian_followed with
               signals =
                 nth 0 (fun _ -> "mark:added") t.librarian_followed.signals;
             };
         }))
    "/signals/0: mark:added is a recorded event, and a Librarian follows none";
  refuses ~why:"states an answer format for no motivation"
    "worker/answer-formats.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           worker_answer_formats =
             {
               t.worker_answer_formats with
               formats =
                 nth 5
                   (fun (f : Tables.Worker_answer_formats.formats_item) ->
                     { f with name = "counting" })
                   t.worker_answer_formats.formats;
             };
         }))
    "/formats: the formats are \
     [assessing,commenting,counting,highlighting,linking,tagging], and \
     MarkJobParams' motivations and the count are \
     [assessing,commenting,count,highlighting,linking,tagging]";
  refuses ~why:"has a highlighting prompt ask for comments"
    "worker/prompt-cases.json"
    (mark_prompt 0 (fun p -> { p with asks = "commenting" }))
    "/cases/0/asks: a highlighting job's prompt asks for commenting";
  refuses ~why:"has a prompt ask for a format the table lacks"
    "worker/prompt-cases.json"
    (mark_prompt 0 (fun p -> { p with asks = "quoting" }))
    "/cases/0/asks: quoting is no row of worker/answer-formats.json";
  refuses ~why:"has a prompt that does not carry its piece"
    "worker/prompt-cases.json"
    (mark_prompt 0 (fun p -> { p with piece = "A piece no prompt carries." }))
    "/cases/0/piece: the prompt does not carry its piece";
  refuses ~why:"names two prompts alike" "worker/prompt-cases.json"
    (mark_prompt 1 (fun p -> { p with name = "highlighting" }))
    "/cases/0/name: highlighting names another case too";
  refuses ~why:"hands a highlighting job a tag schema"
    "worker/prompt-cases.json"
    (mark_prompt 0 (fun p -> { p with schema = Some (`Assoc []) }))
    "/cases/0/schema: a highlighting job is handed no tag schema";
  refuses ~why:"hands a tagging job no tag schema" "worker/prompt-cases.json"
    (mark_prompt 16 (fun p -> { p with schema = None }))
    "/cases/16: a tagging job is handed the tag schema its schemaId names, and \
     this one is not";
  refuses ~why:"has a linking prompt about a type its job lacks"
    "worker/prompt-cases.json"
    (mark_prompt 11 (fun p -> { p with about = Some "Planet" }))
    "/cases/11/about: Planet is none of the job's entityTypes";
  refuses ~why:"has a highlighting prompt about an entity type"
    "worker/prompt-cases.json"
    (mark_prompt 0 (fun p -> { p with about = Some "Person" }))
    "/cases/0/about: a highlighting prompt is about no entity type or category";
  let generation_choices change =
    tables (fun (t : Tables.t) ->
        {
          t with
          worker_generation_choices = change t.worker_generation_choices;
        })
  in
  refuses ~why:"offers a task no prompt case asks for"
    "worker/generation-choices.json"
    (generation_choices (fun (c : Tables.Worker_generation_choices.t) ->
         {
           c with
           tasks =
             c.tasks @ [ { value = "poem"; label = "Poem"; asks = "A poem." } ];
         }))
    "/tasks/3/value: no yield case of worker/prompt-cases.json has poem as its \
     task, so nothing says what a model is asked for it";
  refuses ~why:"offers a structure twice" "worker/generation-choices.json"
    (generation_choices (fun c ->
         { c with structures = c.structures @ [ List.hd c.structures ] }))
    "/structures/0/value: prose is listed twice";
  refuses ~why:"gives a job that states no task one that is not listed"
    "worker/generation-choices.json"
    (generation_choices (fun c -> { c with unset_task = "poem" }))
    "/unsetTask: poem is none of the tasks";
  let generation_request = "components/schemas/GenerationJobRequest.json" in
  refuses ~why:"has a generation's request leave out a task it can be asked for"
    generation_request
    (schema generation_request
       (property "task" (fun p ->
            { p with examples = Some [ `String "resource"; `String "answer" ] })))
    "/properties/task/examples: the examples are [resource,answer], and \
     worker/generation-choices.json lists [resource,answer,summary]";
  refuses ~why:"has a generation's request misname the task unset is"
    generation_request
    (schema generation_request
       (property "task" (fun p ->
            { p with description = Some "Unset ⇒ 'answer'." })))
    "/properties/task/description: does not say: Unset ⇒ 'resource'";
  refuses ~why:"states a score element that is not its schema's"
    "librarian/answer-formats.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           librarian_answer_formats =
             {
               t.librarian_answer_formats with
               formats =
                 nth 0
                   (fun (f : Tables.Librarian_answer_formats.formats_item) ->
                     {
                       f with
                       element =
                         keywords
                           (property "score" (fun score ->
                                { score with type_ = Some [ String ] }))
                           f.element;
                     })
                   t.librarian_answer_formats.formats;
             };
         }))
    "/formats/0/element: is not librarian/elements/LibrarianPromptScore.json \
     without its $schema and $id";
  refuses ~why:"states no format for a prompt asked for elements"
    "librarian/answer-formats.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           librarian_answer_formats =
             {
               t.librarian_answer_formats with
               formats =
                 List.filteri
                   (fun i _ -> i = 0)
                   t.librarian_answer_formats.formats;
             };
         }))
    "/formats: the formats are [score], and librarian/prompt-cases.json's \
     elements names [reference-suggestions,score]";
  refuses ~why:"has a JobType the worker's words name no job by"
    "worker/messages.json"
    (schema "components/schemas/JobType.json" (fun s ->
         {
           s with
           enum =
             some "enum"
               (fun types -> types @ [ Schema.String_literal "gather" ])
               s.enum;
         }))
    "/job: it names jobs of [mark,yield], and JobType is [gather,mark,yield]";
  refuses ~why:"shares a boot refusal no service states" "worker/messages.json"
    (worker_messages (fun w ->
         {
           w with
           boot =
             nth 0
               (function
                 | Tables.Worker_messages.Shared_boot_refusal b ->
                     Tables.Worker_messages.Shared_boot_refusal
                       { b with boot_refusal = "unheard-of" }
                 | Own_boot_refusal _ ->
                     failwith "the first boot refusal is the worker's own")
               w.boot;
         }))
    "/boot/0/bootRefusal: unheard-of is no refusal of \
     service-environment/boot-refusals.json";
  refuses ~why:"has the Worker word a boot refusal every service shares"
    "worker/messages.json"
    (worker_messages (fun w ->
         {
           w with
           boot =
             nth 3
               (function
                 | Tables.Worker_messages.Shared_boot_refusal
                     { name; situation; _ } ->
                     Tables.Worker_messages.Own_boot_refusal
                       {
                         name;
                         situation;
                         refusal = "{path} is no WorkerConfig";
                       }
                 | Own_boot_refusal _ ->
                     failwith "the fourth boot refusal is the worker's own")
               w.boot;
         }))
    "/boot/3/refusal: words invalid, which \
     service-environment/boot-refusals.json states: its row there is named by \
     bootRefusal";
  refuses ~why:"has a Librarian share a boot refusal no service states"
    "librarian/messages.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           librarian_messages =
             {
               t.librarian_messages with
               boot =
                 nth 0
                   (function
                     | Tables.Librarian_messages.Shared_boot_refusal b ->
                         Tables.Librarian_messages.Shared_boot_refusal
                           { b with boot_refusal = "unheard-of" }
                     | Own_boot_refusal _ ->
                         failwith
                           "the first boot refusal is the Librarian's own")
                   t.librarian_messages.boot;
             };
         }))
    "/boot/0/bootRefusal: unheard-of is no refusal of \
     service-environment/boot-refusals.json";
  refuses ~why:"has the Weaver share a boot refusal no service states"
    "weaver/messages.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           weaver_messages =
             {
               t.weaver_messages with
               boot =
                 nth 0
                   (function
                     | Tables.Weaver_messages.Shared_boot_refusal b ->
                         Tables.Weaver_messages.Shared_boot_refusal
                           { b with boot_refusal = "unheard-of" }
                     | Own_boot_refusal _ ->
                         failwith "the first boot refusal is the Weaver's own")
                   t.weaver_messages.boot;
             };
         }))
    "/boot/0/bootRefusal: unheard-of is no refusal of \
     service-environment/boot-refusals.json";
  refuses ~why:"does not say whether an inference provider takes a key"
    "inference/provider-keys.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           inference_provider_keys =
             {
               t.inference_provider_keys with
               providers =
                 List.remove_assoc Tables.Inference_provider_keys.Vllm
                   t.inference_provider_keys.providers;
             };
         }))
    "/providers: the providers are \
     [anthropic,google,llamacpp,ollama,openai,together], and \
     InferenceProvider's are \
     [anthropic,google,llamacpp,ollama,openai,together,vllm]";
  refuses ~why:"calls two inference providers one name"
    "inference/provider-keys.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           inference_provider_keys =
             {
               t.inference_provider_keys with
               providers =
                 List.map
                   (fun (name, provider) ->
                     if name = Tables.Inference_provider_keys.Ollama then
                       ( name,
                         {
                           provider with
                           Tables.Inference_provider_keys.called = "Anthropic";
                         } )
                     else (name, provider))
                   t.inference_provider_keys.providers;
             };
         }))
    "/providers/ollama/called: Anthropic is what anthropic is called";
  let driver_cases change =
    tables (fun (t : Tables.t) ->
        { t with inference_driver_cases = change t.inference_driver_cases })
  in
  refuses ~why:"tells of a provider that is not always given a key"
    "inference/driver-cases.json"
    (driver_cases (fun t ->
         let google =
           List.assoc Tables.Inference_driver_cases.Google t.providers
         in
         { t with providers = t.providers @ [ (Ollama, google) ] }))
    "/providers/ollama: ollama is no provider inference/provider-keys.json \
     says always takes a key";
  refuses ~why:"tells of a model of a provider it does not"
    "inference/driver-cases.json"
    (driver_cases (fun t ->
         {
           t with
           Tables.Inference_driver_cases.models =
             List.map
               (fun (name, (facts : Tables.Inference_driver_cases.models_value))
                  ->
                 if name = "gpt-plain" then
                   (name, { facts with provider = Anthropic })
                 else (name, facts))
               t.Tables.Inference_driver_cases.models;
         }))
    "/models/gpt-plain/provider: anthropic is none of this table's providers";
  refuses ~why:"asks a model it does not tell of" "inference/driver-cases.json"
    (driver_cases (fun t ->
         {
           t with
           Tables.Inference_driver_cases.requests =
             nth 0
               (fun (r : Tables.Inference_driver_cases.requests_item) ->
                 { r with model = "gemini-unheard-of" })
               t.Tables.Inference_driver_cases.requests;
         }))
    "/requests/0/model: gemini-unheard-of is none of this table's models";
  refuses ~why:"names two of a list's cases one name"
    "inference/driver-cases.json"
    (driver_cases (fun t ->
         {
           t with
           Tables.Inference_driver_cases.unmade =
             t.Tables.Inference_driver_cases.unmade
             @ t.Tables.Inference_driver_cases.unmade;
         }))
    "/unmade/0/name: google-no-such-level names another case too";
  refuses ~why:"says nothing of what came of an answer"
    "inference/driver-cases.json"
    (driver_cases (fun t ->
         {
           t with
           Tables.Inference_driver_cases.answers =
             nth 0
               (fun (a : Tables.Inference_driver_cases.answers_item) ->
                 { a with text = None })
               t.Tables.Inference_driver_cases.answers;
         }))
    "/answers/0: what came of it is stated by [], and not by one of \
     [text,elements,failure]";
  refuses ~why:"has no case of a provider it tells of"
    "inference/driver-cases.json"
    (driver_cases (fun t ->
         {
           t with
           Tables.Inference_driver_cases.limits =
             List.filter
               (fun (l : Tables.Inference_driver_cases.limits_item) ->
                 not (String.starts_with ~prefix:"openai" l.name))
               t.Tables.Inference_driver_cases.limits;
         }))
    "/limits: it has no case of the provider openai";
  refuses ~why:"says twice what came of an answer" "inference/driver-cases.json"
    (driver_cases (fun t ->
         {
           t with
           Tables.Inference_driver_cases.answers =
             nth 0
               (fun (a : Tables.Inference_driver_cases.answers_item) ->
                 { a with elements = Some [] })
               t.Tables.Inference_driver_cases.answers;
         }))
    "/answers/0: what came of it is stated by [text,elements], and not by one \
     of [text,elements,failure]";
  refuses ~why:"learns limits of an answer with two bodies"
    "inference/driver-cases.json"
    (driver_cases (fun t ->
         {
           t with
           Tables.Inference_driver_cases.limits =
             nth 0
               (fun (l : Tables.Inference_driver_cases.limits_item) ->
                 { l with answer_text = Some "<html>" })
               t.Tables.Inference_driver_cases.limits;
         }))
    "/limits/0: an answer has a status and one body, and this has \
     [answer,answerText]";
  refuses ~why:"answers with no body" "inference/driver-cases.json"
    (driver_cases (fun t ->
         {
           t with
           Tables.Inference_driver_cases.answers =
             nth 0
               (fun (a : Tables.Inference_driver_cases.answers_item) ->
                 { a with answer = None })
               t.Tables.Inference_driver_cases.answers;
         }))
    "/answers/0: an answer has a status and one body, and this has []";
  refuses ~why:"posts a body nowhere" "inference/driver-cases.json"
    (driver_cases (fun t ->
         {
           t with
           Tables.Inference_driver_cases.requests =
             nth 0
               (fun (r : Tables.Inference_driver_cases.requests_item) ->
                 { r with path = None })
               t.Tables.Inference_driver_cases.requests;
         }))
    "/requests/0: a path and a body are of one request";
  refuses ~why:"fails a driver in words worker/messages.json does not have"
    "inference/driver-cases.json"
    (driver_cases (fun t ->
         {
           t with
           Tables.Inference_driver_cases.unmade =
             nth 0
               (fun (u : Tables.Inference_driver_cases.unmade_item) ->
                 { u with failure = { u.failure with row = "unheard-of" } })
               t.Tables.Inference_driver_cases.unmade;
         }))
    "/unmade/0/failure/row: unheard-of is no row of worker/messages.json that \
     a case here fails in";
  refuses ~why:"fails a driver as none of its failures"
    "inference/driver-cases.json"
    (driver_cases (fun t ->
         {
           t with
           Tables.Inference_driver_cases.unmade =
             nth 0
               (fun (u : Tables.Inference_driver_cases.unmade_item) ->
                 {
                   u with
                   failure = { u.failure with raises = Some "UnheardOfError" };
                 })
               t.Tables.Inference_driver_cases.unmade;
         }))
    "/unmade/0/failure/raises: UnheardOfError is no failure \
     worker/failure-class-cases.json names";
  refuses ~why:"logs what worker/messages.json does not"
    "inference/driver-cases.json"
    (driver_cases (fun t ->
         {
           t with
           Tables.Inference_driver_cases.answers =
             nth 0
               (fun (a : Tables.Inference_driver_cases.answers_item) ->
                 { a with logged = [ "unheard-of" ] })
               t.Tables.Inference_driver_cases.answers;
         }))
    "/answers/0/logged/0: unheard-of is no row worker/messages.json logs";
  refuses ~why:"parts three askings by one wait" "inference/driver-cases.json"
    (driver_cases (fun t ->
         {
           t with
           Tables.Inference_driver_cases.askings =
             nth 0
               (fun (a : Tables.Inference_driver_cases.askings_item) ->
                 { a with least_waits_ms = [ 375 ] })
               t.Tables.Inference_driver_cases.askings;
         }))
    "/askings/0/leastWaitsMs: 3 askings are parted by 1 waits";
  refuses ~why:"asks a provider it does not tell of again"
    "inference/driver-cases.json"
    (driver_cases (fun t ->
         {
           t with
           Tables.Inference_driver_cases.askings =
             nth 0
               (fun (a : Tables.Inference_driver_cases.askings_item) ->
                 { a with provider = Some Ollama })
               t.Tables.Inference_driver_cases.askings;
         }))
    "/askings/0/provider: ollama is none of this table's providers";
  refuses ~why:"states a date and not which" "inference/driver-cases.json"
    (driver_cases (fun t ->
         {
           t with
           Tables.Inference_driver_cases.askings =
             nth 0
               (fun (a : Tables.Inference_driver_cases.askings_item) ->
                 {
                   a with
                   answers =
                     nth 1
                       (fun (r :
                              Tables.Inference_driver_cases.item_answers_item)
                          ->
                         { r with headers = Some [ ("retry-after", "{date}") ] })
                       a.answers;
                 })
               t.Tables.Inference_driver_cases.askings;
         }))
    "/askings/0/answers/1: a header is a `{date}` where there is a dateIn, and \
     nowhere else";
  refuses ~why:"has a driver wait no longer than less than its least"
    "inference/driver-cases.json"
    (driver_cases (fun t ->
         {
           t with
           Tables.Inference_driver_cases.askings =
             nth 0
               (fun (a : Tables.Inference_driver_cases.askings_item) ->
                 { a with most_waits_ms = Some [ 375; 749 ] })
               t.Tables.Inference_driver_cases.askings;
         }))
    "/askings/0/mostWaitsMs: each is the most of a wait `leastWaitsMs` has, \
     and no less than it";
  refuses ~why:"counts a failure nothing states" "inference/driver-cases.json"
    (driver_cases (fun t ->
         {
           t with
           Tables.Inference_driver_cases.counted =
             nth 0
               (fun (c : Tables.Inference_driver_cases.counted_item) ->
                 { c with fails = Some "unheard-of" })
               t.Tables.Inference_driver_cases.counted;
         }))
    "/counted/0/fails: unheard-of is no error of worker/messages.json";
  refuses ~why:"counts what cannot be read for a reason nothing states"
    "inference/driver-cases.json"
    (driver_cases (fun t ->
         {
           t with
           Tables.Inference_driver_cases.counted =
             nth 0
               (fun (c : Tables.Inference_driver_cases.counted_item) ->
                 {
                   c with
                   fails = Some "unreadable";
                   detail = Some "unheard-of";
                 })
               t.Tables.Inference_driver_cases.counted;
         }))
    "/counted/0/detail: unheard-of is no detail of worker/messages.json";
  refuses ~why:"counts what cannot be read and not why"
    "inference/driver-cases.json"
    (driver_cases (fun t ->
         {
           t with
           Tables.Inference_driver_cases.counted =
             nth 0
               (fun (c : Tables.Inference_driver_cases.counted_item) ->
                 { c with fails = Some "unreadable" })
               t.Tables.Inference_driver_cases.counted;
         }))
    "/counted/0: a generation has a detail where it is `unreadable`, and \
     nowhere else";
  refuses ~why:"counts by an outcome telemetry does not"
    "inference/driver-cases.json"
    (driver_cases (fun t ->
         {
           t with
           Tables.Inference_driver_cases.counted =
             nth 0
               (fun (c : Tables.Inference_driver_cases.counted_item) ->
                 { c with outcome = Some "unheard-of" })
               t.Tables.Inference_driver_cases.counted;
         }))
    "/counted/0/outcome: unheard-of is no outcome \
     service-telemetry/telemetry.json counts";
  refuses ~why:"leaves uncounted what is read" "inference/driver-cases.json"
    (driver_cases (fun t ->
         {
           t with
           Tables.Inference_driver_cases.counted =
             nth 0
               (fun (c : Tables.Inference_driver_cases.counted_item) ->
                 { c with outcome = None })
               t.Tables.Inference_driver_cases.counted;
         }))
    "/counted/0: a generation whose answer is read is counted";
  refuses ~why:"gives a request up in words worker/messages.json does not have"
    "inference/driver-cases.json"
    (driver_cases (fun t ->
         {
           t with
           Tables.Inference_driver_cases.askings =
             nth 0
               (fun (a : Tables.Inference_driver_cases.askings_item) ->
                 { a with fails = Some "unheard-of" })
               t.Tables.Inference_driver_cases.askings;
         }))
    "/askings/0/fails: unheard-of is no error of worker/messages.json";
  refuses ~why:"states how a provider EmbeddingConfig lacks is asked"
    "embedding/requests.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           embedding_requests =
             {
               t.embedding_requests with
               providers =
                 t.embedding_requests.providers
                 @ [
                     ( "cohere",
                       ({ texts_per_request = 96; at_once = 1 }
                         : Tables.Embedding_requests.providers_value) );
                   ];
             };
         }))
    "/providers: the providers are [cohere,ollama,voyage], and \
     EmbeddingConfig's are [ollama,voyage]";
  refuses
    ~why:"words the dispatcher's entity-type refusal unlike the Archivist's"
    "archivist/messages.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           dispatcher_messages =
             {
               t.dispatcher_messages with
               refusals =
                 nth 1
                   (fun (r : Tables.Dispatcher_messages.refusals_item) ->
                     { r with message = "Unknown entity type: {types}" })
                   t.dispatcher_messages.refusals;
             };
         }))
    "/refusals: the Archivist refuses an entity type not registered in \
     \"Entity type not registered: {types}\", and the dispatcher in \"Unknown \
     entity type: {types}\"";
  refuses ~why:"selects a job by a status it does not state"
    "components/schemas/JobPending.json"
    (schema "components/schemas/JobPending.json"
       (property "status" (fun s ->
            { s with enum = Some [ String_literal "running" ] })))
    "/properties/status: Job selects \
     https://xynolog.org/protocol/JobPending.json by status pending, whose \
     status is [running]";
  refuses ~why:"selects the end of an attempt by an outcome it does not state"
    "components/schemas/FailedJobSettleCommand.json"
    (schema "components/schemas/FailedJobSettleCommand.json"
       (property "outcome" (fun o ->
            { o with enum = Some [ String_literal "released" ] })))
    "/properties/outcome: JobSettleCommand selects \
     https://xynolog.org/protocol/FailedJobSettleCommand.json by outcome \
     failed, whose outcome is [released]";
  refuses ~why:"has the dispatcher's document default a field"
    "dispatcher/DispatcherConfig.json"
    (schema "dispatcher/DispatcherConfig.json"
       (property "port" (fun p -> { p with default = Some (Int_literal 8080) })))
    "/properties/port/default: DispatcherConfig defaults port";
  refuses ~why:"has a worker's document leave a field optional"
    "worker/WorkerConfig.json"
    (schema "worker/WorkerConfig.json" (fun s ->
         {
           s with
           required = some "required" (List.filter (( <> ) "port")) s.required;
         }))
    "/properties/port: WorkerConfig leaves port optional";
  refuses ~why:"has one kind of engine leave a field optional"
    "worker/WorkerModelEngineConfig.json"
    (schema "worker/WorkerModelEngineConfig.json" (fun s ->
         {
           s with
           required =
             some "required" (List.filter (( <> ) "baseUrl")) s.required;
         }))
    "/properties/baseUrl: WorkerConfig leaves \
     knowledgeBases[].engines[].baseUrl optional";
  refuses ~why:"keeps a schema of what the Archivist keeps elsewhere"
    "archivist/ProfilesProjection.json"
    (fun (spec : Spec.t) ->
      {
        spec with
        schemas =
          List.map
            (fun (file, schema) ->
              ( (if file = "components/schemas/ProfilesProjection.json" then
                   "principals/ProfilesProjection.json"
                 else file),
                schema ))
            spec.schemas;
      })
    "/: ProfilesProjection has no schema in specs/src/archivist or \
     specs/src/components/schemas";
  refuses ~why:"has ArchivistConfig default a field"
    "archivist/ArchivistConfig.json"
    (schema "archivist/ArchivistConfig.json"
       (property "port" (fun p -> { p with default = Some (Int_literal 9000) })))
    "/properties/port/default: ArchivistConfig defaults port";
  refuses ~why:"has ArchivistConfig leave a field optional"
    "archivist/ArchivistConfig.json"
    (schema "archivist/ArchivistConfig.json" (fun s ->
         {
           s with
           required = some "required" (List.filter (( <> ) "root")) s.required;
         }))
    "/properties/root: ArchivistConfig leaves root optional";
  refuses ~why:"gives the Archivist no yield engine"
    "components/schemas/ArchivistEngines.json"
    (schema "components/schemas/ArchivistEngines.json"
       (property "jobs" (properties (List.remove_assoc "yield"))))
    "/properties/jobs: the engines' job types are [mark], JobType is \
     [mark,yield]";
  refuses ~why:"gives the Archivist no engine for a resource"
    "components/schemas/ArchivistEngines.json"
    (schema "components/schemas/ArchivistEngines.json"
       (property "jobs"
          (property "yield" (properties (List.remove_assoc "resource")))))
    "/properties/jobs/properties/yield: the engines' yields are [], and a \
     model makes [resource]";
  refuses ~why:"gives the Archivist no tagging engine"
    "components/schemas/ArchivistEngines.json"
    (schema "components/schemas/ArchivistEngines.json"
       (property "jobs"
          (property "mark" (properties (List.remove_assoc "tagging")))))
    "/properties/jobs/properties/mark: the engines' mark motivations are \
     [highlighting,commenting,assessing,linking], Motivation is \
     [assessing,commenting,highlighting,linking,tagging]";
  refuses ~why:"names a kind with no schema" "identifiers/kinds.json"
    (identifier_kind 2 (fun k -> { k with schema = "TaskId" }))
    "/kinds/2/schema: TaskId has no schema: components/schemas/TaskId.json";
  refuses ~why:"gives a kind's schema more than its rule"
    "components/schemas/ResourceId.json"
    (schema "components/schemas/ResourceId.json" (fun s ->
         { s with min_length = Some 1 }))
    "/: ResourceId must be exactly a string with a pattern and a description; \
     it has [$id,$schema,description,minLength,pattern,type]";
  refuses ~why:"has a kind accept what its pattern does not"
    "identifiers/kinds.json"
    (identifier_kind 0 (fun k ->
         {
           k with
           accepts =
             k.accepts
             @ [
                 ({ id = "a b"; why = "a break" }
                   : Tables.Identifiers_kinds.accepts_item);
               ];
         }))
    "/kinds/0/accepts/4/id: ResourceId accepts \"a b\" (a break), and its \
     pattern ^[A-Za-z0-9_-]{1,128}$ does not";
  refuses ~why:"has a kind refuse what its pattern accepts"
    "identifiers/kinds.json"
    (identifier_kind 0 (fun k ->
         {
           k with
           refuses =
             k.refuses
             @ [
                 ({ id = "abc"; why = "a break" }
                   : Tables.Identifiers_kinds.accepts_item);
               ];
         }))
    "/kinds/0/refuses/14/id: ResourceId refuses \"abc\" (a break), and its \
     pattern ^[A-Za-z0-9_-]{1,128}$ accepts it";
  refuses ~why:"has a kind accept a DID with a no-break space"
    "identifiers/kinds.json"
    (identifier_kind 3 (fun k ->
         {
           k with
           accepts =
             k.accepts
             @ [
                 ({ id = "did:web:x:a\u{00A0}b"; why = "a break" }
                   : Tables.Identifiers_kinds.accepts_item);
               ];
         }))
    "/kinds/3/accepts/4/id: UserId accepts \"did:web:x:a b\" (a break), and \
     its pattern ^did:\\S+$ does not";
  refuses ~why:"names a property for two kinds" "identifiers/kinds.json"
    (identifier_kind 2 (fun k ->
         { k with properties = k.properties @ [ "resourceId" ] }))
    "/kinds/2/properties/1: resourceId is named for two kinds: ResourceId and \
     JobId";
  refuses ~why:"has a property among others that is named for a kind"
    "identifiers/kinds.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           identifiers_kinds =
             {
               t.identifiers_kinds with
               others =
                 t.identifiers_kinds.others
                 @ [
                     ({ property = "resourceId"; docs = "a break" }
                       : Tables.Identifiers_kinds.others_item);
                   ];
             };
         }))
    "/others/14/property: resourceId is among `others` and is named for \
     ResourceId";
  refuses ~why:"has a resource's id refer to an annotation's"
    "components/schemas/BeckonFocusEvent.json"
    (schema "components/schemas/BeckonFocusEvent.json"
       (property "resourceId" (retarget (id "AnnotationId.json"))))
    "/properties/resourceId: resourceId must refer to ResourceId, and refers \
     to AnnotationId";
  refuses ~why:"has a property named like an id that is classified nowhere"
    "components/schemas/BeckonFocusEvent.json"
    (schema "components/schemas/BeckonFocusEvent.json"
       (properties (fun m -> m @ [ ("widgetId", string_schema) ])))
    "/properties/widgetId: widgetId is named like an id and is classified \
     nowhere: name it for a kind, or among `others`, in \
     specs/src/identifiers/kinds.json";
  refuses ~why:"has a property among others refer to a kind"
    "components/schemas/SessionJoinedEvent.json"
    (schema "components/schemas/SessionJoinedEvent.json"
       (properties
          (named "connectionId" (fun _ ->
               Schema.Schema
                 {
                   Schema.empty with
                   ref_ =
                     Some
                       {
                         Decode.target = id "ResourceId.json";
                         file = "components/schemas/SessionJoinedEvent.json";
                         pointer = "/properties/connectionId/$ref";
                       };
                 }))))
    "/properties/connectionId: connectionId is among `others` and refers to \
     ResourceId";
  refuses ~why:"names a property no schema has" "identifiers/kinds.json"
    (identifier_kind 0 (fun k ->
         { k with properties = k.properties @ [ "ghostResourceId" ] }))
    "/: names ghostResourceId, which no schema of the spec has";
  refuses ~why:"has a path parameter refer to no kind"
    "archivist/paths/get-resource-events.json"
    (path_item "archivist/paths/get-resource-events.json"
       (get (fun o ->
            {
              o with
              parameters =
                some "parameters"
                  (nth 0
                     (fun
                       (p : Openapi.parameter Openapi.or_ref)
                       :
                       Openapi.parameter Openapi.or_ref
                     ->
                       match p with
                       | Inline p -> Inline { p with schema = string_schema }
                       | Ref _ -> failwith "the first parameter is a reference"))
                  o.parameters;
            })))
    "/get/parameters/0: the path parameter {resourceId} must refer to a kind \
     of id";
  refuses ~why:"has a pattern ECMA-262 and ocaml-re read apart"
    "components/schemas/ResourceId.json"
    (schema "components/schemas/ResourceId.json" (fun s ->
         { s with pattern = Some "^\\p{L}+$" }))
    "/pattern: the pattern escapes p, which ECMA-262 and ocaml-re read apart";
  refuses ~why:"lists anchor methods that are not AnchorMethod's"
    "service-telemetry/telemetry.json"
    (service_telemetry (fun t ->
         {
           t with
           metrics =
             nth 28
               (fun (m : Tables.Service_telemetry_telemetry.metrics_item) ->
                 { m with attributes = nth 1 drop_last_value m.attributes })
               t.metrics;
         }))
    "/metrics/28/attributes/1/values: lists anchor.method values \
     [\"unique-match\",\"context-recovered\",\"first-of-many\"], not \
     AnchorMethod's \
     [\"unique-match\",\"context-recovered\",\"first-of-many\",\"fuzzy-match\"]";
  refuses ~why:"names a vocabulary errors/codes.json does not state"
    "control/ErrorData.json"
    (schema "control/ErrorData.json"
       (property "code" (fun c -> { c with codes = Some [ "controls" ] })))
    "/properties/code: x-xynolog-codes names \"controls\", which is no \
     vocabulary of errors/codes.json (busRequest, transport, job, session, \
     signIn, kbIdentity, spanRefusal, control)";
  refuses ~why:"names a vocabulary twice" "client/types/RequestFailureCode.json"
    (schema "client/types/RequestFailureCode.json" (fun s ->
         { s with codes = Some [ "transport"; "transport" ] }))
    "/: x-xynolog-codes names \"transport\" twice";
  refuses ~why:"names two vocabularies that share a code"
    "client/types/RequestFailureCode.json"
    (errors_codes (fun t ->
         {
           t with
           transport =
             {
               t.transport with
               codes =
                 nth 0
                   (fun (c : Tables.Errors_codes.transport_codes_item) :
                        Tables.Errors_codes.transport_codes_item ->
                     match c with
                     | Status s -> Status { s with code = "bus.timeout" }
                     | Status_from s ->
                         Status_from { s with code = "bus.timeout" }
                     | No_status s -> No_status { s with code = "bus.timeout" })
                   t.transport.codes;
             };
         }))
    "/: x-xynolog-codes names \"busRequest\" and \"transport\", which share \
     the code \"bus.timeout\"";
  refuses ~why:"tells an emission's states apart by a status of its own"
    "conformance/ConformanceDriverLine.json"
    (schema "conformance/ConformanceDriverLine.json" (fun s ->
         {
           s with
           one_of =
             some "oneOf"
               (nth 10
                  (keywords
                     (property "emission"
                        (property "state" (fun state ->
                             {
                               state with
                               one_of =
                                 some "oneOf"
                                   (nth 2
                                      (keywords
                                         (property "status" (fun status ->
                                              {
                                                status with
                                                const =
                                                  Some
                                                    (String_literal "errored");
                                              }))))
                                   state.one_of;
                             })))))
               s.one_of;
         }))
    "/oneOf/10/properties/emission/properties/state/oneOf: is told apart by \
     status [\"pending\",\"ready\",\"errored\"], not, one branch each and in \
     order, CacheStatus's [\"pending\",\"ready\",\"failed\"]";
  refuses ~why:"lists inference providers that are not InferenceProvider's"
    "service-telemetry/telemetry.json"
    (service_telemetry (fun t ->
         {
           t with
           spans =
             nth 12
               (fun (s : Tables.Service_telemetry_telemetry.spans_item) ->
                 { s with attributes = nth 0 drop_last_value s.attributes })
               t.spans;
         }))
    "/spans/12/attributes/0/values: lists inference.provider values \
     [\"anthropic\",\"google\",\"llamacpp\",\"ollama\",\"openai\",\"together\"], \
     not InferenceProvider's \
     [\"anthropic\",\"google\",\"llamacpp\",\"ollama\",\"openai\",\"together\",\"vllm\"]";
  refuses ~why:"has a fuzzy match name no search"
    "annotations/reconcile-cases.json"
    (reconcile_case 22 (fun c ->
         {
           c with
           reconciled =
             some "reconciled"
               (members (List.remove_assoc "matchQuality"))
               c.reconciled;
         }))
    "/cases/22/reconciled: is none of the anyOf";
  refuses ~why:"gives a quote a member QuotedText does not state"
    "annotations/reconcile-cases.json"
    (reconcile_case 0 (fun c ->
         {
           c with
           quoted = members (fun m -> m @ [ ("extra", `String "x") ]) c.quoted;
         }))
    "/cases/0/quoted/extra: is a member the schema does not state";
  refuses ~why:"tells a reconciled span apart by a word of its own"
    "client/types/ReconciledSpan.json"
    (schema "client/types/ReconciledSpan.json" (fun s ->
         {
           s with
           one_of =
             some "oneOf"
               (nth 3
                  (keywords (fun branch ->
                       {
                         branch with
                         all_of =
                           some "allOf"
                             (nth 1
                                (keywords
                                   (property "anchorMethod" (fun m ->
                                        {
                                          m with
                                          enum = Some [ String_literal "fuzzy" ];
                                        }))))
                             branch.all_of;
                       })))
               s.one_of;
         }))
    "/oneOf: is told apart by anchorMethod \
     [\"unique-match\",\"context-recovered\",\"first-of-many\",\"fuzzy\"], \
     not, one branch each and in order, AnchorMethod's \
     [\"unique-match\",\"context-recovered\",\"first-of-many\",\"fuzzy-match\"]";
  refuses ~why:"opens a client type" "client/types/SearchState.json"
    (schema "client/types/SearchState.json" (fun s ->
         { s with additional_properties = None }))
    "/: is an open object: a client type is closed, by additionalProperties, \
     or by unevaluatedProperties where it is composed";
  refuses ~why:"names open members and leaves them open"
    "client/types/ReconciledSpan.json"
    (schema "client/types/ReconciledSpan.json" (fun s ->
         {
           s with
           one_of =
             some "oneOf"
               (nth 0
                  (keywords (fun branch ->
                       { branch with unevaluated_properties = None })))
               s.one_of;
         }))
    "/oneOf/0/allOf/0/$ref: names \
     https://xynolog.org/protocol/TextSpan.json#/$defs/Members, open members, \
     and nothing here closes them";
  refuses ~why:"names a refusal reason no frame is refused for"
    "client/types/FrameRefusalReason.json"
    (schema "client/types/FrameRefusalReason.json" (fun s ->
         {
           s with
           enum =
             some "enum"
               (fun reasons -> reasons @ [ Schema.String_literal "stale" ])
               s.enum;
         }))
    "/enum/2: FrameRefusalReason names \"stale\", and no case of \
     frame-cases.json is refused for it";
  refuses ~why:"names a refusal reason no words say a fault of"
    "client/fault-words.json"
    (schema "client/types/FrameRefusalReason.json" (fun s ->
         {
           s with
           enum =
             some "enum"
               (fun reasons -> reasons @ [ Schema.String_literal "stale" ])
               s.enum;
         }))
    "/faults: says [\"lacks of a member\",\"malformed of a \
     member\",\"malformed of the value itself\"], not, each once and in order, \
     [\"lacks of a member\",\"malformed of a member\",\"malformed of the value \
     itself\",\"stale of a member\"]: a member's fault for each reason of \
     FrameRefusalReason's, and the value's own for each that frame-cases.json \
     refuses a line itself for";
  let fault_words change =
    tables (fun (t : Tables.t) ->
        {
          t with
          client_fault_words =
            {
              t.client_fault_words with
              faults = change t.client_fault_words.faults;
            };
        })
  in
  refuses ~why:"has no words for a value malformed itself"
    "client/fault-words.json"
    (fault_words
       (List.filter (fun (f : Tables.Client_fault_words.faults_item) ->
            f.of_member)))
    "/faults: says [\"lacks of a member\",\"malformed of a member\"], not, \
     each once and in order, [\"lacks of a member\",\"malformed of a \
     member\",\"malformed of the value itself\"]: a member's fault for each \
     reason of FrameRefusalReason's, and the value's own for each that \
     frame-cases.json refuses a line itself for";
  refuses ~why:"says a member's fault without naming the member"
    "client/fault-words.json"
    (fault_words
       (nth 1 (fun (f : Tables.Client_fault_words.faults_item) ->
            { f with said = "it is malformed" })))
    "/faults/1/said: has the placeholders [], not [\"member\"]";
  refuses ~why:"has the surface lose a reader the cases read"
    "annotations/reader-cases.json"
    (client_surface (fun (s : Surface.t) ->
         {
           s with
           modules =
             nth 0
               (fun (m : Surface.modules_item) ->
                 {
                   m with
                   members =
                     nth 3
                       (fun (member : Surface.modules_item_members_item) :
                            Surface.modules_item_members_item ->
                         match member with
                         | Reader _ -> Reader { member = "commentBody" }
                         | _ -> failwith "the fourth member is no reader")
                       m.members;
                 })
               s.modules;
         }))
    "/readers/9: names the reader \"commentText\", which client/surface.json's \
     annotations module does not have";
  refuses ~why:"lists the builders out of order"
    "annotations/builder-cases.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           annotations_builder_cases =
             {
               t.annotations_builder_cases with
               builders = List.rev t.annotations_builder_cases.builders;
             };
         }))
    "/builders: builders \
     [\"annotationOfResource\",\"annotationOfSpan\",\"reconcile\"] are not \
     client/surface.json's other annotations functions \
     [\"reconcile\",\"annotationOfSpan\",\"annotationOfResource\"]";
  refuses ~why:"lists a PDF's reader and writer of rectangles out of order"
    "annotations/pdf-fragment-cases.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           annotations_pdf_fragment_cases =
             {
               t.annotations_pdf_fragment_cases with
               functions = List.rev t.annotations_pdf_fragment_cases.functions;
             };
         }))
    "/functions: functions [\"pdfFragment\",\"pdfRectangle\"] are not, in \
     order, those of them that client/surface.json's annotations module has, \
     [\"pdfRectangle\",\"pdfFragment\"]";
  refuses ~why:"gives DeviceCode a member UserAction does not carry"
    "client/types/DeviceCode.json"
    (schema "client/types/DeviceCode.json"
       (properties (fun m ->
            m
            @ [
                ( "interval",
                  Schema.Schema
                    {
                      Schema.empty with
                      type_ = Some [ Integer ];
                      minimum = Some 0.;
                      maximum = Some 9007199254740991.;
                    } );
              ])))
    "/properties: DeviceCode's members \
     [\"userCode\",\"verificationUri\",\"verificationUriComplete\",\"expiresIn\",\"interval\"] \
     are not UserAction's less requestId \
     [\"verificationUri\",\"verificationUriComplete\",\"userCode\",\"expiresIn\"]";
  refuses ~why:"types a DeviceCode member otherwise"
    "client/types/DeviceCode.json"
    (schema "client/types/DeviceCode.json"
       (property "userCode" (fun c ->
            {
              c with
              type_ = Some [ Integer ];
              minimum = Some 0.;
              maximum = Some 9007199254740991.;
            })))
    "/properties/userCode: DeviceCode's userCode is \"integer\", and \
     UserAction's userCode is \"string\"";
  refuses ~why:"has DeviceCode require less than UserAction"
    "client/types/DeviceCode.json"
    (schema "client/types/DeviceCode.json" (fun s ->
         {
           s with
           required =
             some "required" (List.filter (( <> ) "expiresIn")) s.required;
         }))
    "/required: DeviceCode requires [\"userCode\",\"verificationUri\"], and \
     UserAction, less requestId, requires \
     [\"expiresIn\",\"userCode\",\"verificationUri\"]";
  refuses ~why:"lists the method shapes out of order"
    "client/ClientSurface.json"
    (schema "client/ClientSurface.json"
       (property "namespaces" (fun n ->
            {
              n with
              items =
                some "items"
                  (keywords
                     (property "methods" (fun m ->
                          {
                            m with
                            items =
                              some "items"
                                (keywords
                                   (property "shape" (fun shape ->
                                        {
                                          shape with
                                          enum = some "enum" List.rev shape.enum;
                                        })))
                                m.items;
                          })))
                  n.items;
            })))
    "/properties/namespaces/items/properties/methods/items/properties/shape/enum: \
     the method shapes \
     [\"claims\",\"events\",\"count\",\"signal\",\"cache\",\"upload\",\"delegation\",\"stream\",\"promise\"] \
     are not, in order, the shapes it states \
     [\"promise\",\"stream\",\"delegation\",\"upload\",\"cache\",\"signal\",\"count\",\"events\",\"claims\"]";
  refuses ~why:"keeps another value for a persisted query"
    "session/SessionCacheCases.json"
    (schema "session/SessionCacheCases.json"
       (property "cases" (fun cases ->
            {
              cases with
              items =
                some "items"
                  (keywords (fun item ->
                       {
                         item with
                         one_of =
                           some "oneOf"
                             (nth 0
                                (keywords
                                   (property "kept" (fun kept ->
                                        {
                                          kept with
                                          items =
                                            some "items"
                                              (keywords
                                                 (property "value"
                                                    (retarget
                                                       (id "Annotation.json"))))
                                              kept.items;
                                        }))))
                             item.one_of;
                       }))
                  cases.items;
            })))
    "/properties/cases/items/oneOf/0/properties/kept/items/properties/value: \
     keeps {\"$ref\":\"https://xynolog.org/protocol/Annotation.json\"} for \
     \"resource\", and refresh.json's value is \
     {\"$ref\":\"https://xynolog.org/protocol/ResourceDescriptor.json\"}";
  refuses ~why:"leaves a security scheme undescribed" "openapi.json"
    (fun (spec : Spec.t) ->
      {
        spec with
        gateway =
          {
            spec.gateway with
            components =
              {
                spec.gateway.components with
                security_schemes =
                  named "bearerAuth"
                    (function
                      | Openapi.Http h ->
                          Openapi.Http { h with description = Some " " }
                      | Api_key _ -> failwith "bearerAuth is no HTTP scheme")
                    spec.gateway.components.security_schemes;
              };
          };
      })
    "/components/securitySchemes/bearerAuth: securitySchemes.bearerAuth: has \
     no description — the claims a credential must carry are protocol";
  refuses ~why:"names a security scheme nothing defines"
    "paths/emit-on-bus.json"
    (emit_on_bus (fun o -> { o with security = [ [ ("nobody", []) ] ] }))
    "/post/security: POST /bus/emit: names security scheme \"nobody\", which \
     components.securitySchemes does not define";
  refuses ~why:"declares no 500" "paths/emit-on-bus.json"
    (emit_on_bus (fun o ->
         { o with responses = List.remove_assoc "500" o.responses }))
    "/post/responses: POST /bus/emit: declares no 500";
  refuses ~why:"takes a body and declares no 400" "paths/emit-on-bus.json"
    (emit_on_bus (fun o ->
         { o with responses = List.remove_assoc "400" o.responses }))
    "/post/responses: POST /bus/emit: takes a request body and declares no 400";
  refuses ~why:"leaves a JSON body unbounded" "paths/emit-on-bus.json"
    (emit_on_bus (fun o ->
         {
           o with
           limits =
             some "x-xynolog-limits" (List.remove_assoc "maxBodyBytes") o.limits;
         }))
    "/post: POST /bus/emit: takes a JSON body and states no \
     x-xynolog-limits.maxBodyBytes";
  refuses ~why:"takes a JSON body and declares no 413" "paths/emit-on-bus.json"
    (emit_on_bus (fun o ->
         { o with responses = List.remove_assoc "413" o.responses }))
    "/post/responses: POST /bus/emit: takes a JSON body and declares no 413";
  refuses ~why:"protects an operation and declares no 401"
    "paths/emit-on-bus.json"
    (emit_on_bus (fun o ->
         { o with responses = List.remove_assoc "401" o.responses }))
    "/post/responses: POST /bus/emit: is protected and declares no 401";
  refuses ~why:"challenges no one" "paths/emit-on-bus.json"
    (response "components/responses/Unauthorized.json" (fun r ->
         { r with headers = None }))
    "/post/responses/401: POST /bus/emit 401: carries no WWW-Authenticate \
     header";
  refuses ~why:"refuses a caller without saying when to come back"
    "paths/emit-on-bus.json"
    (response "components/responses/TooManyRequests.json" (fun r ->
         { r with headers = None }))
    "/post/responses/429: POST /bus/emit 429: carries no Retry-After header";
  let exposed =
    "Accept-Ranges, Content-Location, Content-Range, Retry-After, Vary, \
     WWW-Authenticate, X-Request-ID"
  in
  refuses ~why:"hides an answer's headers from a page on another origin"
    "gateway/response-headers.json"
    (tables (fun (t : Tables.t) ->
         let headers = t.gateway_response_headers in
         {
           t with
           gateway_response_headers =
             {
               headers with
               every =
                 List.filter
                   (fun (row : Tables.Gateway_response_headers.every_item) ->
                     row.name <> "Access-Control-Expose-Headers")
                   headers.every;
             };
         }))
    (Printf.sprintf
       "/every: Access-Control-Expose-Headers is absent, and the answers of \
        the gateway carry, of what a browser hides, %S"
       exposed);
  refuses ~why:"gives an answer a header no page on another origin could read"
    "gateway/response-headers.json"
    (response "components/responses/TooManyRequests.json" (fun r ->
         {
           r with
           headers =
             some "headers"
               (fun headers ->
                 ("Limit", List.assoc "Retry-After" headers) :: headers)
               r.headers;
         }))
    (Printf.sprintf
       "/every: Access-Control-Expose-Headers is %S, and the answers of the \
        gateway carry, of what a browser hides, %S"
       exposed
       "Accept-Ranges, Content-Location, Content-Range, Limit, Retry-After, \
        Vary, WWW-Authenticate, X-Request-ID");
  refuses ~why:"gives an error no body" "paths/emit-on-bus.json"
    (emit_on_bus (fun o ->
         {
           o with
           responses =
             named "400"
               (inline_response (fun r -> { r with content = None }))
               o.responses;
         }))
    "/post/responses/400: POST /bus/emit 400: declares no body";
  refuses ~why:"gives an error a body that is not JSON" "paths/emit-on-bus.json"
    (emit_on_bus (fun o ->
         {
           o with
           responses =
             named "400"
               (inline_response (fun r ->
                    {
                      r with
                      content =
                        some "content"
                          (List.map (fun (_, media) -> ("text/plain", media)))
                          r.content;
                    }))
               o.responses;
         }))
    "/post/responses/400: POST /bus/emit 400: an error body is text/plain, not \
     application/json";
  refuses ~why:"gives an error a body that is not ErrorResponse"
    "paths/emit-on-bus.json"
    (emit_on_bus (fun o ->
         {
           o with
           responses =
             named "400"
               (inline_response (fun r ->
                    {
                      r with
                      content =
                        some "content"
                          (named "application/json"
                             (fun (media : Openapi.media_type) ->
                               {
                                 schema =
                                   keywords
                                     (retarget (id "BusEmitRequest.json"))
                                     media.schema;
                               }))
                          r.content;
                    }))
               o.responses;
         }))
    "/post/responses/400: POST /bus/emit 400: an error body is not \
     ErrorResponse, or a refinement of it";
  refuses ~why:"writes a stream's event names nowhere"
    "paths/subscribe-to-bus.json"
    (schema "components/schemas/BusStreamMessage.json" (fun s ->
         { s with any_of = s.one_of; one_of = None }))
    "/post/responses/200: POST /bus/subscribe 200 text/event-stream: the \
     stream schema is not a oneOf of its messages, so its event names are \
     written nowhere";
  refuses ~why:"gives a role a coefficient shaped otherwise"
    "paths/emit-on-bus.json"
    (emit_on_bus (fun o ->
         {
           o with
           limits =
             some "x-xynolog-limits"
               (named "emitsPerPrincipal"
                  (limits
                     (named "roles"
                        (limits
                           (named "xynolog-service" (fun _ -> Openapi.Count 5))))))
               o.limits;
         }))
    "/post/x-xynolog-limits/emitsPerPrincipal/roles/xynolog-service: POST \
     /bus/emit: x-xynolog-limits.emitsPerPrincipal.roles.xynolog-service is 5, \
     neither \"unlimited\" nor shaped like the baseline";
  refuses ~why:"gives a role no token carries a coefficient"
    "paths/subscribe-to-bus.json"
    (path_item "paths/subscribe-to-bus.json"
       (post (fun o ->
            {
              o with
              limits =
                some "x-xynolog-limits"
                  (named "streamsPerPrincipal"
                     (limits
                        (named "roles" (fun _ ->
                             Openapi.Limits
                               [ ("xynolog-admin", Openapi.Unlimited) ]))))
                  o.limits;
            })))
    "/post/x-xynolog-limits/streamsPerPrincipal/roles/xynolog-admin: POST \
     /bus/subscribe: x-xynolog-limits.streamsPerPrincipal.roles names \
     xynolog-admin, which is no role of principals/roles.json";
  refuses ~why:"states a limit that is not positive" "openapi.json"
    (fun (spec : Spec.t) ->
      {
        spec with
        gateway =
          {
            spec.gateway with
            limits =
              named "requestHeadSeconds"
                (fun _ -> Openapi.Count 0)
                spec.gateway.limits;
          };
      })
    "/x-xynolog-limits/requestHeadSeconds: the document: \
     x-xynolog-limits.requestHeadSeconds is 0, not a positive integer or a \
     baseline with coefficients by role";
  refuses ~why:"calls the Archivist longer than a client waits"
    "archivist/openapi.json"
    (fun (spec : Spec.t) ->
      {
        spec with
        archivist =
          {
            spec.archivist with
            limits =
              named "connectSeconds"
                (fun _ -> Openapi.Count 1000)
                spec.archivist.limits;
          };
      })
    "/: waits that nest: connectSeconds (1000) and readSeconds (20) together \
     are not shorter than client/timing.json httpRequestTimeoutMs (30000): a \
     client stops waiting before the gateway answers a read the Archivist does \
     not";
  refuses ~why:"forgets an emit's key before its attempts end" "openapi.json"
    (emit_on_bus (fun o ->
         {
           o with
           limits =
             some "x-xynolog-limits"
               (named "idempotencySeconds" (fun _ -> Openapi.Count 1))
               o.limits;
         }))
    "/paths/~1bus~1emit: POST /bus/emit: holds a key for 1 s, and a client's \
     attempts at one emit may span 377.5 s (two emitRetry budgets and a \
     refreshRetry, specs/src/client/timing.json)";
  let rekey ~from ~onto =
    List.map (fun (path, item) -> ((if path = from then onto else path), item))
  in
  let add_path path item paths =
    paths
    @ [
        ( path,
          {
            Decode.target = item;
            file = "openapi.json";
            pointer = "/paths/" ^ Decode.escape path ^ "/$ref";
          } );
      ]
  in
  refuses ~why:"joins its paths to a server with two slashes" "openapi.json"
    (gateway_server (fun s -> { s with url = "http://{host}:{port}/" }))
    "/servers/0: server http://{host}:{port}/: ends in a slash, so a path \
     joined to it begins with two";
  refuses ~why:"names a server variable it does not define" "openapi.json"
    (gateway_server (fun s -> { s with url = "http://{host}:{port}/{base}" }))
    "/servers/0: server http://{host}:{port}/{base}: names {base}, which its \
     variables do not define";
  refuses ~why:"defines a server variable its URL does not name" "openapi.json"
    (gateway_server (fun s ->
         {
           s with
           variables =
             s.variables
             @ [ ("base", ({ default = "x" } : Openapi.server_variable)) ];
         }))
    "/servers/0/variables/base: server http://{host}:{port}: defines variable \
     \"base\", which its URL does not name";
  refuses ~why:"ends a path in a slash" "openapi.json"
    (gateway_paths (rekey ~from:"/api/status" ~onto:"/api/status/"))
    "/paths/~1api~1status~1: path \"/api/status/\": is not \"/\" or a \"/\" \
     before each of its segments, each a whole {parameter} or holding none of \
     \"{\", \"}\", \"?\" and \"#\"";
  refuses ~why:"has two paths that differ by a parameter's name" "openapi.json"
    (gateway_paths
       (add_path "/resources/{rid}/annotations"
          "paths/get-resource-annotations.json"))
    "/paths/~1resources~1{rid}~1annotations: paths /resources/{id}/annotations \
     and /resources/{rid}/annotations: one request could match both";
  refuses ~why:"has two paths one request could match" "openapi.json"
    (gateway_paths
       (add_path "/resources/special/{id}" "paths/get-resource-annotations.json"))
    "/paths/~1resources~1special~1{id}: paths /resources/{id}/annotations and \
     /resources/special/{id}: one request could match both";
  refuses ~why:"has a path an id of another could be the word of" "openapi.json"
    (gateway_paths (add_path "/resources/given" "paths/get-status.json"))
    "/paths/~1resources~1given: paths /resources/{id} and /resources/given: \
     one request could match both";
  refuses ~why:"names a path parameter its operation does not declare"
    "paths/get-status.json"
    (gateway_paths (rekey ~from:"/api/status" ~onto:"/api/status/{since}"))
    "/get/parameters: GET /api/status/{since}: declares no path parameter \
     \"since\", which its path names";
  refuses ~why:"declares a path parameter its path does not name"
    "paths/get-resource-annotations.json"
    (gateway_paths
       (rekey ~from:"/resources/{id}/annotations" ~onto:"/resources/annotations"))
    "/get/parameters: GET /resources/annotations: declares path parameter \
     \"id\", which its path does not name";
  refuses ~why:"declares a header twice, in another case"
    "paths/emit-on-bus.json"
    (emit_on_bus (fun o ->
         {
           o with
           parameters =
             some "parameters"
               (fun parameters ->
                 match parameters with
                 | (Openapi.Inline (first : Openapi.parameter) as taken) :: rest
                   ->
                     (taken :: rest)
                     @ [
                         Openapi.Inline { first with name = "idempotency-key" };
                       ]
                 | _ -> failwith "the first parameter is a reference")
               o.parameters;
         }))
    "/post/parameters: POST /bus/emit: declares header parameter \
     \"idempotency-key\" twice";
  refuses ~why:"gives two operations one operationId" "openapi.json"
    (gateway_paths (add_path "/api/status-again" "paths/get-status.json"))
    "/paths/~1api~1status-again: GET /api/status-again: has operationId \
     \"getStatus\", which GET /api/status has too";
  refuses ~why:"keys a response by a range" "paths/get-status.json"
    (path_item "paths/get-status.json"
       (get (fun o ->
            {
              o with
              responses =
                o.responses @ [ ("2XX", List.assoc "200" o.responses) ];
            })))
    "/get/responses: GET /api/status: answers \"2XX\", which is no HTTP status";
  refuses ~why:"declares no 2xx" "paths/get-status.json"
    (path_item "paths/get-status.json"
       (get (fun o ->
            { o with responses = List.remove_assoc "200" o.responses })))
    "/get/responses: GET /api/status: declares no 2xx";
  refuses ~why:"takes a parameter of its own and declares no 4xx"
    "paths/get-health.json"
    (path_item "paths/get-health.json"
       (get (fun o ->
            {
              o with
              parameters =
                some "parameters"
                  (fun shared ->
                    Openapi.Inline
                      ({
                         name = "verbose";
                         in_ = Query;
                         required = false;
                         description = Some "d";
                         schema =
                           Schema.Schema
                             { Schema.empty with type_ = Some [ Boolean ] };
                       }
                        : Openapi.parameter)
                    :: shared)
                  o.parameters;
            })))
    "/get/responses: GET /api/health: takes a credential, a parameter of its \
     own or a body and declares no 4xx";
  refuses ~why:"lets a client type's member be overridden that it lacks"
    "client/timing.json"
    (timing_row 25 (fun r -> { r with member = Some "ClaimOptions.nowhere" }))
    "/timing/25/member: nowhere is no member of the client type ClaimOptions";
  refuses ~why:"lets an owner be overridden that surface.json lacks"
    "client/timing.json"
    (timing_row 34 (fun r -> { r with member = Some "nowhereUnit.delay" }))
    "/timing/34/member: names nowhereUnit, which is no client type, state unit \
     or function of client/surface.json";
  refuses ~why:"lets two rows be overridden at one place" "client/timing.json"
    (timing_row 26 (fun r ->
         { r with member = Some "ClaimOptions.jobClaimTimeoutMs" }))
    "/timing/26/member: heldJobStallMs is overridden where jobClaimTimeoutMs \
     is: ClaimOptions.jobClaimTimeoutMs";
  (* The streams of the record: what the registry says of an event's, the
     layout of each kind, and everything that names one. *)
  let place event =
    match
      List.find_index
        (function
          | Tables.Bus_registry.Stored_event e -> e.event = event | _ -> false)
        spec.tables.bus_registry.channels
    with
    | Some i -> Printf.sprintf "/channels/%d/stream" i
    | None -> failwith ("no recorded event " ^ event)
  in
  let streams change =
    tables (fun (t : Tables.t) ->
        {
          t with
          bus_registry =
            {
              t.bus_registry with
              channels =
                List.map
                  (function
                    | Tables.Bus_registry.Stored_event e ->
                        Tables.Bus_registry.Stored_event
                          { e with stream = change e.event e.stream }
                    | channel -> channel)
                  t.bus_registry.channels;
            };
        })
  in
  let named_by event member =
    streams (fun e (s : Tables.Bus_registry.stream) ->
        if e = event then { s with named_by = member } else s)
  in
  refuses ~why:"names an event's stream by a member the event lacks"
    "bus/registry.json"
    (named_by "principal:profiled" (Some "/payload/did"))
    (place "principal:profiled"
   ^ "/namedBy: names no member that every principal:profiled has");
  refuses ~why:"names another stream than a resource's by a resource's id"
    "bus/registry.json"
    (named_by "principal:profiled" (Some "/resourceId"))
    (place "principal:profiled"
   ^ "/namedBy: is /resourceId, which an event has only in a resource's stream"
    );
  refuses ~why:"names a resource's stream by another member" "bus/registry.json"
    (named_by "mark:added" (Some "/userId"))
    (place "mark:added"
   ^ "/namedBy: is /userId, and a resource's stream is named by its events' \
      /resourceId");
  refuses ~why:"says which one of a kind the record has one stream of"
    "bus/registry.json"
    (named_by "frame:entity-type-added" (Some "/userId"))
    (place "frame:entity-type-added"
    ^ "/namedBy: says which one, and the record has one stream of the kind \
       vocabulary (archivist/layout.json)");
  refuses ~why:"does not say which one of a kind of many" "bus/registry.json"
    (named_by "principal:profiled" None)
    (place "principal:profiled"
   ^ ": has no namedBy, and the record has many streams of the kind principal \
      (archivist/layout.json)");
  refuses ~why:"keeps a kind of stream no event is in" "archivist/layout.json"
    (streams (fun _ (s : Tables.Bus_registry.stream) ->
         match s.kind with
         | Vocabulary -> { kind = Principal; named_by = Some "/userId" }
         | _ -> s))
    "/streams/vocabulary: is a stream no event of bus/registry.json is in";
  refuses ~why:"has a kind of stream it keeps nowhere" "archivist/layout.json"
    (schema "bus/BusRegistry.json"
       (property "channels" (fun channels ->
            let nested change (layer : Schema.schema) =
              {
                layer with
                items =
                  some "items"
                    (keywords (fun item ->
                         {
                           item with
                           one_of =
                             some "oneOf" (nth 2 (keywords change)) item.one_of;
                         }))
                    layer.items;
              }
            in
            nested
              (property "stream"
                 (property "kind" (fun kind ->
                      {
                        kind with
                        enum =
                          some "enum"
                            (fun kinds ->
                              kinds @ [ Schema.String_literal "dream" ])
                            kind.enum;
                      })))
              channels)))
    "/streams: has no dream, a kind of stream an event may be in \
     (bus/BusRegistry.json)";
  refuses ~why:"names a stream by what is no kind of id" "archivist/layout.json"
    (tables (fun (t : Tables.t) ->
         let layout = t.archivist_layout in
         let principal = layout.streams.principal in
         {
           t with
           archivist_layout =
             {
               layout with
               streams =
                 {
                   layout.streams with
                   principal =
                     { principal with name = "principals/{principalName}" };
                 };
             };
         }))
    "/streams/principal/name: has a {principalName} in it, and PrincipalName \
     is no kind of id of identifiers/kinds.json";
  (* The list of every kind of file in a knowledge base's folder, and that of
     the files the Archivist makes of the record. *)
  let layout change =
    tables (fun (t : Tables.t) ->
        { t with archivist_layout = change t.archivist_layout })
  in
  let kinds_of_file change =
    layout (fun layout -> { layout with files = change layout.files })
  in
  let derived change =
    tables (fun (t : Tables.t) ->
        { t with archivist_derived = change t.archivist_derived })
  in
  refuses ~why:"has a file named by a part it says nothing of"
    "archivist/layout.json"
    (kinds_of_file (fun files ->
         {
           files with
           given_text =
             {
               files.given_text with
               path = files.given_text.path ^ ".{language}";
             };
         }))
    "/files/givenText/path: has a {language} in it, which /holes does not name";
  refuses ~why:"says what fills a part of no path" "archivist/layout.json"
    (kinds_of_file (fun files ->
         { files with inference = { files.inference with path = "x.yaml" } }))
    (Printf.sprintf
       "/holes/%d/name: is {inferenceName}, which no path has in it"
       (Option.get
          (List.find_index
             (fun (hole : Tables.Archivist_layout.path_hole) ->
               hole.name = "inferenceName")
             spec.tables.archivist_layout.holes)));
  refuses ~why:"shards a file by a key it does not name" "archivist/layout.json"
    (kinds_of_file (fun files ->
         { files with message = { files.message with sharded_by = None } }))
    "/files/message: has a shard in its path, and no shardedBy";
  refuses ~why:"names the key of a shard a path has not" "archivist/layout.json"
    (kinds_of_file (fun files ->
         {
           files with
           given_text =
             { files.given_text with sharded_by = Some Conversation_id };
         }))
    "/files/givenText/shardedBy: is the key of a shard, and the path has none";
  refuses ~why:"keeps two kinds of file at one path" "archivist/layout.json"
    (kinds_of_file (fun files ->
         {
           files with
           knowledge_index =
             { files.knowledge_index with path = files.knowledge_base.path };
         }))
    "/files/knowledgeIndex/path: is the path of knowledgeBase too";
  refuses ~why:"keeps a file outside the knowledge base's folder"
    "archivist/layout.json"
    (kinds_of_file (fun files ->
         {
           files with
           project_file = { files.project_file with path = "x.yaml" };
         }))
    (Printf.sprintf
       "/files/projectFile/path: is not in the knowledge base's folder, %s"
       spec.tables.archivist_layout.folder);
  refuses ~why:"does not say what a file's value is" "archivist/layout.json"
    (kinds_of_file (fun files ->
         {
           files with
           anchored_text = { files.anchored_text with schema = None };
         }))
    "/files/anchoredText: holds a value, and has no schema";
  refuses ~why:"says what the value is of a file that holds none"
    "archivist/layout.json"
    (kinds_of_file (fun files ->
         {
           files with
           message = { files.message with schema = files.project_file.schema };
         }))
    "/files/message/schema: is a value's, and the file holds none";
  refuses ~why:"keeps a stream where no kind of file is" "archivist/layout.json"
    (layout (fun layout ->
         {
           layout with
           streams =
             {
               layout.streams with
               vocabulary =
                 {
                   layout.streams.vocabulary with
                   directory = layout.folder ^ "/words";
                 };
             };
         }))
    (Printf.sprintf
       "/streams/vocabulary/directory: holds no kind of file: none of /files \
        is at %s/words/{eventFile}"
       spec.tables.archivist_layout.folder);
  refuses ~why:"keeps an event file where no stream is" "archivist/layout.json"
    (kinds_of_file (fun files ->
         {
           files with
           vocabulary_events =
             {
               files.vocabulary_events with
               path = spec.tables.archivist_layout.folder ^ "/words/{eventFile}";
             };
         }))
    "/files/vocabularyEvents/path: is an event file's, and in no stream's \
     directory";
  refuses ~why:"numbers an event file as no path takes it"
    "archivist/layout.json"
    (layout (fun layout ->
         { layout with event_file = { layout.event_file with digits = 7 } }))
    (Printf.sprintf
       "/holes/%d/schema: does not take events-0000001.jsonl, the first event \
        file's name"
       (Option.get
          (List.find_index
             (fun (hole : Tables.Archivist_layout.path_hole) ->
               hole.name = "eventFile")
             spec.tables.archivist_layout.holes)));
  refuses ~why:"has a derived file named by a part it says nothing of"
    "archivist/derived.json"
    (derived (fun derived ->
         {
           derived with
           files =
             {
               derived.files with
               profiles =
                 {
                   derived.files.profiles with
                   path = "projections/{didHash}.json";
                 };
             };
         }))
    "/files/profiles/path: has a {didHash} in it, which /holes does not name";
  (* The example of a whole knowledge base, held to both lists. *)
  let example change =
    tables (fun (t : Tables.t) ->
        {
          t with
          archivist_example_cases =
            {
              t.archivist_example_cases with
              cases = List.map change t.archivist_example_cases.cases;
            };
        })
  in
  let example_file = "archivist/example-cases.json" in
  let the_example = List.hd spec.tables.archivist_example_cases.cases in
  let files = the_example.files in
  let listed = spec.tables.archivist_layout in
  let folder = listed.folder in
  let numbered path =
    match
      List.find_index
        (fun (file : Tables.Archivist_example_cases.files_item) ->
          file.path = path)
        files
    with
    | Some i -> i
    | None -> failwith ("the example has no file at " ^ path)
  in
  let files_changed change =
    example (fun example -> { example with files = change example.files })
  in
  let file_changed i change =
    files_changed
      (List.mapi (fun j file -> if i = j then change file else file))
  in
  let project = numbered listed.files.project_file.path in
  let vocabulary =
    numbered
      (listed.streams.vocabulary.directory ^ "/"
      ^ Layout_rules.event_file_name listed.event_file listed.event_file.first)
  in
  let text_of i = (List.nth files i).text in
  let text_changed i change =
    file_changed i (fun file -> { file with text = change file.text })
  in
  let replaced what by text =
    match Re.exec_opt (Re.compile (Re.str what)) text with
    | Some found ->
        String.sub text 0 (Re.Group.start found 0)
        ^ by
        ^ String.sub text (Re.Group.stop found 0)
            (String.length text - Re.Group.stop found 0)
    | None -> failwith (what ^ " is not in the text")
  in
  refuses ~why:"has an example without one of the kinds of file" example_file
    (files_changed
       (List.filteri (fun i _ ->
            i <> numbered listed.files.knowledge_index.path)))
    "/cases/0/files: has no knowledgeIndex, a kind archivist/layout.json lists";
  refuses ~why:"has an example with a file of no kind" example_file
    (file_changed project (fun file ->
         { file with path = folder ^ "/notes.txt" }))
    (Printf.sprintf
       "/cases/0/files/%d/path: is of no kind archivist/layout.json lists"
       project);
  refuses ~why:"lists two kinds of file that one file may be of" example_file
    (kinds_of_file (fun files ->
         {
           files with
           knowledge_index =
             {
               files.knowledge_index with
               path = folder ^ "/stack/{inferenceName}.yaml";
             };
         }))
    (Printf.sprintf
       "/cases/0/files/%d/path: is of more than one kind archivist/layout.json \
        lists: knowledgeBase, knowledgeIndex"
       (numbered listed.files.knowledge_base.path));
  refuses ~why:"has an example with two files at one path" example_file
    (files_changed (fun files -> files @ [ List.nth files project ]))
    (Printf.sprintf "/cases/0/files/%d/path: is another's too"
       (List.length files));
  refuses ~why:"has an example whose YAML is not the value beside it"
    example_file
    (text_changed project (replaced "sync: false" "sync: true"))
    (Printf.sprintf "/cases/0/files/%d/text: is not its value, as YAML" project);
  refuses ~why:"has an example whose YAML is beside no value" example_file
    (file_changed project (fun file -> { file with value = None }))
    (Printf.sprintf
       "/cases/0/files/%d: is YAML, and does not say what it reads as" project);
  refuses ~why:"has an example whose document its schema refuses" example_file
    (file_changed project (fun file ->
         { file with value = Some (`Assoc [ ("git", `Assoc []) ]) }))
    (Printf.sprintf
       "/cases/0/files/%d/value: is not as projectFile has it: lacks project"
       project);
  refuses ~why:"has an example whose event is numbered otherwise" example_file
    (text_changed vocabulary
       (replaced "\"sequenceNumber\":3}" "\"sequenceNumber\":4}"))
    (Printf.sprintf "/cases/0/files/%d/text: line 3 is not numbered 3"
       vocabulary);
  refuses ~why:"has an example whose event is not compact" example_file
    (text_changed vocabulary (replaced "\"version\":1" "\"version\": 1"))
    (Printf.sprintf "/cases/0/files/%d/text: line 1 is not compact JSON"
       vocabulary);
  refuses ~why:"has an example whose last event ends no line" example_file
    (text_changed vocabulary (fun text ->
         String.sub text 0 (String.length text - 1)))
    (Printf.sprintf "/cases/0/files/%d/text: does not end with a newline"
       vocabulary);
  refuses ~why:"has an example with an event no channel records" example_file
    (text_changed vocabulary
       (replaced "frame:entity-type-added" "frame:entity-type-lost"))
    (Printf.sprintf
       "/cases/0/files/%d/text/line 1/type: names no recorded event" vocabulary);
  refuses ~why:"has an example without one of the recorded events" example_file
    (files_changed
       (List.filter (fun (file : Tables.Archivist_example_cases.files_item) ->
            Re.execp (Re.compile (Re.str "yield:cloned")) file.text = false)))
    "/cases/0/files: has no yield:cloned, which bus/registry.json records";
  refuses ~why:"has an example without one of the kinds of derived file"
    example_file
    (example (fun example ->
         {
           example with
           derived =
             List.filter
               (fun (file : Tables.Archivist_example_cases.derived_item) ->
                 file.path <> spec.tables.archivist_derived.files.profiles.path)
               example.derived;
         }))
    "/cases/0/derived: has no profiles, a kind archivist/derived.json lists";
  let backwards = function
    | `Assoc [ (name, `Assoc profiles) ] ->
        `Assoc [ (name, `Assoc (List.rev profiles)) ]
    | _ -> failwith "the profiles are no object of one"
  in
  refuses ~why:"has an example whose profiles are in another order" example_file
    (example (fun example ->
         {
           example with
           derived =
             List.map
               (fun (file : Tables.Archivist_example_cases.derived_item) ->
                 if
                   file.path = spec.tables.archivist_derived.files.profiles.path
                 then { file with value = backwards file.value }
                 else file)
               example.derived;
         }))
    (Printf.sprintf
       "/cases/0/derived/%d/value/profiles: are not in the order of the DIDs' \
        bytes"
       (Option.get
          (List.find_index
             (fun (file : Tables.Archivist_example_cases.derived_item) ->
               file.path = spec.tables.archivist_derived.files.profiles.path)
             the_example.derived)));
  refuses ~why:"has an example with a derived file of another shape"
    example_file
    (example (fun example ->
         {
           example with
           derived =
             List.map
               (fun (file : Tables.Archivist_example_cases.derived_item) ->
                 if
                   file.path = spec.tables.archivist_derived.files.profiles.path
                 then { file with value = `Assoc [] }
                 else file)
               example.derived;
         }))
    (Printf.sprintf
       "/cases/0/derived/%d/value: is not as profiles has it: lacks profiles"
       (Option.get
          (List.find_index
             (fun (file : Tables.Archivist_example_cases.derived_item) ->
               file.path = spec.tables.archivist_derived.files.profiles.path)
             the_example.derived)));
  refuses ~why:"has an example whose content is in the folder" example_file
    (example (fun example ->
         {
           example with
           content =
             [ { path = folder ^ "/config.yaml"; text = text_of project } ];
         }))
    "/cases/0/content/0/path: is in the knowledge base's folder, and not in \
     /files";
  refuses ~why:"has an example whose conversation is none" example_file
    (example (fun example ->
         {
           example with
           conversations =
             List.map
               (fun (c : Tables.Archivist_example_cases.conversations_item) ->
                 { c with conversation = `Assoc [] })
               example.conversations;
         }))
    "/cases/0/conversations/0/conversation: is not as Conversation has it: \
     lacks conversationId";
  let stream_name = "archivist/ArchivistStreamName.json" in
  let pattern =
    match List.assoc stream_name spec.schemas with
    | Schema.Schema { pattern = Some pattern; _ } -> pattern
    | _ -> failwith "a stream's name has no pattern"
  in
  refuses ~why:"takes a stream's name the layout does not give" stream_name
    (schema stream_name (fun s -> { s with pattern = Some "^\\S+$" }))
    ("/pattern: is not the names archivist/layout.json gives the streams, each \
      id by its own pattern: " ^ pattern);
  let archivist_paths change (spec : Spec.t) =
    {
      spec with
      archivist = { spec.archivist with paths = change spec.archivist.paths };
    }
  in
  refuses ~why:"cannot read a kind of stream" "archivist/openapi.json"
    (archivist_paths (rekey ~from:"/events/vocabulary" ~onto:"/events/words"))
    "/paths: has no /events/vocabulary, where a stream archivist/layout.json \
     names is read";
  refuses ~why:"reads a stream the layout does not name"
    "archivist/openapi.json"
    (archivist_paths (fun paths ->
         paths @ [ ("/events/dreams", List.assoc "/events/vocabulary" paths) ]))
    "/paths/~1events~1dreams: reads no stream archivist/layout.json names";
  let link_cases change =
    tables (fun (t : Tables.t) ->
        {
          t with
          identifiers_link_cases =
            {
              t.identifiers_link_cases with
              links = change t.identifiers_link_cases.links;
            };
        })
  in
  let of_the_vocabulary (link : Tables.Identifiers_link_cases.links_item) =
    link.names = Vocabulary
  in
  refuses ~why:"links to what a stream is of by another name than the stream's"
    "identifiers/link-cases.json"
    (link_cases
       (List.map (fun link ->
            if of_the_vocabulary link then
              {
                link with
                link = "xyno:did:web:example.org/words";
                knowledge_base = "did:web:example.org";
              }
            else link)))
    (Printf.sprintf
       "/links/%d/link: is not the link archivist/layout.json makes of what it \
        names: xyno:did:web:example.org/vocabulary"
       (Option.get
          (List.find_index of_the_vocabulary
             spec.tables.identifiers_link_cases.links)));
  refuses ~why:"states no link to what a kind of stream is of"
    "identifiers/link-cases.json"
    (link_cases (List.filter (fun link -> not (of_the_vocabulary link))))
    "/links: has none of the kind vocabulary, which archivist/layout.json \
     names the streams of";
  let folded change =
    tables (fun (t : Tables.t) ->
        { t with weaver_folded = change t.weaver_folded })
  in
  refuses ~why:"has the Weaver fold an event of a stream it does not follow"
    "weaver/folded.json"
    (folded (fun f ->
         { f with events = nth 0 (fun _ -> "principal:profiled") f.events }))
    "/events/0: principal:profiled is in a stream of the kind principal, which \
     /follows does not name";
  refuses ~why:"has the Weaver follow streams with nothing to fold"
    "weaver/folded.json"
    (folded (fun f -> { f with follows = f.follows @ [ Vocabulary ] }))
    "/follows/2: names vocabulary, and no event of /events is in a stream of \
     that kind";
  refuses ~why:"has the Smelter apply an event of a stream it does not follow"
    "smelter/applied.json"
    (tables (fun (t : Tables.t) ->
         {
           t with
           smelter_applied =
             {
               t.smelter_applied with
               events =
                 nth 0
                   (fun _ -> "frame:tag-schema-added")
                   t.smelter_applied.events;
             };
         }))
    "/events/0: frame:tag-schema-added is in a stream of the kind vocabulary, \
     which /follows does not name";
  let follow_case index change =
    tables (fun (t : Tables.t) ->
        {
          t with
          follower_follow_cases =
            {
              t.follower_follow_cases with
              cases = nth index change t.follower_follow_cases.cases;
            };
        })
  in
  refuses ~why:"gives a follower a log with another kind's event in it"
    "follower/follow-cases.json"
    (follow_case 0 (fun case ->
         { case with record = [ ("vocabulary", [ "mark:added" ]) ] }))
    "/cases/0/record/vocabulary/0: mark:added is no event of a stream of the \
     kind vocabulary";
  refuses ~why:"records an event in another kind's log"
    "follower/follow-cases.json"
    (follow_case 0 (fun case ->
         {
           case with
           steps =
             [
               Record
                 { record = { log = "resources/r1"; type_ = "smelt:settled" } };
             ];
         }))
    "/cases/0/steps/0/record/type: smelt:settled is no event of a stream of \
     the kind resource";
  if !asserted_on_the_model <> classified_on_the_model then (
    Printf.eprintf
      "The census asserts %d refusals on the model, and %d cases are \
       classified to be asserted there\n"
      !asserted_on_the_model classified_on_the_model;
    incr failures);
  if !failures > 0 then exit 1;
  print_endline
    "The model, as definitions/ writes it, refuses itself changed, with a \
     dangling reference, a schema without its dialect or its $id, an $id \
     within a file or twice, a schema named by its path, a file or a directory \
     misnamed, a service's area with none of its schemas, a missing path item, \
     a schema without its table, a value its schema refuses, a component the \
     gateway does not list, a service's schema it lists, a gateway route or a \
     component that refers into a service's area, Archivist's own schema among \
     the components, a client surface case whose arguments are not its \
     method's parameters, a method that cannot say what its request may, a \
     reply's list neither bounded nor named, an offset whose unit is unsaid, a \
     job protocol that disagrees with itself, an Archivist stated short, a \
     graph schema that names what neither it nor the codec holds, an id \
     nothing checks, a client type that disagrees with what restates it, a \
     control schema named by other than its $id, a retry row its rule's sets \
     disagree with, a base64 case RFC 4648 disagrees with, a media type worded \
     in no vocabulary or annotated in no viewer, an SVG sized otherwise than \
     CSS sizes it, a channel a service follows or applies that the registry \
     lacks or records otherwise than its table says, an event given a Weaver \
     that no record holds, a service's own row of a message every service \
     logs, a fact logged by a name the logger writes itself, an inference \
     provider whose key is unsaid, two inference providers called one name, a \
     driver case whose provider, model, failure or log row nothing states, \
     that says twice or not at all what came of it, whose askings its waits do \
     not part, that states a date and not which, whose most wait is less than \
     its least, or that is counted as no generation is, a span of a recording \
     or a rectangle of a PDF read or written otherwise than its rule, a shape \
     case its schema disagrees with, a server URL its variables disagree with, \
     a malformed or ambiguous path, a path parameter undeclared or unnamed, a \
     parameter or an operationId twice, a response keyed by no status, an \
     operation without the 2xx or the 4xx it owes, a timing overridden where \
     nothing is or where another is, an integer with no maximum or one past \
     2^53 - 1, a header of an answer's that no page on another origin could \
     read, a kind of file in a knowledge base's folder whose path, shard, \
     encoding or stream the rest of the layout disagrees with, an example of a \
     knowledge base that has a file of no kind or of two, lacks a kind or a \
     recorded event, or holds what a kind's schema refuses, a stream that what \
     each event changes is held to and that is none the record can hold, a \
     command that what is accepted is held to and that nobody can send, or \
     that comes to what is never recorded or refused of it, or a protocol fact \
     left to the code; and it reads each value as the type its schema states"
