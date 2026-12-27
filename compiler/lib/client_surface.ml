(* client/surface.json's cases against their methods' parameters: a method
   takes each parameter once, and each case gives it nothing it does not take,
   everything it requires, and each argument as its parameter's schema says,
   or null where the parameter is absent, with each [{"$fixture": name}] read
   as the table's fixture of that name.

   And each method's [returns] against its shape: a [signal] or [count]
   returns null, its shape saying all it gives; a promise may return null,
   resolving with nothing; any other shape gives a value. An [events] method
   returns the schema bus/registry.json states for the channel it observes.

   And each case's [answers]: a response the result of its method's request
   carries, or null where the result carries none.

   And what a caller did it with: a method whose request or emit may state an
   instrument (bus/registry.json's [instrument]) takes one, last, which a
   caller may leave unsaid, and no other method sent as either does.

   And each module constant's [names]: each of [repliesOf] is an operation of
   bus/registry.json, by its request, and each of [channels] a channel it
   states.

   And each [record] a worker's handed names: a client type of client/types,
   whose properties are, in its order, the handed's first members, none of
   which takes anything.

   And each member's [gives] against its handed's record, its [takes] and
   itself; each type parameter against the unit that declares it, each
   reference to a client type against the type parameters it is generic over,
   and each schema a value decides against the member that decides it; and
   each [expect] of client/state-units.json against the [gives] of the
   members it names; and each [answer] there against what bus/registry.json
   states of the operation it names. *)

let file = "client/surface.json"
let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token
let refusal pointer message = { Decode.file; pointer; message }
let indexed items = List.mapi (fun index item -> (index, item)) items

let name : Tables.Client_surface.parameters_item -> string = function
  | Value { parameter; _ } | Callback { parameter; _ } | Handed { parameter; _ }
    ->
      parameter

(* A schema of the surface's as the JSON Schema it is: a reference, or a
   scalar of [type_]. *)
let referring reference =
  Schema.Schema { Schema.empty with ref_ = Some reference }

let scalar type_ ~minimum ~maximum ~format ~description =
  Schema.Schema
    {
      Schema.empty with
      type_ = Some [ type_ ];
      minimum = Option.map Float.of_int minimum;
      maximum = Option.map Float.of_int maximum;
      format = Option.map (fun () -> Schema.Date_time) format;
      description = Some description;
    }

(* The JSON Schema a schema of the surface is: a reference that gives no type
   arguments, or a scalar. A reference that gives them, a type parameter and a
   value its method decides are the client's own, and none. *)
let json_schema : Tables.Client_surface.schema -> Schema.t option = function
  | Reference { ref = reference; type_arguments = None } ->
      Some (referring reference)
  | Reference { ref = _; type_arguments = Some _ }
  | Type_parameter _ | Decided _ ->
      None
  | Scalar { type_; minimum; maximum; format; description } ->
      Some
        (scalar
           (match type_ with
           | Integer -> Schema.Integer
           | String -> Schema.String
           | Boolean -> Schema.Boolean)
           ~minimum ~maximum ~format ~description)

(* Each JSON Schema [surface] states, with its pointer in [file]: each
   parameter's, each return's, and what each member gives. Every record is
   matched whole, so a field the surface gains stops the build here. *)
let schemas (surface : Tables.Client_surface.t) =
  let open Tables.Client_surface in
  let each at f items =
    List.concat (List.mapi (fun i item -> f (at / string_of_int i) item) items)
  in
  let schema at s =
    Option.to_list (Option.map (fun s -> (at, s)) (json_schema s))
  in
  let stated at = Option.fold ~none:[] ~some:(schema at) in
  let parameter at : parameters_item -> _ = function
    | Value { parameter = _; schema = s; required = _; absent = _; refused = _ }
      ->
        stated (at / "schema") s
    | Callback { parameter = _; calls; required = _; returns } ->
        schema (at / "calls") calls @ stated (at / "returns") returns
    | Handed { parameter = _; handed = _; schema = s } ->
        schema (at / "schema") s
  in
  let returned at : returns -> _ = function
    | Reference r -> schema at (Reference r)
    | Scalar s -> schema at (Scalar s)
    | Type_parameter p -> schema at (Type_parameter p)
    | Decided d -> schema at (Decided d)
    | Stream { stream; refused = _ } -> schema (at / "stream") stream
    | Items { list } -> schema (at / "list") list
    | Handed _ | Function _ -> []
  in
  let gives at : gives -> _ = function
    | Value { schema = s; absent = _ } | Watched { schema = s; absent = _ } ->
        stated (at / "schema") s
    | Stream { schema = s } -> stated (at / "schema") s
    | Settles | Cancels -> []
    | Function { signature } ->
        Option.fold ~none:[]
          ~some:(fun { parameters; returns; absent = _ } ->
            each (at / "signature" / "parameters") parameter parameters
            @ Option.fold ~none:[]
                ~some:(returned (at / "signature" / "returns"))
                returns)
          signature
  in
  let {
    comment = _;
    shapes = _;
    via = _;
    fixtures = _;
    namespaces;
    worker;
    state_units;
    wire = { docs = _; made = _; members = wire_members };
    storage = _;
    modules = _;
    clock = _;
  } =
    surface
  in
  each ("" / "namespaces")
    (fun at ({ namespace = _; docs = _; methods } : namespaces_item) ->
      each (at / "methods")
        (fun at
             ({
                method_ = _;
                shape = _;
                via = _;
                parameters;
                returns;
                cases = _;
              } :
               methods_item) ->
          each (at / "parameters") parameter parameters
          @ stated (at / "returns") returns)
        methods)
    namespaces
  @ each ("" / "worker")
      (fun at ({ handed = _; docs = _; record = _; members } : worker_item) ->
        each (at / "members")
          (fun at
               ({ member = _; named = _; takes = _; gives = g } : members_item)
             -> gives (at / "gives") g)
          members)
      worker
  @ each ("" / "stateUnits")
      (fun at
           ({
              unit = _;
              docs = _;
              made = _;
              made_by = _;
              type_parameters = _;
              members;
            } :
             state_units_item) ->
        each (at / "members")
          (fun at ({ member = _; gives = g } : item_members_item) ->
            gives (at / "gives") g)
          members)
      state_units
  @ each
      ("" / "wire" / "members")
      (fun at ({ member = _; gives = g } : wire_members_item) ->
        gives (at / "gives") g)
      wire_members

(* [value], at [at] in [file], with each [{"$fixture": name}] read as the
   fixture of that name in [fixtures], and each fixture a fixture names read
   in turn. A fixture that names itself, through others or not, is refused. *)
let with_fixtures ~file fixtures at (value : Yojson.Safe.t) =
  let refused at message = { Decode.file; pointer = at; message } in
  let rec read ~naming at (value : Yojson.Safe.t) =
    match value with
    | `Assoc [ ("$fixture", `String fixture) ] when List.mem fixture naming ->
        ( value,
          [
            refused at
              (Printf.sprintf "names the fixture %s, which names itself" fixture);
          ] )
    | `Assoc [ ("$fixture", `String fixture) ] -> (
        match Decode.at_pointer ("" / fixture) fixtures with
        | Some found -> read ~naming:(fixture :: naming) at found
        | None ->
            ( value,
              [
                refused at
                  (Printf.sprintf
                     "names the fixture %s, which the table has not" fixture);
              ] ))
    | `Assoc members ->
        let members, refusals =
          List.split
            (List.map
               (fun (key, member) ->
                 let member, refusals = read ~naming (at / key) member in
                 ((key, member), refusals))
               members)
        in
        (`Assoc members, List.concat refusals)
    | `List items ->
        let items, refusals =
          List.split
            (List.map
               (fun (index, item) ->
                 read ~naming (at / string_of_int index) item)
               (indexed items))
        in
        (`List items, List.concat refusals)
    | other -> (other, [])
  in
  read ~naming:[] at value

