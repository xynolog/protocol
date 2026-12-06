(* Validate reads an integer as an integer whatever its size: one past what
   the platform's int holds (natively past 2^62, under JavaScript past 2^31)
   arrives as Yojson's literal, and is held to its schema as any other.

   It reads [unevaluatedProperties] as JSON Schema 2020-12 does: a member is
   evaluated by [properties] and [additionalProperties] beside it, and by
   what a [$ref], an [allOf], the [anyOf] members a value is and the [oneOf]
   member it is evaluate in place; never by a [not], nor by the schema that
   refers to it. *)

let case name test = Alcotest.test_case name `Quick test

(* The vocabularies the tests' schemas name: [failure] states two codes, and
   no other is stated. *)
let codes = function
  | "failure" -> Some [ "failure.lost"; "failure.late" ]
  | _ -> None

(* The ways [value] is not what [root], x.json's schema, says, each as the
   pointer into the value and why. *)
let refusals root value =
  let schemas ({ file; pointer } : Validate.place) =
    if file <> "x.json" then None else Schema.at_pointer pointer root
  in
  List.map
    (fun (pointer, message) ->
      if pointer = "" then message else pointer ^ ": " ^ message)
    (Validate.errors
       (Result.get_ok (Decode.ids []))
       ~codes schemas root
       (Yojson.Safe.from_string value)
       "")

let holds root value expected () =
  Alcotest.(check (list string)) value expected (refusals root value)

let huge = "100000000000000000000"
let schema = Author.schema
let text = schema ~type_:[ String ] ()
let closed = Schema.Boolean_schema false

(* A reference to x.json's [$defs] member [name], written in x.json. *)
let defined name =
  { Decode.target = "#/$defs/" ^ name; file = "x.json"; pointer = "" }

let extended =
  schema
    ~defs:
      [ ("Members", schema ~type_:[ Object ] ~properties:[ ("a", text) ] ()) ]
    ~all_of:
      [
        schema ~ref_:(defined "Members") ();
        schema ~properties:[ ("b", text) ] ();
      ]
    ~unevaluated_properties:closed ()

let closed_base =
  schema
    ~defs:
      [
        ( "Base",
          schema ~type_:[ Object ]
            ~properties:[ ("a", text) ]
            ~unevaluated_properties:closed () );
      ]
    ~all_of:
      [
        schema ~ref_:(defined "Base") (); schema ~properties:[ ("b", text) ] ();
      ]
    ()

let tagged =
  let tag k =
    schema
      ~properties:[ ("k", schema ~enum:[ String_literal k ] ()); (k, text) ]
      ~required:[ "k" ] ()
  in
  schema ~one_of:[ tag "x"; tag "y" ] ~unevaluated_properties:closed ()

let either =
  schema
    ~any_of:
      [
        schema ~properties:[ ("a", text) ] ();
        schema ~properties:[ ("b", text) ] ();
      ]
    ~unevaluated_properties:closed ()

let refusing =
  schema
    ~properties:[ ("a", text) ]
    ~not_:
      (schema
         ~properties:[ ("b", schema ~type_:[ Integer ] ()) ]
         ~required:[ "b" ] ())
    ~unevaluated_properties:closed ()

let coded = schema ~type_:[ String ] ~codes:[ "failure" ] ()
let unstated = schema ~type_:[ String ] ~codes:[ "missing" ] ()

let () =
  Alcotest.run "validate"
    [
      ( "x-xynolog-codes",
        [
          case "admits a code of a vocabulary it names"
            (holds coded {|"failure.late"|} []);
          case "refuses a text that is no code of them"
            (holds coded {|"other.lost"|}
               [ {|is "other.lost", which is no code of failure|} ]);
          case "refuses what a vocabulary errors/codes.json lacks holds"
            (holds unstated {|"failure.lost"|}
               [
                 "is held to the codes of missing, which errors/codes.json \
                  states no vocabulary of";
               ]);
        ] );
      ( "integers",
        [
          case "one past the platform's int is an integer"
            (holds (schema ~type_:[ Integer ] ()) huge []);
          case "and a number"
            (holds (schema ~type_:[ Number ] ~minimum:1. ()) huge []);
          case "and is held to a bound"
            (holds
               (schema ~type_:[ Integer ] ~maximum:65535. ())
               huge [ "is more than 65535" ]);
        ] );
      ( "unevaluatedProperties",
        [
          case "admits what the allOf's parts evaluate"
            (holds extended {|{"a":"1","b":"2"}|} []);
          case "refuses what no part evaluates"
            (holds extended {|{"a":"1","c":"3"}|}
               [ "/c: is a member the schema does not state" ]);
          case "a closed base refuses its extension's members"
            (holds closed_base {|{"a":"1","b":"2"}|}
               [ "/b: is a member the schema does not state" ]);
          case "a oneOf evaluates the member the value is"
            (holds tagged {|{"k":"x","x":"1"}|} []);
          case "a oneOf evaluates no member the value is not"
            (holds tagged {|{"k":"x","y":"1"}|}
               [ "/y: is a member the schema does not state" ]);
          case "an anyOf evaluates each member the value is"
            (holds either {|{"a":"1","b":"2"}|} []);
          case "a not evaluates nothing"
            (holds refusing {|{"a":"1","b":"2"}|}
               [ "/b: is a member the schema does not state" ]);
        ] );
    ]
