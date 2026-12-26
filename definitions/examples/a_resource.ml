(* A job that yields a resource, for a reference that somebody marked: what is
   asked of it, and what it is to be made from. *)

let source : Yojson.Safe.t = `Assoc [ ("$var", `String "r1") ]

let wanted : Yojson.Safe.t =
  `Assoc
    [
      ("jobType", `String "yield");
      ("params", `Assoc [ ("yields", `String "resource") ]);
    ]

let asked : (string * Yojson.Safe.t) list =
  [
    ("yields", `String "resource");
    ("title", `String "The reference, written out");
    ("storageUri", `String "file://generated/anchored.md");
  ]

let context : Yojson.Safe.t =
  `Assoc
    [
      ( "focus",
        `Assoc
          [
            ("kind", `String "annotation");
            ( "annotation",
              `Assoc
                [
                  ("@context", `String "http://www.w3.org/ns/anno.jsonld");
                  ("type", `String "Annotation");
                  ("id", `String "ann-7");
                  ("motivation", `String "linking");
                  ( "target",
                    `Assoc
                      [
                        ("source", source);
                        ( "selector",
                          `Assoc
                            [
                              ("type", `String "TextQuoteSelector");
                              ("exact", `String "the words the reference is on");
                            ] );
                      ] );
                  ("created", `String "2026-01-01T00:00:00.000Z");
                ] );
            ( "sourceResource",
              `Assoc
                [
                  ("@context", `String "https://schema.org/");
                  ("@id", source);
                  ("name", `String "one");
                  ("representations", `List []);
                ] );
          ] );
      ("graph", `Assoc [ ("nodes", `List []); ("edges", `List []) ]);
      ("metadata", `Assoc []);
    ]