(* The method at [at], which a caller calls as [called]. *)
let method_refusals ~ids ~codes ~schema_at ~fixtures ~at ~called
    (method_ : Tables.Client_surface.methods_item) =
  let parameters = indexed method_.parameters in
  let twice =
    List.filter_map
      (fun (k, parameter) ->
        if
          List.exists
            (fun (j, other) -> j < k && name other = name parameter)
            parameters
        then
          Some
            (refusal
               (at / "parameters" / string_of_int k)
               (Printf.sprintf "names %s, which %s takes already"
                  (name parameter) called))
        else None)
      parameters
  in
  let argument args_at (key, value) =
    let at_argument = args_at / key in
    match
      List.find_opt (fun (_, parameter) -> name parameter = key) parameters
    with
    | None ->
        [ refusal at_argument (Printf.sprintf "is no parameter of %s" called) ]
    | Some (_, Callback _) ->
        [ refusal at_argument "is a callback, which a case cannot give" ]
    | Some (_, Value { schema = None; _ }) ->
        [ refusal at_argument "is the SDK's own, which a case cannot give" ]
    | Some (_, Value { absent = Some true; _ }) when value = `Null -> []
    | Some (k, (Value _ | Handed _)) -> (
        let value, unnamed = with_fixtures ~file fixtures at_argument value in
        let place : Validate.place =
          { file; pointer = at / "parameters" / string_of_int k / "schema" }
        in
        unnamed
        @
        match schema_at place with
        | None -> [ refusal place.pointer "is no schema the compiler can read" ]
        | Some schema ->
            List.map
              (fun (pointer, message) -> refusal pointer message)
              (Validate.errors ids ~codes schema_at schema value at_argument))
  in
  let case (c, (case : Tables.Client_surface.cases_item)) =
    let args_at = at / "cases" / string_of_int c / "args" in
    match case.args with
    | `Assoc args ->
        List.filter_map
          (fun (parameter : Tables.Client_surface.parameters_item) ->
            match parameter with
            | Value { parameter; required = true; _ }
              when not (List.mem_assoc parameter args) ->
                Some
                  (refusal args_at
                     (Printf.sprintf "lacks %s, which %s requires" parameter
                        called))
            | Handed { parameter; _ } when not (List.mem_assoc parameter args)
              ->
                Some
                  (refusal args_at
                     (Printf.sprintf "lacks %s, which %s requires" parameter
                        called))
            | _ -> None)
          method_.parameters
        @ List.concat_map (argument args_at) args
    | _ -> [ refusal args_at "is no object of arguments" ]
  in
  let own =
    List.filter_map
      (fun (k, (parameter : Tables.Client_surface.parameters_item)) ->
        match parameter with
        | Value { schema = None; _ } ->
            Some
              (refusal
                 (at / "parameters" / string_of_int k)
                 "states no schema, and a method takes only what Protocol \
                  states")
        | _ -> None)
      parameters
  in
  twice @ own @ List.concat_map case (indexed method_.cases)

(* The schema the registry states for [name], by its [$id]. *)
let channel_schema (registry : Tables.Bus_registry.t) name =
  List.find_map
    (fun (c : Tables.Bus_registry.channels_item) ->
      match c with
      | Schema { channel; schema; _ } when channel = name ->
          Some (Decode.base ^ schema ^ ".json")
      | _ -> None)
    registry.channels

let returns_refusals ~registry ~at ~called
    (method_ : Tables.Client_surface.methods_item) =
  let via_at = at / "via" and at = at / "returns" in
  let shape = Tables.Client_surface.shape_value method_.shape in
  match (method_.shape, method_.returns) with
  | (Signal | Count), Some _ ->
      [
        refusal at
          (Printf.sprintf
             "is a value, and %s is a %s, whose shape says all it gives: it \
              returns null"
             called shape);
      ]
  | (Stream | Delegation | Upload | Cache | Events | Claims), None ->
      [
        refusal at
          (Printf.sprintf "is null, and %s is a %s, which gives a value" called
             shape);
      ]
  | Events, Some returned -> (
      let observed =
        match method_.via with
        | Observes { observes } -> Some observes
        | _ -> None
      in
      match (Option.bind observed (channel_schema registry), returned) with
      | Some stated, Reference { ref = { target; _ } } when target = stated ->
          []
      | Some stated, _ ->
          [
            refusal at
              (Printf.sprintf
                 "is not %s, the schema bus/registry.json states for the \
                  channel %s observes"
                 stated called);
          ]
      | None, _ ->
          [
            refusal via_at
              (Printf.sprintf
                 "names no channel bus/registry.json states a schema for, so \
                  what %s returns is unstated"
                 called);
          ])
  | _ -> []

