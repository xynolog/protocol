(* What a step's {"$json": pattern} takes for the value it states
   (conformance/sdk/README.md, "Values"). *)

open Xynolog_conformance
open Expect

let origin =
  `Assoc
    [
      ( "$json",
        `Assoc
          [
            ("address", `String "https://example.org/page");
            ("learned", `String "given");
          ] );
    ]

let difference pattern text =
  Bindings.matches (Bindings.create ()) pattern
    (Option.map (fun text -> `String text) text)

let however_written () =
  List.iter
    (fun text -> check text (difference origin (Some text) = None))
    [
      {|{"address":"https://example.org/page","learned":"given"}|};
      {|{ "learned": "given", "address": "https://example.org/page" }|};
      {|{"address":"https:\/\/example.org\/page","learned":"given"}|};
    ]

let another_value () =
  List.iter
    (fun (what, text) -> check what (difference origin text <> None))
    [
      ( "another member's value",
        Some {|{"address":"https://example.org/page","learned":"read"}|} );
      ("a member missing", Some {|{"address":"https://example.org/page"}|});
      ( "a member more",
        Some
          {|{"address":"https://example.org/page","learned":"given","title":"A page"}|}
      );
      ("text that is not JSON", Some "https://example.org/page");
      ("nothing", None);
    ];
  check "an object that is not text"
    (Bindings.matches (Bindings.create ()) origin
       (Some
          (`Assoc
             [
               ("address", `String "https://example.org/page");
               ("learned", `String "given");
             ]))
    <> None)

let binds_within () =
  let bindings = Bindings.create () in
  let pattern =
    `Assoc [ ("$json", `List [ `Assoc [ ("$var", `String "first") ] ]) ]
  in
  check "the text matches"
    (Bindings.matches bindings pattern (Some (`String {|["a"]|})) = None);
  check "the variable took its value"
    (Bindings.get bindings "first" = `String "a")

let never_given () =
  fails "a step that gives one" "what a step expects" (fun () ->
      Bindings.resolve (Bindings.create ()) origin)

(* The same JSON, each object's members the other way round. *)
let rec turned : Yojson.Safe.t -> Yojson.Safe.t = function
  | `Assoc members ->
      `Assoc (List.rev_map (fun (key, value) -> (key, turned value)) members)
  | `List items -> `List (List.map turned items)
  | other -> other

(* The corpus's own upload, as the runner reads the step that expects it: an
   origin or an instrument written otherwise than the case writes it is the
   same one. *)
let expected_of_an_upload () =
  let case =
    List.find
      (fun (c : Xynolog_protocol.Corpus.case) -> c.name = "content-upload")
      (Sdk_case.corpus Wire)
  in
  let with_ =
    List.find_map
      (function
        | Xynolog_protocol.Tables.Conformance_case.Backend
            { backend = Uploaded; with_; _ } ->
            Some with_
        | _ -> None)
      case.case.steps
    |> Option.get
  in
  let held fields =
    let bindings = Bindings.create () in
    Bindings.bind bindings "uploaded" (`String "a-resource");
    Sdk_case.upload_difference bindings
      (Sdk_case.handed bindings Uploaded with_)
      {
        fields;
        file = "";
        further = [];
        principal = "";
        roles = None;
        key = "";
        resource_id = "a-resource";
      }
  in
  let fields =
    match List.assoc "fields" (Option.get with_) with
    | `Assoc fields -> fields
    | _ -> failwith "the step's fields are no object"
  in
  let stated =
    List.filter_map
      (function name, `String text -> Some (name, text) | _ -> None)
      fields
  in
  let instrument =
    match List.assoc "instrument" fields with
    | `Assoc [ ("$json", used) ] ->
        ("instrument", Yojson.Safe.to_string (turned used))
    | _ -> failwith "the step expects no instrument as JSON"
  in
  let origin learned =
    ( "originatedFrom",
      Printf.sprintf
        {|{ "learned": "%s", "address": "https:\/\/example.org\/pictures?name=every" }|}
        learned )
  in
  check "the upload the case expects"
    (held (stated @ [ origin "given"; instrument ]) = None);
  check "an address learned another way"
    (held (stated @ [ origin "read"; instrument ]) <> None);
  check "an upload that says nothing of its origin"
    (held (stated @ [ instrument ]) <> None);
  check "an upload made with something else"
    (held (stated @ [ origin "given"; ("instrument", {|[{"name":"A pen"}]|}) ])
    <> None);
  check "an upload that says nothing of what it was made with"
    (held (stated @ [ origin "given" ]) <> None)

let tests =
  [
    Testo.create ~category:[ "values" ]
      "takes JSON text of the value, however it is spaced, ordered or escaped"
      however_written;
    Testo.create ~category:[ "values" ]
      "refuses JSON text of another value, and what is not JSON text"
      another_value;
    Testo.create ~category:[ "values" ]
      "holds an SDK's upload to the origin and the instrument its case \
       expects, however written"
      expected_of_an_upload;
    Testo.create ~category:[ "values" ] "binds a variable met within JSON text"
      binds_within;
    Testo.create ~category:[ "values" ]
      "refuses to give JSON text a step expects" never_given;
  ]
