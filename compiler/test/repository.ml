(* [Repository.canonical] spells a value as [JSON.stringify(value, null, 2)]
   and a newline do, and refuses what it cannot spell alike. *)

let case name test = Alcotest.test_case name `Quick test

let spelled json expected () =
  Alcotest.(check (result string string))
    "spelled" (Ok expected)
    (Repository.canonical json)

let unspelled json () =
  Alcotest.(check bool)
    "refused" true
    (Result.is_error (Repository.canonical json))

let () =
  Alcotest.run "repository"
    [
      ( "canonical",
        [
          case "an empty object and an empty list"
            (spelled (`List [ `Assoc []; `List [] ]) "[\n  {},\n  []\n]\n");
          case "a nested object"
            (spelled
               (`Assoc [ ("a", `List [ `Int 1; `String "x" ]); ("b", `Null) ])
               "{\n  \"a\": [\n    1,\n    \"x\"\n  ],\n  \"b\": null\n}\n");
          case "an em dash as the character, a control character escaped"
            (spelled (`String "a\xe2\x80\x94b\x01\t\"\\")
               "\"a\xe2\x80\x94b\\u0001\\t\\\"\\\\\"\n");
          case "a line separator as the character"
            (spelled (`String "\xe2\x80\xa8") "\"\xe2\x80\xa8\"\n");
          case "a decimal at its shortest"
            (spelled
               (`List [ `Float 0.5; `Float 1.0; `Float 0.1 ])
               "[\n  0.5,\n  1,\n  0.1\n]\n");
          case
            "a power of two whose nearest decimal of as many digits reads back \
             as the double below it"
            (spelled
               (`List [ `Float 0x1p-24; `Float 0x1p89 ])
               "[\n  5.960464477539063e-8,\n  6.189700196426902e+26\n]\n");
          case "keys like an index first, ascending"
            (spelled
               (`Assoc
                  [ ("b", `Null); ("401", `Null); ("a", `Null); ("200", `Null) ])
               "{\n\
               \  \"200\": null,\n\
               \  \"401\": null,\n\
               \  \"b\": null,\n\
               \  \"a\": null\n\
                }\n");
          case "a key past the last index, as written"
            (spelled
               (`Assoc [ ("b", `Null); ("4294967295", `Null); ("01", `Null) ])
               "{\n  \"b\": null,\n  \"4294967295\": null,\n  \"01\": null\n}\n");
          case "a key written twice"
            (unspelled (`Assoc [ ("a", `Null); ("a", `Null) ]));
          case "a number of 10^21 or more, or below 10^-6, with an exponent"
            (spelled
               (`List
                  [
                    `Float 1e21;
                    `Float 1.7976931348623157e308;
                    `Float (-1.5e300);
                    `Float 1e-7;
                  ])
               "[\n\
               \  1e+21,\n\
               \  1.7976931348623157e+308,\n\
               \  -1.5e+300,\n\
               \  1e-7\n\
                ]\n");
          case "a number from 10^-6 to below 10^21 with no exponent"
            (spelled
               (`List
                  [
                    `Float 1e20;
                    `Float 100.;
                    `Float (-40.);
                    `Float 1.5e7;
                    `Float 123456789012.5;
                    `Float 0.000001;
                  ])
               "[\n\
               \  100000000000000000000,\n\
               \  100,\n\
               \  -40,\n\
               \  15000000,\n\
               \  123456789012.5,\n\
               \  0.000001\n\
                ]\n");
          case "no number for what is not a number"
            (unspelled (`List [ `Float Float.nan; `Float Float.infinity ]));
        ] );
    ]