(* The schema a payload of [name] is held to, by its [$id]. *)
let validated_by (registry : Tables.Bus_registry.t) name =
  List.find_map
    (fun (c : Tables.Bus_registry.channels_item) ->
      match c with
      | Schema { channel; validate = Some schema; _ } when channel = name ->
          Some (Decode.base ^ schema ^ ".json")
      | _ -> None)
    registry.channels

let field name = function
  | `Assoc members -> List.assoc_opt name members
  | _ -> None

let items = function Some (`List items) -> items | _ -> []

let text name json =
  match field name json with Some (`String s) -> Some s | _ -> None

(* The schemas whose [instrument] a caller of what sends [request] may state:
   its own, or, where it is one of several, each of theirs. *)
let instruments ~read_json registry request =
  let stated_by id =
    let kinds =
      Option.bind
        (read_json
           (Places.components
           ^ String.sub id
               (String.length Decode.base)
               (String.length id - String.length Decode.base)))
        (field "oneOf")
      |> items
      |> List.filter_map (text "$ref")
    in
    if kinds = [] then [ id ] else kinds
  in
  Option.fold ~none:[] ~some:stated_by (validated_by registry request)

let instrument_refusals ~read_json ~(registry : Tables.Bus_registry.t) ~at
    ~called (method_ : Tables.Client_surface.methods_item) =
  let at = at / "parameters" in
  let { Tables.Bus_registry.field; takes; _ } = registry.instrument in
  let stated =
    List.find_opt
      (fun (_, parameter) -> name parameter = field)
      (indexed method_.parameters)
  in
  match method_.via with
  | Request { request } | Emit { emit = request } -> (
      match (List.mem request takes, stated) with
      | false, None -> []
      | false, Some (k, _) ->
          [
            refusal
              (at / string_of_int k)
              (Printf.sprintf
                 "is the instrument, and %s, which %s sends, takes none" request
                 called);
          ]
      | true, None ->
          [
            refusal at
              (Printf.sprintf
                 "lack %s: %s, which %s sends, takes an instrument, and its \
                  caller is to be able to state one"
                 field request called);
          ]
      | true, Some (k, _) when k < List.length method_.parameters - 1 ->
          [
            refusal
              (at / string_of_int k)
              (Printf.sprintf
                 "is the instrument, and not the last thing %s takes" called);
          ]
      | true, Some (k, parameter) -> (
          let its_own =
            List.map
              (fun schema -> schema ^ "#/properties/" ^ field)
              (instruments ~read_json registry request)
          in
          match parameter with
          | Value
              {
                required = false;
                absent = None;
                schema =
                  Some
                    (Reference { ref = { target; _ }; type_arguments = None });
                _;
              }
            when List.mem target its_own ->
              []
          | _ ->
              [
                refusal
                  (at / string_of_int k)
                  (Printf.sprintf
                     "is the instrument, and not as %s has it: %s, which a \
                      caller may leave out"
                     request
                     (if its_own = [] then "no schema"
                      else String.concat " or " its_own));
              ]))
  | _ -> []

(* What a constant's [names] names that bus/registry.json does not state. *)
let names_refusals ~registry_json surface =
  let texts value =
    List.filter_map (function `String s -> Some s | _ -> None) (items value)
  in
  let operations =
    List.filter_map
      (fun op ->
        match field "request" op with Some (`String s) -> Some s | _ -> None)
      (items (field "operations" registry_json))
  in
  let channels =
    List.filter_map
      (fun c ->
        match field "channel" c with Some (`String s) -> Some s | _ -> None)
      (items (field "channels" registry_json))
  in
  List.concat_map
    (fun (i, module_) ->
      List.concat_map
        (fun (j, member) ->
          match field "names" member with
          | None -> []
          | Some names ->
              let at =
                "" / "modules" / string_of_int i / "members" / string_of_int j
                / "names"
              in
              List.filter_map
                (fun operation ->
                  if List.mem operation operations then None
                  else
                    Some
                      (refusal (at / "repliesOf")
                         (Printf.sprintf
                            "names %s, which is no operation of \
                             bus/registry.json"
                            operation)))
                (texts (field "repliesOf" names))
              @ List.filter_map
                  (fun channel ->
                    if List.mem channel channels then None
                    else
                      Some
                        (refusal (at / "channels")
                           (Printf.sprintf
                              "names %s, which is no channel of \
                               bus/registry.json"
                              channel)))
                  (texts (field "channels" names)))
        (indexed (items (field "members" module_))))
    (indexed (items (field "modules" surface)))

