open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

(* A job:report-progress payload whose [member] is the number [text] states
   ({"$number": text}): its percentage, a number its type names, or carried,
   a member it does not name. *)
let progress member text =
  let number text = `Assoc [ ("$number", `String text) ] in
  `Assoc
    ([
       ("resourceId", `String "res-1");
       ("jobId", `String "job-1");
       ("jobType", `String "mark");
       ("percentage", number (if member = "percentage" then text else "0"));
     ]
    @ if member = "carried" then [ ("carried", number text) ] else [])

(* Each case of specs/src/json/number-cases.json, emitted as each of the two
   members: given as the text it is read as, and written as the text it is
   written as. *)
let emitted =
  List.concat_map
    (fun (row : Xynolog_protocol.Tables.Json_number_cases.cases_item) ->
      List.concat_map
        (fun member ->
          [
            Driver
              {
                driver = "emit";
                with_ =
                  Some
                    [
                      ("channel", `String "job:report-progress");
                      ("payload", progress member row.read);
                    ];
                returns = None;
                fails = None;
                as_ = None;
              };
            Wire
              {
                wire = "POST /bus/emit";
                at = None;
                status = Some 202;
                params = None;
                body =
                  Some
                    (`Assoc
                       [
                         ("channel", `String "job:report-progress");
                         ("payload", progress member row.written);
                         ("clientId", `Assoc [ ("$var", `String "clientId") ]);
                       ]);
                token = None;
                headers = None;
                answer = None;
                as_ = None;
                follows = None;
                waited = None;
              };
          ])
        [ "percentage"; "carried" ])
    Definitions_tables.Json.Number_cases.cases

let v =
  Author.case Places.Wire "number-written"
    {
      about =
        "every number a client emits is written as RFC 8785 writes it, \
         whatever text it was read as: each case of \
         definitions/tables/json/number_cases.ml, as a number its payload's \
         type names and as one the payload carries without naming it, is \
         written as the case's written text, byte for byte";
      source =
        "contract/TRANSPORT-CONTRACT.md; \
         definitions/tables/json/number_cases.ml; JobReportProgressCommand";
      planes = Some [ In_process ];
      tier = None;
      telemetry = None;
      steps =
        [
          Driver
            {
              driver = "open";
              with_ =
                Some
                  [
                    ("channels", `List [ `String "beckon:sparkle" ]);
                    ( "timing",
                      `Assoc
                        [ ("reconnectMs", `Int 50); ("lazyRemoveMs", `Int 50) ]
                    );
                  ];
              returns = None;
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "POST /bus/subscribe";
              at = None;
              status = Some 200;
              params = None;
              body =
                Some
                  (`Assoc
                     [
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
                       ("global", `List [ `String "beckon:sparkle" ]);
                       ("scoped", `List []);
                       ("pendingReplies", `List []);
                     ]);
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          State { state = Open };
        ]
        @ emitted;
    }
