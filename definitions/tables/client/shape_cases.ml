open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Client_shape_cases

let v =
  Author.table "client" "shape-cases" ~stamp
    {
      comment =
        "What every SDK's reading of a value finds of it, as a value of a \
         schema Protocol states, as every SDK's reader must. A reader holds a \
         value to what its schema requires of it before it reads it, by the \
         table of each schema's shape the consumer-owned generator derives \
         from the schemas, and finds its first fault as every SDK finds one: a \
         member it lacks (`lacks`), or a value that is not what its schema \
         allows (`malformed`). THE RULE. A value its schema allows is read. \
         One it does not allow is refused for its first fault, named by its \
         way from the value (`member`: the names of the members it is within, \
         and its own, joined by dots; empty for the value itself). What a \
         schema states of an object's members together is held as the table \
         states it: a set of members the object may not carry whole (a `not` \
         of `required`), each member carried that holds null among them; the \
         fewest members it carries (`minProperties`); and what each member's \
         name must be (`propertyNames`), a name that is not being a fault of \
         that member. A member that holds null is carried, and null is a fault \
         of that member when its schema does not allow null. A pattern is read \
         as ECMA-262 reads it, its groups and alternatives among it. A text a \
         schema states is a code (`x-xynolog-codes`) is one of the codes of \
         the vocabularies of errors/codes.json it names: any other text is not \
         what it allows, though it be a code of another vocabulary. A value of \
         a union none of whose variants it is has the first variant's fault. A \
         CASE is a value read as the schema `schema` names, the stem of its \
         file under specs/src: one that is read, or one `refused`: true, with \
         its first fault's `member` and `reason`. Protocol's own validator \
         holds each case: a case that is read is a value the schema allows, \
         and one that is refused a value it does not.";
      cases =
        [
          Shape_accepted
            {
              why =
                "a runner that is somebody else's names where it is reached, \
                 and nothing the launcher runs it from";
              schema = "Runner";
              value = `Assoc [ ("external", `String "db.example.org:5432") ];
            };
          Shape_accepted
            {
              why =
                "a runner the launcher runs names its image and its resources, \
                 and no external";
              schema = "Runner";
              value =
                `Assoc
                  [ ("image", `String "postgres:16"); ("resources", `Assoc []) ];
            };
          Shape_refused
            {
              why =
                "a runner that names its image, its resources and an external \
                 carries a set it may not carry whole: the runner is malformed";
              schema = "Runner";
              value =
                `Assoc
                  [
                    ("image", `String "postgres:16");
                    ("resources", `Assoc []);
                    ("external", `String "db.example.org:5432");
                  ];
              refused = true;
              member = "";
              reason = Malformed;
            };
          Shape_refused
            {
              why =
                "a member that holds null is carried: a runner of an image and \
                 resources whose external is null is malformed";
              schema = "Runner";
              value =
                `Assoc
                  [
                    ("image", `String "postgres:16");
                    ("resources", `Assoc []);
                    ("external", `Null);
                  ];
              refused = true;
              member = "";
              reason = Malformed;
            };
          Shape_refused
            {
              why =
                "a runner of an image alone is none of its variants, and its \
                 fault is its first variant's: it lacks its resources";
              schema = "Runner";
              value = `Assoc [ ("image", `String "postgres:16") ];
              refused = true;
              member = "resources";
              reason = Lacks;
            };
          Shape_accepted
            {
              why = "a local target names a root and no repository";
              schema = "Target";
              value =
                `Assoc
                  [ ("kind", `String "local"); ("root", `String "/srv/kb") ];
            };
          Shape_accepted
            {
              why = "a codespace target names its repository and no root";
              schema = "Target";
              value =
                `Assoc
                  [ ("kind", `String "codespace"); ("repo", `String "acme/kb") ];
            };
          Shape_refused
            {
              why =
                "a local target that names a repository carries what its \
                 variant may not: it is malformed";
              schema = "Target";
              value =
                `Assoc
                  [ ("kind", `String "local"); ("repo", `String "acme/kb") ];
              refused = true;
              member = "";
              reason = Malformed;
            };
          Shape_refused
            {
              why =
                "a codespace target that names no repository is none of its \
                 variants, and its fault is its first variant's, whose kind is \
                 local";
              schema = "Target";
              value = `Assoc [ ("kind", `String "codespace") ];
              refused = true;
              member = "kind";
              reason = Malformed;
            };
          Shape_refused
            {
              why =
                "a repository is an owner and a name, with no slash in either";
              schema = "Target";
              value =
                `Assoc
                  [
                    ("kind", `String "codespace"); ("repo", `String "acme/kb/x");
                  ];
              refused = true;
              member = "repo";
              reason = Malformed;
            };
          Shape_accepted
            {
              why =
                "a name of one letter or digit is of its pattern, whose group \
                 is optional";
              schema = "Metadata";
              value = `Assoc [ ("name", `String "a") ];
            };
          Shape_accepted
            {
              why =
                "a name whose group takes hyphens, letters and digits, and \
                 ends in a letter or digit, is of its pattern";
              schema = "Metadata";
              value = `Assoc [ ("name", `String "kb-one-2") ];
            };
          Shape_refused
            {
              why =
                "a name that ends in a hyphen is of no reading of its pattern";
              schema = "Metadata";
              value = `Assoc [ ("name", `String "kb-") ];
              refused = true;
              member = "name";
              reason = Malformed;
            };
          Shape_refused
            {
              why =
                "a name that begins with a hyphen is of no reading of its \
                 pattern";
              schema = "Metadata";
              value = `Assoc [ ("name", `String "-kb") ];
              refused = true;
              member = "name";
              reason = Malformed;
            };
          Shape_refused
            {
              why =
                "a namespace that holds null is carried, and a namespace is a \
                 string: the namespace is malformed";
              schema = "Metadata";
              value = `Assoc [ ("name", `String "kb"); ("namespace", `Null) ];
              refused = true;
              member = "namespace";
              reason = Malformed;
            };
          Shape_accepted
            {
              why = "a request id is a text";
              schema = "RequestId";
              value = `String "r-1";
            };
          Shape_accepted
            {
              why = "a request id is an integer";
              schema = "RequestId";
              value = `Int 7;
            };
          Shape_refused
            {
              why = "a request id is no number with a fractional part";
              schema = "RequestId";
              value = `Float 1.5;
              refused = true;
              member = "";
              reason = Malformed;
            };
          Shape_refused
            {
              why = "a request id is no boolean";
              schema = "RequestId";
              value = `Bool true;
              refused = true;
              member = "";
              reason = Malformed;
            };
          Shape_accepted
            {
              why =
                "a request id is an integer as low as every SDK holds exactly: \
                 -(2^53 - 1), its schema's least, is read";
              schema = "RequestId";
              value = `Int (-9007199254740991);
            };
          Shape_refused
            {
              why =
                "a request id below -(2^53 - 1) is below its schema's least, \
                 and no SDK that holds a number as a double holds it exactly: \
                 it is malformed";
              schema = "RequestId";
              value = `Int (-9007199254740993);
              refused = true;
              member = "";
              reason = Malformed;
            };
          Shape_accepted
            {
              why = "an attempt is counted from 1: a first run's, 1, is read";
              schema = "JobFailCommand";
              value =
                `Assoc
                  [
                    ("resourceId", `String "res-1");
                    ("jobId", `String "job-1");
                    ("jobType", `String "mark");
                    ("attempt", `Int 1);
                    ("error", `String "the provider is gone");
                  ];
            };
          Shape_refused
            {
              why =
                "an attempt is counted from 1: an attempt of 0 is below its \
                 least, and is malformed";
              schema = "JobFailCommand";
              value =
                `Assoc
                  [
                    ("resourceId", `String "res-1");
                    ("jobId", `String "job-1");
                    ("jobType", `String "mark");
                    ("attempt", `Int 0);
                    ("error", `String "the provider is gone");
                  ];
              refused = true;
              member = "attempt";
              reason = Malformed;
            };
          Shape_accepted
            {
              why =
                "an inference document names each provider it reaches by a \
                 provider's name";
              schema = "Inference";
              value =
                `Assoc
                  [
                    ("apiVersion", `String "xynolog.org/v1alpha1");
                    ("kind", `String "Inference");
                    ("metadata", `Assoc [ ("name", `String "local") ]);
                    ( "spec",
                      `Assoc
                        [
                          ( "providers",
                            `Assoc
                              [
                                ( "ollama",
                                  `Assoc
                                    [
                                      ( "baseURL",
                                        `String "http://localhost:11434" );
                                    ] );
                              ] );
                          ( "engines",
                            `Assoc
                              [ ("jobs", `Assoc []); ("actors", `Assoc []) ] );
                        ] );
                  ];
            };
          Shape_refused
            {
              why =
                "an inference document reaches at least one provider: its \
                 providers are malformed";
              schema = "Inference";
              value =
                `Assoc
                  [
                    ("apiVersion", `String "xynolog.org/v1alpha1");
                    ("kind", `String "Inference");
                    ("metadata", `Assoc [ ("name", `String "local") ]);
                    ( "spec",
                      `Assoc
                        [
                          ("providers", `Assoc []);
                          ( "engines",
                            `Assoc
                              [ ("jobs", `Assoc []); ("actors", `Assoc []) ] );
                        ] );
                  ];
              refused = true;
              member = "spec.providers";
              reason = Malformed;
            };
          Shape_refused
            {
              why =
                "a provider is named by a provider's name: a member of another \
                 name is malformed";
              schema = "Inference";
              value =
                `Assoc
                  [
                    ("apiVersion", `String "xynolog.org/v1alpha1");
                    ("kind", `String "Inference");
                    ("metadata", `Assoc [ ("name", `String "local") ]);
                    ( "spec",
                      `Assoc
                        [
                          ( "providers",
                            `Assoc
                              [ ("ollama", `Assoc []); ("acme", `Assoc []) ] );
                          ( "engines",
                            `Assoc
                              [ ("jobs", `Assoc []); ("actors", `Assoc []) ] );
                        ] );
                  ];
              refused = true;
              member = "spec.providers.acme";
              reason = Malformed;
            };
          Shape_refused
            {
              why = "a provider's name is held before what the provider is";
              schema = "Inference";
              value =
                `Assoc
                  [
                    ("apiVersion", `String "xynolog.org/v1alpha1");
                    ("kind", `String "Inference");
                    ("metadata", `Assoc [ ("name", `String "local") ]);
                    ( "spec",
                      `Assoc
                        [
                          ( "providers",
                            `Assoc
                              [
                                ("acme", `Assoc []);
                                ("ollama", `Assoc [ ("baseURL", `String "") ]);
                              ] );
                          ( "engines",
                            `Assoc
                              [ ("jobs", `Assoc []); ("actors", `Assoc []) ] );
                        ] );
                  ];
              refused = true;
              member = "spec.providers.acme";
              reason = Malformed;
            };
          Shape_refused
            {
              why = "what is lacked is found before a name that is wrong";
              schema = "Inference";
              value =
                `Assoc
                  [
                    ("apiVersion", `String "xynolog.org/v1alpha1");
                    ("kind", `String "Inference");
                    ("metadata", `Assoc [ ("name", `String "local") ]);
                    ( "spec",
                      `Assoc [ ("providers", `Assoc [ ("acme", `Assoc []) ]) ]
                    );
                  ];
              refused = true;
              member = "spec.engines";
              reason = Lacks;
            };
          Shape_accepted
            {
              why =
                "a page of resources counts what matches, where it begins and \
                 how many it holds, each a whole number: a page of none from \
                 the start is read";
              schema = "ListResourcesResponse";
              value =
                `Assoc
                  [
                    ("resources", `List []);
                    ("total", `Int 0);
                    ("offset", `Int 0);
                    ("limit", `Int 50);
                  ];
            };
          Shape_refused
            {
              why =
                "a total is a count, and a count is no number with a \
                 fractional part: the total is malformed";
              schema = "ListResourcesResponse";
              value =
                `Assoc
                  [
                    ("resources", `List []);
                    ("total", `Float 0.5);
                    ("offset", `Int 0);
                    ("limit", `Int 50);
                  ];
              refused = true;
              member = "total";
              reason = Malformed;
            };
          Shape_refused
            {
              why =
                "a page holds at least one resource: a limit of none is \
                 malformed";
              schema = "ListResourcesResponse";
              value =
                `Assoc
                  [
                    ("resources", `List []);
                    ("total", `Int 0);
                    ("offset", `Int 0);
                    ("limit", `Int 0);
                  ];
              refused = true;
              member = "limit";
              reason = Malformed;
            };
          Shape_accepted
            {
              why =
                "a control failure's data names a code of the control \
                 vocabulary, which ErrorData's code is a code of: it is read";
              schema = "ErrorData";
              value =
                `Assoc
                  [
                    ("code", `String "control.invalid-params");
                    ("retryable", `Bool false);
                  ];
            };
          Shape_refused
            {
              why =
                "a control failure's data names a code of the bus's \
                 vocabulary, which ErrorData's code names none of: its code is \
                 malformed";
              schema = "ErrorData";
              value =
                `Assoc
                  [ ("code", `String "bus.timeout"); ("retryable", `Bool true) ];
              refused = true;
              member = "code";
              reason = Malformed;
            };
          Shape_accepted
            {
              why =
                "a request's failure code is a code of the bus's requests, one \
                 of the two vocabularies it is a code of: it is read";
              schema = "RequestFailureCode";
              value = `String "bus.timeout";
            };
          Shape_refused
            {
              why =
                "a request's failure code that is the launcher's control code \
                 is a code of neither vocabulary it names: it is malformed";
              schema = "RequestFailureCode";
              value = `String "control.failed";
              refused = true;
              member = "";
              reason = Malformed;
            };
        ];
    }
