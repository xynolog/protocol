(* The conformance corpus (Places.corpus): the case files the SDK and worker
   suites put every SDK's drivers through, outside specs/src. Each case, as
   the case's model holds it, is validated against its schema as the model
   holds that, and held to what it names of the spec:
   - its name is kebab case, as every name of Protocol's (D5);
   - each operation of the gateway's API it names, a wire step's and a
     scripted answer's, is one the gateway's document declares, and each
     read a live case expects is a GET of it;
   - each request on the bus a live case expects is a request of the bus
     registry, and each channel a step listens on, sends on, records or
     reads a frame of is a channel of it;
   - a case of the live directory states its tier, and no other case does;
   - only an emit marks its payload as one a client turns away;
   - each step is one of its directory's layer: a live case accounts for the
     wire with fetches and the stream's scopes, never a wire step, and alone
     observes and fetches; a worker case alone hears what a worker reports;
   - each row a worker case expects claimed has every member of the record
     a driver's claimed line carries and no other, each value with no
     operator in it as that member's schema says.
   - each timing a case's open step overrides is a row of client/timing.json
     with a [record] or a [member], and a worker case's a row of the
     transport's record or a member of ClaimOptions.

   The reader's check holds the corpus, as definitions/ writes it, with
   [refusals], which reads no file, and its files with [layout]; [load] and
   [all] read its files through the case's model. *)

module Case = Tables.Conformance_case

(* A case: its layer, its name, what it says, and its JSON as written, for a
   failing case to show a step by. *)
type case = {
  layer : Places.layer;
  name : string;
  case : Case.t;
  json : Yojson.Safe.t;
}

(* The file [case] is in, as a path from the repository's root. *)
let file { layer; name; _ } = Places.file (Case (layer, name))

(* The names of [layer]'s case files, from the repository's [root], in their
   files' order. *)
let names ~root layer =
  let path = Filename.concat root (Places.layer_directory layer) in
  if not (Sys.file_exists path && Sys.is_directory path) then []
  else
    Sys.readdir path |> Array.to_list |> List.sort compare
    |> List.filter (fun name -> Filename.check_suffix name ".json")
    |> List.map Filename.remove_extension

let parsed ~root file =
  match
    Decode.parse_file
      ~root:(Filename.dirname (Filename.concat root file))
      (Filename.basename file)
  with
  | Ok json -> Ok json
  | Error error -> Error [ { error with file } ]

let decoded layer name json =
  match
    Decode.run ~file:(Places.file (Case (layer, name))) json Case.decode
  with
  | Ok case -> Ok { layer; name; case; json }
  | Error error -> Error [ error ]

(* A case as its file holds it, printed from its model. *)
let encode case = Case.encode case.case

(* Every case of [layer], read through the case's model. *)
let load ~root layer =
  List.fold_right
    (fun name rest ->
      match
        ( Result.bind
            (parsed ~root (Places.file (Case (layer, name))))
            (decoded layer name),
          rest )
      with
      | Ok case, Ok cases -> Ok (case :: cases)
      | Error e, Ok _ | Ok _, Error e -> Error e
      | Error a, Error b -> Error (a @ b))
    (names ~root layer) (Ok [])

(* Every case of the corpus at the repository's [root], layer by layer. *)
let all ~root =
  List.fold_right
    (fun layer rest ->
      match (load ~root layer, rest) with
      | Ok cases, Ok others -> Ok (cases @ others)
      | Error e, Ok _ | Ok _, Error e -> Error e
      | Error a, Error b -> Error (a @ b))
    Places.corpus (Ok [])

let refusal file pointer message = { Decode.file; pointer; message }
let ( / ) pointer token = pointer ^ "/" ^ Decode.escape token

(* The operations of the gateway's document, each "METHOD /path". *)
let gateway_operations (spec : Spec.t) =
  List.concat_map
    (fun (path, reference) ->
      let file = fst (Decode.resolve spec.ids reference) in
      match List.assoc_opt file spec.path_items with
      | None -> []
      | Some (item : Openapi.path_item) ->
          List.filter_map
            (fun (meth, operation) ->
              Option.map (fun _ -> meth ^ " " ^ path) operation)
            [ ("GET", item.get); ("PUT", item.put); ("POST", item.post) ])
    spec.gateway.paths

let channels (registry : Tables.Bus_registry.t) =
  List.map
    (fun (channel : Tables.Bus_registry.channels_item) ->
      match channel with
      | Schema { channel; _ }
      | Envelope { channel; _ }
      | Stored_event { channel; _ }
      | Void { channel; _ }
      | Empty { channel; _ } ->
          channel)
    registry.channels

let requests (registry : Tables.Bus_registry.t) =
  List.map
    (fun (operation : Tables.Bus_registry.operations_item) -> operation.request)
    registry.operations

(* A value a step expects with an operator of conformance/sdk/README.md's
   "Values" in it, which no schema can hold it to. *)
let rec patterned : Yojson.Safe.t -> bool = function
  | `Assoc [ (("$var" | "$fresh" | "$join"), _) ] -> true
  | `Assoc members -> List.exists (fun (_, value) -> patterned value) members
  | `List items -> List.exists patterned items
  | _ -> false

(* The record a driver's claimed line carries (Places.driver_line), as the
   model holds it: its name, and each of its members with the place of its
   schema. *)
let claimed_record (spec : Spec.t) =
  let keywords (place : Validate.place) =
    match Spec.schema_at spec place with
    | Some (Schema layer) -> layer
    | Some (Boolean_schema _) | None ->
        invalid_arg (place.file ^ place.pointer ^ " is no schema of keywords")
  in
  let line = keywords { file = Places.driver_line; pointer = "" } in
  let pointer =
    match
      Option.bind line.one_of
        (List.find_index (function
          | Schema.Schema { title = Some "Claimed"; _ } -> true
          | Schema _ | Boolean_schema _ -> false))
    with
    | Some i -> "/oneOf" / string_of_int i / "properties" / "claimed"
    | None -> invalid_arg (Places.driver_line ^ " states no Claimed line")
  in
  match (keywords { file = Places.driver_line; pointer }).ref_ with
  | Some reference -> (
      let file, fragment =
        Decode.resolve spec.ids
          { reference with file = Places.driver_line; pointer }
      in
      match (keywords { file; pointer = fragment }).properties with
      | Some members ->
          ( Filename.remove_extension (Filename.basename file),
            List.map
              (fun (member, _) ->
                ( member,
                  { Validate.file; pointer = fragment / "properties" / member }
                ))
              members )
      | None -> invalid_arg (reference.target ^ " states no properties"))
  | None -> invalid_arg (Places.driver_line ^ pointer ^ " is no $ref")

(* What [c] names of the spec that the spec must have, and how its steps fit
   its layer, at its file. *)
let held ~operations ~channels ~requests ~overridable ~claimed_as
    ({ layer; case; _ } as c) =
  let refuse pointer message = refusal (file c) pointer message in
  let operation pointer what named =
    if List.mem named operations then []
    else
      [
        refuse pointer
          (Printf.sprintf
             "names %s %s, which the gateway's document does not declare" what
             named);
      ]
  in
  let channel pointer named =
    if List.mem named channels then []
    else
      [
        refuse pointer
          (Printf.sprintf
             "names the channel %s, which the bus registry does not have" named);
      ]
  in
  let request pointer named =
    if List.mem named requests then []
    else
      [
        refuse pointer
          (Printf.sprintf
             "names the request %s, which no operation of the bus registry asks"
             named);
      ]
  in
  let literal pointer arguments key check =
    match List.assoc_opt key (Option.value ~default:[] arguments) with
    | Some (`String named) -> check (pointer / "with" / key) named
    | _ -> []
  in
  let fetched pointer :
      Tables.Conformance_case.conformance_step_fetches_item -> _ = function
    | Bus_fetch { fetch; _ } -> request (pointer / "fetch") fetch
    | Http_fetch { fetch; _ } -> operation (pointer / "fetch") "the read" fetch
  in
  let tier =
    match (layer, case.tier) with
    | Live, None -> [ refuse "" "is a live case, and states no tier" ]
    | (Wire | Worker), Some _ ->
        [ refuse "/tier" "states a tier, which only a live case has" ]
    | _ -> []
  in
  let outside pointer what =
    [
      refuse pointer
        (Printf.sprintf "is %s, which this directory's cases have none of" what);
    ]
  in
  tier
  @ List.concat
      (List.mapi
         (fun i (step : Case.conformance_step) ->
           let at = "/steps" / string_of_int i in
           let only_live what = if layer = Live then [] else outside at what in
           let only_worker what =
             if layer = Worker then [] else outside at what
           in
           match step with
           | Wire { wire; _ } ->
               (if layer = Live then
                  [
                    refuse at
                      "is a wire step: a live case accounts for the wire with \
                       fetch and scopes";
                  ]
                else [])
               @ operation (at / "wire") "the operation" wire
           | Backend { backend; with_; turned_away } -> (
               (match (backend, turned_away) with
                 | Emit, _ | _, None -> []
                 | _, Some _ ->
                     [
                       refuse (at / "turnedAway")
                         "marks a payload turned away on a directive that is \
                          no emit: only an emit hands a client a payload";
                     ])
               @
               match backend with
               | Refuse | Unanswered | Answer_lost | Hold ->
                   literal at with_ "wire" (fun pointer named ->
                       operation pointer "the operation" named)
               | Emit | Record -> literal at with_ "channel" channel
               | Listen -> (
                   match
                     List.assoc_opt "channels" (Option.value ~default:[] with_)
                   with
                   | Some (`List named) ->
                       List.concat
                         (List.mapi
                            (fun j -> function
                              | `String name ->
                                  channel
                                    (at / "with" / "channels" / string_of_int j)
                                    name
                              | _ -> [])
                            named)
                   | _ -> [])
               | _ -> [])
           | Driver { driver = "listen"; with_; _ } ->
               literal at with_ "channel" channel
           | Driver { driver = "open"; with_; _ } -> (
               match
                 List.assoc_opt "timing" (Option.value ~default:[] with_)
               with
               | Some (`Assoc timing) ->
                   List.filter_map
                     (fun (name, _) ->
                       if List.mem name overridable then None
                       else
                         Some
                           (refuse
                              (at / "with" / "timing" / name)
                              (if layer = Worker then
                                 Printf.sprintf
                                   "overrides %s, which client/timing.json \
                                    does not let a worker case override: only \
                                    a row of the transport's record or a \
                                    member of ClaimOptions"
                                   name
                               else
                                 Printf.sprintf
                                   "overrides %s, which client/timing.json \
                                    does not let a caller override"
                                   name)))
                     timing
               | _ -> [])
           | Frame { frame; _ } -> channel (at / "frame") frame
           | Frames { frames; _ } -> channel (at / "frames") frames
           | Bus_fetch { fetch; _ } -> request (at / "fetch") fetch
           | Http_fetch { fetch; _ } ->
               only_live "a fetch" @ operation (at / "fetch") "the read" fetch
           | Fetches { fetches } ->
               only_live "a fetch"
               @ List.concat
                   (List.mapi
                      (fun j fetch ->
                        fetched (at / "fetches" / string_of_int j) fetch)
                      fetches)
           | Observe _ -> only_live "an observation"
           | Leave _ | Reaches _ | Holds _ | Completes _ ->
               only_live "an observer's"
           | Claimed { claimed } ->
               only_worker "what a worker reports"
               @ claimed_as refuse (at / "claimed") claimed
           | Refused _ | Signalled _ | Stalled _ ->
               only_worker "what a worker reports"
           | _ -> [])
         case.steps)

(* What [json], at [file], states that the case's schema, as the model holds
   it, refuses. *)
let invalid (spec : Spec.t) file json =
  let schema_at = Spec.schema_at spec in
  match schema_at { file = Places.corpus_case; pointer = "" } with
  | Some schema ->
      List.map
        (fun (pointer, message) -> refusal file pointer message)
        (Validate.errors spec.ids ~codes:spec.codes schema_at schema json "")
  | None -> invalid_arg (Places.corpus_case ^ " is no JSON Schema of the model")

(* A case a suite builds, as it builds one from a table: the case [name] of
   [layer] [json] states, validated against the case's schema and read
   through its model. *)
let of_json spec layer ~name json =
  match invalid spec (Places.file (Case (layer, name))) json with
  | _ :: _ as invalid -> Error invalid
  | [] -> decoded layer name json

(* How [cases], the corpus, are not what the spec says: each layer holds a
   case, and each case is named in kebab case, is what the case's schema
   says, and holds what it names of the spec ([held]). *)
let refusals (spec : Spec.t) cases =
  let record, members = claimed_record spec in
  let claimed_as refuse at : Yojson.Safe.t -> _ = function
    | `Assoc row ->
        List.filter_map
          (fun (member, _) ->
            if List.mem_assoc member row then None
            else
              Some
                (refuse at
                   (Printf.sprintf "lacks %s, a member of %s" member record)))
          members
        @ List.concat_map
            (fun (member, value) ->
              match List.assoc_opt member members with
              | None ->
                  [
                    refuse (at / member)
                      (Printf.sprintf "is no member of %s" record);
                  ]
              | Some _ when patterned value -> []
              | Some place -> (
                  match Spec.schema_at spec place with
                  | None ->
                      [
                        refuse (at / member)
                          (Printf.sprintf
                             "is a member of %s, whose schema the reader \
                              cannot read"
                             record);
                      ]
                  | Some stated ->
                      List.map
                        (fun (pointer, message) -> refuse pointer message)
                        (Validate.errors spec.ids ~codes:spec.codes
                           (Spec.schema_at spec) stated value (at / member))))
            row
    | _ -> [ refuse at (Printf.sprintf "is no object: it is a %s" record) ]
  in
  let operations = gateway_operations spec in
  let channels = channels spec.tables.bus_registry in
  let requests = requests spec.tables.bus_registry in
  let overridable = Timing_rules.overridable spec.tables.client_timing in
  let worker_overridable =
    Timing_rules.worker_overridable spec.tables.client_timing
  in
  let cases = List.sort (fun a b -> compare (file a) (file b)) cases in
  List.concat_map
    (fun layer ->
      match List.filter (fun (c : case) -> c.layer = layer) cases with
      | [] -> [ refusal (Places.layer_directory layer) "" "holds no case" ]
      | of_layer ->
          List.concat_map
            (fun c ->
              (if Places.is_kebab c.name then []
               else [ refusal (file c) "" "is not named in kebab case" ])
              @
              match invalid spec (file c) (encode c) with
              | _ :: _ as invalid -> invalid
              | [] ->
                  held ~operations ~channels ~requests
                    ~overridable:
                      (if layer = Worker then worker_overridable
                       else overridable)
                    ~claimed_as c)
            of_layer)
    Places.corpus

(* What of the corpus at the repository's [root] is not where [cases] place
   it: a JSON file in a layer's directory that no case is placed at. *)
let layout ~root cases =
  List.concat_map
    (fun layer ->
      List.filter_map
        (fun name ->
          if List.exists (fun c -> c.layer = layer && c.name = name) cases then
            None
          else
            Some
              (refusal
                 (Places.file (Case (layer, name)))
                 "" "a file the model does not know"))
        (names ~root layer))
    Places.corpus