(* How a handed is not what the [record] it names says it is. *)
let record_refusals ~read_json surface =
  List.concat_map
    (fun (i, handed) ->
      match field "record" handed with
      | Some (`String record) -> (
          let at = "" / "worker" / string_of_int i / "record" in
          match read_json ("client/types/" ^ record ^ ".json") with
          | None ->
              [
                refusal at
                  (Printf.sprintf "names %s, which is no client type" record);
              ]
          | Some json ->
              let properties =
                match field "properties" json with
                | Some (`Assoc members) -> List.map fst members
                | _ -> []
              in
              let first =
                List.filteri
                  (fun j _ -> j < List.length properties)
                  (items (field "members" handed))
              in
              if
                List.filter_map
                  (fun member ->
                    match field "member" member with
                    | Some (`String name) -> Some name
                    | _ -> None)
                  first
                = properties
                && List.for_all
                     (fun member -> field "takes" member = None)
                     first
              then []
              else
                [
                  refusal at
                    (Printf.sprintf
                       "names %s, whose properties are not, in its order, the \
                        first members, taking nothing"
                       record);
                ])
      | _ -> [])
    (indexed (items (field "worker" surface)))

let named name rows =
  List.find_opt (fun (_, row) -> text "member" row = Some name) rows

(* How a member's [gives] is not what the rest of the surface says of it: a
   member of its handed's [record] is a value of the record's property, a
   member that [takes] what a verb takes is a function one of whose
   parameters is decided in its takes, and a function that may return
   nothing returns something when it does; one
   that returns a handed names one of [worker]'s, and one that returns a
   function names a function beside it that returns no function. *)
let gives_refusals ~read_json surface =
  let handeds =
    List.filter_map (text "handed") (items (field "worker" surface))
  in
  let member_refusals ~record ~siblings place (j, member) =
    let at = place / string_of_int j / "gives" in
    let gives = field "gives" member in
    let of_record =
      match (record, text "member" member) with
      | Some (record, properties), Some name when List.mem name properties ->
          let expected =
            `Assoc
              [
                ("form", `String "value");
                ( "schema",
                  `Assoc
                    [
                      ( "$ref",
                        `String
                          (Decode.base ^ record ^ ".json#/properties/" ^ name)
                      );
                    ] );
              ]
          in
          if gives = Some expected then []
          else
            [
              refusal at
                (Printf.sprintf "is not %s, what %s's %s is"
                   (Yojson.Safe.to_string expected)
                   record name);
            ]
      | _ -> []
    in
    let taking =
      let decided held =
        Option.bind (field "schema" held) (field "decided") <> None
      in
      let form = Option.bind gives (text "form") in
      if
        field "takes" member <> None
        && not
             (form = Some "function"
              && List.exists decided
                   (items
                      (Option.bind
                         (Option.bind gives (field "signature"))
                         (field "parameters")))
             || form = Some "value"
                && Option.fold ~none:false ~some:decided gives)
      then
        [
          refusal at
            "is neither a function one of whose parameters is decided in its \
             takes nor a value decided in them, and the member takes what a \
             verb takes";
        ]
      else []
    in
    let returned =
      match gives with
      | Some gives when text "form" gives = Some "function" -> (
          let at = at / "signature" in
          let signature = field "signature" gives in
          let returns = Option.bind signature (field "returns") in
          (match (Option.bind signature (field "absent"), returns) with
            | Some (`Bool true), (None | Some `Null) ->
                [
                  refusal (at / "absent")
                    "says it may return nothing, and it returns nothing at \
                     all: a function that may return nothing returns something \
                     when it does";
                ]
            | _ -> [])
          @
          match returns with
          | Some (`Assoc [ ("handed", `String handed) ])
            when not (List.mem handed handeds) ->
              [
                refusal
                  (at / "returns" / "handed")
                  (Printf.sprintf "names %s, which is no handed of worker"
                     handed);
              ]
          | Some (`Assoc [ ("function", `String name) ]) -> (
              match named name siblings with
              | Some (_, sibling) -> (
                  let sibling_gives = field "gives" sibling in
                  match
                    ( Option.bind sibling_gives (text "form"),
                      Option.bind
                        (Option.bind sibling_gives (field "signature"))
                        (field "returns") )
                  with
                  | Some "function", Some (`Assoc [ ("function", _) ]) ->
                      [
                        refusal
                          (at / "returns" / "function")
                          (Printf.sprintf
                             "names %s, which returns a function itself" name);
                      ]
                  | Some "function", _ -> []
                  | _ ->
                      [
                        refusal
                          (at / "returns" / "function")
                          (Printf.sprintf "names %s, which is no function" name);
                      ])
              | None ->
                  [
                    refusal
                      (at / "returns" / "function")
                      (Printf.sprintf "names %s, which is no member beside it"
                         name);
                  ])
          | _ -> [])
      | _ -> []
    in
    of_record @ taking @ returned
  in
  let members ~record place row =
    let siblings = indexed (items (field "members" row)) in
    List.concat_map (member_refusals ~record ~siblings place) siblings
  in
  List.concat_map
    (fun (i, handed) ->
      let record =
        Option.bind (text "record" handed) (fun record ->
            match read_json ("client/types/" ^ record ^ ".json") with
            | Some json -> (
                match field "properties" json with
                | Some (`Assoc properties) ->
                    Some (record, List.map fst properties)
                | _ -> None)
            | None -> None)
      in
      members ~record ("" / "worker" / string_of_int i / "members") handed)
    (indexed (items (field "worker" surface)))
  @ List.concat_map
      (fun (i, unit) ->
        members ~record:None
          ("" / "stateUnits" / string_of_int i / "members")
          unit)
      (indexed (items (field "stateUnits" surface)))
  @ Option.fold ~none:[]
      ~some:(members ~record:None ("" / "wire" / "members"))
      (field "wire" surface)

(* Every object in [json], by its pointer. *)
let rec objects at (json : Yojson.Safe.t) =
  match json with
  | `Assoc members ->
      (at, members)
      :: List.concat_map
           (fun (key, member) -> objects (at / key) member)
           members
  | `List items ->
      List.concat_map
        (fun (index, item) -> objects (at / string_of_int index) item)
        (indexed items)
  | _ -> []

let starts ~prefix text =
  String.length text >= String.length prefix
  && String.sub text 0 (String.length prefix) = prefix

let words list =
  Yojson.Safe.to_string (`List (List.map (fun word -> `String word) list))

(* How the surface's type parameters are not what their units declare: each
   [{"typeParameter": name}] is within a state unit's members, and names one
   its unit declares; each a unit declares, once, is named by one of its
   members; and a cache declares K, what a query is keyed by, and V, what it
   holds, as each method of shape [cache] binds them. *)
let type_parameter_refusals surface =
  let units = indexed (items (field "stateUnits" surface)) in
  let declared row =
    indexed (List.filter_map (text "name") (items (field "typeParameters" row)))
  in
  let named =
    List.filter_map
      (fun (pointer, members) ->
        match members with
        | [ ("typeParameter", `String name) ] -> Some (pointer, name)
        | _ -> None)
      (objects "" surface)
  in
  let unit_of pointer =
    List.find_opt
      (fun (u, _) ->
        starts
          ~prefix:(("" / "stateUnits" / string_of_int u / "members") ^ "/")
          pointer)
      units
  in
  List.filter_map
    (fun (pointer, name) ->
      match unit_of pointer with
      | None ->
          Some
            (refusal pointer
               (Printf.sprintf
                  "names the type parameter %s, and only a state unit's \
                   members name one, which their unit declares"
                  name))
      | Some (_, row) when List.mem name (List.map snd (declared row)) -> None
      | Some (_, row) ->
          Some
            (refusal pointer
               (Printf.sprintf
                  "names the type parameter %s, which %s does not declare" name
                  (Option.value ~default:"" (text "unit" row)))))
    named
  @ List.concat_map
      (fun (u, row) ->
        let unit_name = Option.value ~default:"" (text "unit" row) in
        let at = "" / "stateUnits" / string_of_int u / "typeParameters" in
        let names = declared row in
        let members_at = "" / "stateUnits" / string_of_int u / "members" in
        List.filter_map
          (fun (j, name) ->
            if List.exists (fun (k, other) -> k < j && other = name) names then
              Some
                (refusal
                   (at / string_of_int j)
                   (Printf.sprintf "declares %s twice" name))
            else if
              not
                (List.exists
                   (fun (pointer, used) ->
                     used = name && starts ~prefix:(members_at ^ "/") pointer)
                   named)
            then
              Some
                (refusal
                   (at / string_of_int j)
                   (Printf.sprintf
                      "declares %s, which none of %s's members names" name
                      unit_name))
            else None)
          names
        @
        if unit_name = "cache" && List.map snd names <> [ "K"; "V" ] then
          [
            refusal at
              (Printf.sprintf
                 "declares %s: a cache declares K, what a query is keyed by, \
                  and V, what it holds, in that order"
                 (words (List.map snd names)));
          ]
        else [])
      units

(* How a reference to a client type gives it other type arguments than the
   type parameters it is generic over: one each, by name, or none where it is
   generic over nothing. *)
let type_argument_refusals ~read_json surface =
  List.concat_map
    (fun (pointer, members) ->
      match List.assoc_opt "$ref" members with
      | Some (`String target)
        when starts ~prefix:Decode.base target
             && not (String.contains target '#') ->
          let name =
            Filename.remove_extension
              (String.sub target
                 (String.length Decode.base)
                 (String.length target - String.length Decode.base))
          in
          let declared =
            match read_json ("client/types/" ^ name ^ ".json") with
            | Some json ->
                List.filter_map
                  (function `String word -> Some word | _ -> None)
                  (items (field "x-xynolog-typeParameters" json))
            | None -> []
          in
          let given =
            match List.assoc_opt "typeArguments" members with
            | Some (`Assoc arguments) -> List.map fst arguments
            | _ -> []
          in
          if List.sort compare given = List.sort compare declared then []
          else
            [
              refusal pointer
                (Printf.sprintf
                   "gives %s the type arguments %s, and it is generic over %s"
                   name (words given) (words declared));
            ]
      | _ -> [])
    (objects "" surface)

(* The enum [schema] holds a value of, through each lone [$ref] it is. *)
let rec enum_of ~ids ~read_json ~file (schema : Yojson.Safe.t) =
  match schema with
  | `Assoc members when List.mem_assoc "enum" members ->
      Some
        (List.filter_map
           (function `String word -> Some word | _ -> None)
           (items (List.assoc_opt "enum" members)))
  | `Assoc (("$ref", `String target) :: _) ->
      let file, pointer = Decode.resolve ids { target; file; pointer = "" } in
      Option.bind (read_json file) (fun json ->
          Option.bind
            (Decode.at_pointer pointer json)
            (enum_of ~ids ~read_json ~file))
  | _ -> None

(* The function [pointer] is within the [gives] of: the members beside it,
   the member, its pointer, and the tokens after [gives]. *)
let within_function surface pointer =
  let member_of members j rest at =
    let siblings = indexed (items members) in
    Option.bind (int_of_string_opt j) (fun j ->
        Option.map
          (fun member -> (siblings, member, at, rest))
          (List.assoc_opt j siblings))
  in
  match String.split_on_char '/' pointer with
  | ""
    :: (("worker" | "stateUnits") as area)
    :: i :: "members" :: j :: "gives" :: rest ->
      Option.bind (int_of_string_opt i) (fun i ->
          Option.bind
            (List.nth_opt (items (field area surface)) i)
            (fun row ->
              member_of (field "members" row) j rest
                ("" / area / string_of_int i / "members" / j)))
  | "" :: "wire" :: "members" :: j :: "gives" :: rest ->
      Option.bind (field "wire" surface) (fun wire ->
          member_of (field "members" wire) j rest ("" / "wire" / "members" / j))
  | _ -> None

(* How a [{"decided": …}] is not decided. It is what a function takes or
   returns, or what a value holds. Decided by a member beside the function or
   the value, in [takes]: the member
   holds an enum's value, and the function's [takes] states each of the
   enum's values once, in its order. Decided by another parameter of the
   function, in bus/registry.json: in [channels] the parameter names a
   channel, and in [request] or [result] an operation. *)
let decided_refusals ~ids ~read_json surface =
  let channel_names =
    List.map
      (fun name -> Decode.base ^ name ^ ".json")
      [ "ChannelName"; "UnscopedChannelName"; "ScopedChannelName" ]
  in
  let operation_name = Decode.base ^ "OperationName.json" in
  List.concat_map
    (fun (pointer, members) ->
      match members with
      | [ ("decided", decided) ] -> (
          let by = field "by" decided in
          let in_ = Option.value ~default:"" (text "in" decided) in
          let by_at = pointer / "decided" / "by" in
          let in_at = pointer / "decided" / "in" in
          match within_function surface pointer with
          | Some
              ( siblings,
                member,
                member_at,
                ( "signature" :: (("parameters" | "returns") :: _ as rest)
                | ([ "schema" ] as rest) ) )
            when rest <> [ "schema" ]
                 || Option.bind (field "gives" member) (text "form")
                    = Some "value" -> (
              let member_name =
                Option.value ~default:"" (text "member" member)
              in
              match
                ( Option.bind by (text "member"),
                  Option.bind by (text "parameter"),
                  in_ )
              with
              | Some by, _, "takes" -> (
                  let by_at = by_at / "member" in
                  match (field "takes" member, named by siblings) with
                  | None, _ ->
                      [
                        refusal pointer
                          (Printf.sprintf
                             "is decided in takes, and %s states none"
                             member_name);
                      ]
                  | _, None ->
                      [
                        refusal by_at
                          (Printf.sprintf
                             "names %s, which is no member beside it" by);
                      ]
                  | Some takes, Some (_, sibling) -> (
                      match
                        Option.bind
                          (Option.bind (field "gives" sibling) (field "schema"))
                          (enum_of ~ids ~read_json ~file)
                      with
                      | None ->
                          [
                            refusal by_at
                              (Printf.sprintf
                                 "names %s, which holds no enum's value" by);
                          ]
                      | Some values ->
                          let stated =
                            match takes with
                            | `Assoc verbs -> List.map fst verbs
                            | _ -> []
                          in
                          if stated = values then []
                          else
                            [
                              refusal (member_at / "takes")
                                (Printf.sprintf
                                   "states %s, not, each once and in order, \
                                    the values of %s, %s"
                                   (words stated) by (words values));
                            ]))
              | Some _, _, _ ->
                  [
                    refusal in_at
                      (Printf.sprintf
                         "is %s, and a member beside the function decides only \
                          in takes"
                         in_);
                  ]
              | _, Some _, "takes" ->
                  [
                    refusal in_at
                      "is takes, and a parameter decides only in channels, \
                       request or result";
                  ]
              | _, Some by, _ -> (
                  let own =
                    match rest with
                    | "parameters" :: k :: _ -> int_of_string_opt k
                    | _ -> None
                  in
                  let parameters =
                    indexed
                      (items
                         (Option.bind
                            (Option.bind (field "gives" member)
                               (field "signature"))
                            (field "parameters")))
                  in
                  match
                    List.find_opt
                      (fun (k, parameter) ->
                        text "parameter" parameter = Some by && Some k <> own)
                      parameters
                  with
                  | None ->
                      [
                        refusal (by_at / "parameter")
                          (Printf.sprintf
                             "names %s, which is no other parameter of %s" by
                             member_name);
                      ]
                  | Some (_, parameter) ->
                      let names =
                        Option.bind (field "schema" parameter) (text "$ref")
                      in
                      let channels = in_ = "channels" in
                      let fits =
                        match names with
                        | Some target when channels ->
                            List.mem target channel_names
                        | Some target -> target = operation_name
                        | None -> false
                      in
                      if fits then []
                      else
                        [
                          refusal (by_at / "parameter")
                            (Printf.sprintf
                               "names %s, which is no %s: what is decided in \
                                %s is decided by %s"
                               by
                               (if channels then "channel's name"
                                else "operation's name")
                               in_
                               (if channels then
                                  "a ChannelName, an UnscopedChannelName or a \
                                   ScopedChannelName"
                                else "an OperationName"));
                        ])
              | _ -> [])
          | _ ->
              [
                refusal pointer
                  "is decided, and only what a function takes or returns, or \
                   what a value holds, is";
              ])
      | _ -> [])
    (objects "" surface)

(* How a stream's [refused] is not what a refused frame is given as: a
   FrameRefusal. *)
let refused_refusals surface =
  let frame_refusal = Decode.base ^ "FrameRefusal.json" in
  List.filter_map
    (fun (pointer, members) ->
      match
        (List.assoc_opt "stream" members, List.assoc_opt "refused" members)
      with
      | Some _, Some refused when text "$ref" refused <> Some frame_refusal ->
          Some
            (refusal (pointer / "refused")
               "is not FrameRefusal, which a refused frame is given as")
      | _ -> None)
    (objects "" surface)

(* Each [expect] of client/state-units.json against client/surface.json: a
   case's unit is a row of [stateUnits], each member it expects one of the
   row's, and each value what the member's [gives] holds, with each
   [{"$fixture": name}] read as the cases' fixture of that name. A member may
   hold null only where it may hold nothing; one whose [gives] names no
   schema holds the SDK's own (an error), which no schema checks, and a
   [{"$has": …}] states only some of what is held, so it is not checked
   whole. And each [invoke] against the [parameters] of the member it names,
   as a method's cases are against its own: nothing it does not take,
   everything it requires, and each argument as its parameter's schema says,
   or null where the parameter is absent. A function that states no
   parameters takes what no case can check. *)
let expect_refusals ~ids ~read_json ~schema_at surface =
  let codes = Codes_rules.codes ~read_json in
  let cases_file = "client/state-units.json" in
  let refuse pointer message = { Decode.file = cases_file; pointer; message } in
  match read_json cases_file with
  | None -> [ refuse "" "is missing: its expects are checked against it" ]
  | Some table -> (
      match field "fixtures" table with
      | None -> [ refuse "" "has no fixtures" ]
      | Some fixtures ->
          let units = indexed (items (field "stateUnits" surface)) in
          let held ~unit_name ~u at (m, member) value =
            let gives = field "gives" member in
            (* A reference with type arguments is checked against its client
               type, whose type parameters admit any value: what they are is
               the unit's maker's. *)
            let schema_place : Validate.place =
              match Option.bind gives (field "schema") with
              | Some (`Assoc members)
                when List.mem_assoc "typeArguments" members -> (
                  match List.assoc_opt "$ref" members with
                  | Some (`String target) ->
                      let file, pointer =
                        Decode.resolve ids { target; file; pointer = "" }
                      in
                      { file; pointer }
                  | _ -> { file; pointer = "" })
              | _ ->
                  {
                    file;
                    pointer =
                      "" / "stateUnits" / string_of_int u / "members"
                      / string_of_int m / "gives" / "schema";
                  }
            in
            let name = Option.value ~default:"" (text "member" member) in
            match
              ( Option.bind gives (text "form"),
                Option.bind gives (field "schema"),
                value )
            with
            | Some ("value" | "watched"), _, `Null ->
                if Option.bind gives (field "absent") = Some (`Bool true) then
                  []
                else
                  [
                    refuse at
                      (Printf.sprintf "is null, and %s's %s always holds one"
                         unit_name name);
                  ]
            | Some ("value" | "watched"), None, _ -> []
            | Some ("value" | "watched"), Some _, `Assoc [ ("$has", _) ] -> []
            | Some ("value" | "watched"), Some _, value -> (
                let value, unnamed =
                  with_fixtures ~file:cases_file fixtures at value
                in
                unnamed
                @
                match schema_at schema_place with
                | None ->
                    [
                      refusal schema_place.pointer
                        "is no schema the compiler can read";
                    ]
                | Some schema ->
                    List.map
                      (fun (pointer, message) -> refuse pointer message)
                      (Validate.errors ids ~codes schema_at schema value at))
            | _ ->
                [
                  refuse at
                    (Printf.sprintf
                       "is what %s's %s holds, and it holds nothing: what a \
                        unit holds is a value or a watched value"
                       unit_name name);
                ]
          in
          List.concat_map
            (fun (c, case) ->
              let case_at = "" / "cases" / string_of_int c in
              let unit_name = Option.value ~default:"" (text "unit" case) in
              match
                List.find_opt
                  (fun (_, row) -> text "unit" row = Some unit_name)
                  units
              with
              | None ->
                  [
                    refuse (case_at / "unit")
                      (Printf.sprintf
                         "names %s, which is no state unit of \
                          client/surface.json"
                         unit_name);
                  ]
              | Some (u, row) ->
                  let members = indexed (items (field "members" row)) in
                  let invoked at member_name args =
                    match named member_name members with
                    | None ->
                        [
                          refuse (at / "invoke")
                            (Printf.sprintf "names %s, which is no member of %s"
                               member_name unit_name);
                        ]
                    | Some (m, member) -> (
                        let called = unit_name ^ "." ^ member_name in
                        let parameters_at =
                          "" / "stateUnits" / string_of_int u / "members"
                          / string_of_int m / "gives" / "signature"
                          / "parameters"
                        in
                        let args_at = at / "args" in
                        match
                          ( Option.bind
                              (Option.bind (field "gives" member)
                                 (field "signature"))
                              (field "parameters"),
                            Option.value ~default:(`Assoc []) args )
                        with
                        | Some (`List parameters), `Assoc args ->
                            let parameters = indexed parameters in
                            let lacks =
                              List.filter_map
                                (fun (_, parameter) ->
                                  match
                                    ( text "parameter" parameter,
                                      field "required" parameter )
                                  with
                                  | Some p, Some (`Bool true)
                                    when not (List.mem_assoc p args) ->
                                      Some
                                        (refuse args_at
                                           (Printf.sprintf
                                              "lacks %s, which %s requires" p
                                              called))
                                  | _ -> None)
                                parameters
                            in
                            let argument (key, value) =
                              let at_argument = args_at / key in
                              match
                                List.find_opt
                                  (fun (_, parameter) ->
                                    text "parameter" parameter = Some key)
                                  parameters
                              with
                              | None ->
                                  [
                                    refuse at_argument
                                      (Printf.sprintf "is no parameter of %s"
                                         called);
                                  ]
                              | Some (_, parameter)
                                when field "calls" parameter <> None ->
                                  [
                                    refuse at_argument
                                      "is a callback, which a case cannot give";
                                  ]
                              | Some (_, parameter)
                                when field "schema" parameter = None ->
                                  [
                                    refuse at_argument
                                      "is the SDK's own, which a case cannot \
                                       give";
                                  ]
                              | Some (_, parameter)
                                when value = `Null
                                     && field "absent" parameter
                                        = Some (`Bool true) ->
                                  []
                              | Some (k, _) -> (
                                  let value, unnamed =
                                    with_fixtures ~file:cases_file fixtures
                                      at_argument value
                                  in
                                  let place : Validate.place =
                                    {
                                      file;
                                      pointer =
                                        parameters_at / string_of_int k
                                        / "schema";
                                    }
                                  in
                                  unnamed
                                  @
                                  match schema_at place with
                                  | None ->
                                      [
                                        refusal place.pointer
                                          "is no schema the compiler can read";
                                      ]
                                  | Some schema ->
                                      List.map
                                        (fun (pointer, message) ->
                                          refuse pointer message)
                                        (Validate.errors ids ~codes schema_at
                                           schema value at_argument))
                            in
                            lacks @ List.concat_map argument args
                        | Some (`List _), _ ->
                            [ refuse args_at "is no object of arguments" ]
                        | _ -> [])
                  in
                  List.concat_map
                    (fun (s, step) ->
                      let step_at = case_at / "steps" / string_of_int s in
                      (match field "invoke" step with
                        | Some (`String member_name) ->
                            invoked step_at member_name (field "args" step)
                        | _ -> [])
                      @
                      match field "expect" step with
                      | Some (`Assoc made) ->
                          List.concat_map
                            (fun (made_name, expected) ->
                              let at =
                                case_at / "steps" / string_of_int s / "expect"
                                / made_name
                              in
                              match expected with
                              | `Assoc expected ->
                                  List.concat_map
                                    (fun (member_name, value) ->
                                      let at = at / member_name in
                                      match named member_name members with
                                      | None ->
                                          [
                                            refuse at
                                              (Printf.sprintf
                                                 "is no member of %s" unit_name);
                                          ]
                                      | Some member ->
                                          held ~unit_name ~u at member value)
                                    expected
                              | _ -> [ refuse at "is no object of members" ])
                            made
                      | _ -> [])
                    (indexed (items (field "steps" case))))
            (indexed (items (field "cases" table))))

(* Each reply a step of client/state-units.json gives, against
   bus/registry.json, with each [{"$fixture": name}] read as the cases'
   fixture of that name. An [answer] names an operation, by its request, its
   [reply] is the operation's result channel or its failure channel, and its
   [payload] is what that channel carries. *)
let reply_refusals ~ids ~read_json ~schema_at (registry : Tables.Bus_registry.t)
    =
  let cases_file = "client/state-units.json" in
  let codes = Codes_rules.codes ~read_json in
  let refuse pointer message = { Decode.file = cases_file; pointer; message } in
  let answers ~named request replied =
    match
      List.find_opt
        (fun (o : Tables.Bus_registry.operations_item) -> o.request = request)
        registry.operations
    with
    | None ->
        [
          refuse named
            (Printf.sprintf "names %s, which is no operation's request" request);
        ]
    | Some operation -> replied operation
  in
  (* [payload], at [at], against what [channel], which [named] names,
     carries. *)
  let carried ~fixtures ~named channel payload at =
    let against schema value at =
      let place : Validate.place =
        { file = Places.components ^ schema ^ ".json"; pointer = "" }
      in
      match schema_at place with
      | None ->
          [
            refuse named
              (Printf.sprintf "%s is no schema the compiler can read" schema);
          ]
      | Some schema ->
          List.map
            (fun (pointer, message) -> refuse pointer message)
            (Validate.errors ids ~codes schema_at schema value at)
    in
    let payload, unnamed = with_fixtures ~file:cases_file fixtures at payload in
    unnamed
    @ Option.value
        ~default:
          [
            refuse named
              (Printf.sprintf "is answered on %s, which carries no schema"
                 channel);
          ]
        (List.find_map
           (fun (c : Tables.Bus_registry.channels_item) ->
             match c with
             | Schema s when s.channel = channel ->
                 Some (against s.schema payload at)
             | Envelope e when e.channel = channel ->
                 Some
                   (match field "response" payload with
                   | Some response -> against e.schema response (at / "response")
                   | None -> [ refuse at "states no response" ])
             | _ -> None)
           registry.channels)
  in
  match read_json cases_file with
  | None -> []
  | Some table ->
      let fixtures =
        Option.value ~default:(`Assoc []) (field "fixtures" table)
      in
      List.concat_map
        (fun (c, case) ->
          List.concat_map
            (fun (s, step) ->
              let at =
                "" / "cases" / string_of_int c / "steps" / string_of_int s
              in
              let carried = carried ~fixtures in
              match
                (text "answer" step, text "reply" step, field "payload" step)
              with
              | Some request, Some reply, Some payload ->
                  answers ~named:(at / "answer") request
                    (fun { result; failure; _ } ->
                      let named = at / "reply" in
                      if List.mem reply [ result; failure ] then
                        carried ~named reply payload (at / "payload")
                      else
                        [
                          refuse named
                            (Printf.sprintf "names %s, which does not answer %s"
                               reply request);
                        ])
              | _ -> [])
            (indexed (items (field "steps" case))))
        (indexed (items (field "cases" table)))

(* What answers each case of the method at [at]: the response alone, as the
   result channel of its request states it, or null where it states none. *)
let answers_refusals ~ids ~codes ~schema_at ~(registry : Tables.Bus_registry.t)
    ~fixtures ~at ~called (method_ : Tables.Client_surface.methods_item) =
  let result =
    match method_.via with
    | Request { request } ->
        List.find_map
          (fun (o : Tables.Bus_registry.operations_item) ->
            if o.request = request then Some o.result else None)
          registry.operations
    | _ -> None
  in
  let response channel =
    List.find_map
      (fun (c : Tables.Bus_registry.channels_item) ->
        let place schema pointer : Validate.place option =
          Some { file = Places.components ^ schema ^ ".json"; pointer }
        in
        match c with
        | Schema s when s.channel = channel ->
            place s.schema "/properties/response"
        | Envelope e when e.channel = channel -> place e.schema ""
        | _ -> None)
      registry.channels
  in
  let answer at value =
    match result with
    | None -> [ refusal at (called ^ " requests nothing to be answered") ]
    | Some channel -> (
        match Option.bind (response channel) schema_at with
        | None when value = `Null -> []
        | None ->
            [
              refusal at
                (Printf.sprintf "is answered on %s, which carries no response"
                   channel);
            ]
        | Some schema ->
            let value, unnamed = with_fixtures ~file fixtures at value in
            unnamed
            @ List.map
                (fun (pointer, message) -> refusal pointer message)
                (Validate.errors ids ~codes schema_at schema value at))
  in
  List.concat_map
    (fun (c, (case : Tables.Client_surface.cases_item)) ->
      Option.fold ~none:[]
        ~some:(answer (at / "cases" / string_of_int c / "answers"))
        case.answers)
    (indexed method_.cases)

(* A parameter that is a thing its caller made names one of [worker]'s. *)
let handed_refusals (surface : Tables.Client_surface.t) ~at ~called
    (method_ : Tables.Client_surface.methods_item) =
  List.filter_map
    (fun (k, (parameter : Tables.Client_surface.parameters_item)) ->
      match parameter with
      | Handed { handed; _ }
        when not
               (List.exists
                  (fun (w : Tables.Client_surface.worker_item) ->
                    w.handed = handed)
                  surface.worker) ->
          Some
            (refusal
               (at / "parameters" / string_of_int k / "handed")
               (Printf.sprintf
                  "names %s, which %s takes, and is no handed of worker" handed
                  called))
      | _ -> None)
    (indexed method_.parameters)

let refusals ~ids ~read_json ~schema_at ~registry
    (surface : Tables.Client_surface.t) =
  let each f =
    List.concat_map
      (fun (n, (namespace : Tables.Client_surface.namespaces_item)) ->
        List.concat_map
          (fun (m, (method_ : Tables.Client_surface.methods_item)) ->
            f
              ~at:
                ("" / "namespaces" / string_of_int n / "methods"
               / string_of_int m)
              ~called:(namespace.namespace ^ "." ^ method_.method_)
              method_)
          (indexed namespace.methods))
      (indexed surface.namespaces)
  in
  each (returns_refusals ~registry)
  @ each (instrument_refusals ~read_json ~registry)
  @ each (handed_refusals surface)
  @ (match (read_json file, read_json "bus/registry.json") with
    | Some json, Some registry_json ->
        names_refusals ~registry_json json
        @ record_refusals ~read_json json
        @ gives_refusals ~read_json json
        @ type_parameter_refusals json
        @ type_argument_refusals ~read_json json
        @ decided_refusals ~ids ~read_json json
        @ refused_refusals json
        @ expect_refusals ~ids ~read_json ~schema_at json
        @ reply_refusals ~ids ~read_json ~schema_at registry
    | _ -> [])
  @
  match Option.bind (read_json file) (Decode.at_pointer "/fixtures") with
  | None -> [ refusal "" "has no fixtures" ]
  | Some fixtures ->
      let codes = Codes_rules.codes ~read_json in
      each (method_refusals ~ids ~codes ~schema_at ~fixtures)
      @ each (answers_refusals ~ids ~codes ~schema_at ~registry ~fixtures)
