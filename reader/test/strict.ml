(* Each way a file can fail the model is a refusal naming the file and the
   JSON Pointer of the value refused. *)

(* A file's refusals as the reader reads it: decoded, and then held to what
   its decoder admits and Protocol does not. *)
let read decoder refusals text =
  match Decode.run ~file:"x.json" (Yojson.Safe.from_string text) decoder with
  | Error error -> [ error ]
  | Ok value -> refusals value

let refuses reader text expected () =
  match reader text with
  | [] -> Alcotest.fail ("accepted " ^ text)
  | error :: _ ->
      Alcotest.(check string) text expected (Decode.error_to_string error)

let accepts reader text () =
  match reader text with
  | [] -> ()
  | error :: _ -> Alcotest.fail (Decode.error_to_string error)

let schema =
  read Schema.decode (fun schema ->
      let found = ref [] in
      ignore
        (Author.stamp_schema
           (Author.checking (fun error -> found := error :: !found))
           "x.json" "" schema
          : Schema.t);
      List.rev !found)

let path_item =
  read Openapi.path_item (fun item ->
      List.map
        (fun (pointer, message) -> { Decode.file = "x.json"; pointer; message })
        (Openapi.path_item_refusals item))

let decoded decoder = read decoder (fun _ -> [])

let retry =
  {|{"$comment":"c",
     "rules":[{"why":"w","rule":"boot","status":503,"retries":true,"colour":"red"}],
     "retryAfter":[]}|}

let () =
  Alcotest.run "strict"
    [
      ( "schema",
        [
          Alcotest.test_case "a known schema" `Quick
            (accepts schema {|{"type":"string","minLength":1}|});
          Alcotest.test_case "an unknown keyword" `Quick
            (refuses schema {|{"type":"string","minLenght":1}|}
               "x.json: /minLenght: an unknown member");
          Alcotest.test_case "a wrong type" `Quick
            (refuses schema {|{"type":"string","minLength":"1"}|}
               "x.json: /minLength: expected an integer, found a string");
          Alcotest.test_case "a duplicate member" `Quick
            (refuses schema {|{"type":"string","type":"object"}|}
               "x.json: /type: a duplicate member");
          Alcotest.test_case "a type it does not know" `Quick
            (refuses schema {|{"type":"date"}|}
               {|x.json: /type: "date" is none of string, object, integer, array, boolean, number, null|});
          Alcotest.test_case "a type that may be null" `Quick
            (accepts schema {|{"type":["string","null"]}|});
          Alcotest.test_case "OpenAPI 3.0's nullable" `Quick
            (refuses schema {|{"type":"string","nullable":true}|}
               "x.json: /nullable: an unknown member");
          Alcotest.test_case "OpenAPI 3.0's example" `Quick
            (refuses schema {|{"type":"string","example":"x"}|}
               "x.json: /example: an unknown member");
          Alcotest.test_case "an enum value of another type" `Quick
            (refuses schema {|{"type":"string","enum":["a",7]}|}
               "x.json: /enum: holds 7, which is none of string");
          Alcotest.test_case "a const of none of its types" `Quick
            (refuses schema {|{"type":["string","null"],"const":true}|}
               "x.json: /const: holds true, which is none of string, null");
          Alcotest.test_case "an integer enum value of a number" `Quick
            (accepts schema {|{"type":"number","enum":[1]}|});
          Alcotest.test_case "items under another type" `Quick
            (refuses schema {|{"type":"object","items":{}}|}
               "x.json: /items: items under type object: only array has items");
          Alcotest.test_case "properties under another type" `Quick
            (refuses schema {|{"type":"string","properties":{}}|}
               "x.json: /properties: properties under type string: only object \
                has properties");
          Alcotest.test_case "the SDK's error stated false" `Quick
            (refuses schema {|{"x-xynolog-sdkError":false}|}
               "x.json: /x-xynolog-sdkError: x-xynolog-sdkError states true or \
                is left out");
          Alcotest.test_case "a stream of bytes" `Quick
            (accepts schema
               {|{"type":"string","format":"binary","x-xynolog-stream":true}|});
          Alcotest.test_case "a stream under another type" `Quick
            (refuses schema {|{"type":"object","x-xynolog-stream":true}|}
               "x.json: /x-xynolog-stream: x-xynolog-stream under type object: \
                only string has x-xynolog-stream");
          Alcotest.test_case "a stream of no bytes" `Quick
            (refuses schema {|{"type":"string","x-xynolog-stream":true}|}
               "x.json: /x-xynolog-stream: x-xynolog-stream without format \
                binary: only bytes are a stream");
          Alcotest.test_case "codes of one vocabulary, named alone" `Quick
            (refuses schema {|{"type":"string","x-xynolog-codes":"busRequest"}|}
               "x.json: /x-xynolog-codes: expected an array, found a string");
          Alcotest.test_case "codes of no vocabulary" `Quick
            (refuses schema {|{"type":"string","x-xynolog-codes":[]}|}
               "x.json: /x-xynolog-codes: expected a non-empty array");
          Alcotest.test_case "a source of bytes" `Quick
            (accepts schema
               {|{"type":"string","format":"binary","x-xynolog-source":true}|});
          Alcotest.test_case "a source of no bytes" `Quick
            (refuses schema {|{"type":"string","x-xynolog-source":true}|}
               "x.json: /x-xynolog-source: x-xynolog-source without format \
                binary: only bytes are a source");
          Alcotest.test_case "a source that is a stream" `Quick
            (refuses schema
               {|{"type":"string","format":"binary","x-xynolog-stream":true,"x-xynolog-source":true}|}
               "x.json: /x-xynolog-source: x-xynolog-source beside \
                x-xynolog-stream: bytes opened afresh are not bytes read once");
          Alcotest.test_case "a source its host may hold" `Quick
            (accepts schema
               {|{"type":"string","format":"binary","x-xynolog-source":true,"x-xynolog-held":true}|});
          Alcotest.test_case "bytes held that are no source" `Quick
            (refuses schema
               {|{"type":"string","format":"binary","x-xynolog-held":true}|}
               "x.json: /x-xynolog-held: x-xynolog-held without \
                x-xynolog-source: only a source of bytes is held by its host");
          Alcotest.test_case "a nested place, escaped" `Quick
            (refuses schema {|{"properties":{"a/b~c":{"type":7}}}|}
               "x.json: /properties/a~1b~0c/type: expected a string, found an \
                integer");
        ] );
      ( "openapi",
        [
          Alcotest.test_case "a missing member" `Quick
            (refuses path_item
               {|{"get":{"summary":"s","description":"d","security":[],"responses":{}}}|}
               {|x.json: /get: lacks the member "operationId"|});
          Alcotest.test_case "a path item with no operation" `Quick
            (refuses path_item {|{}|} "x.json: /: a path item with no operation");
        ] );
      ( "table",
        [
          Alcotest.test_case "an unknown member of a case" `Quick
            (refuses
               (decoded Tables.Retry_cases.decode)
               retry "x.json: /rules/0/colour: an unknown member");
          Alcotest.test_case "a case of a kind the table has none of" `Quick
            (refuses
               (decoded Tables.Retry_cases.decode)
               {|{"$comment":"c",
                  "rules":[{"why":"w","rule":"dawn","retries":true}],"retryAfter":[]}|}
               "x.json: /rules/0: is none of the oneOf's members");
          Alcotest.test_case "a missing envelope" `Quick
            (refuses
               (decoded Tables.Retry_cases.decode)
               {|{"rules":[],"retryAfter":[]}|}
               {|x.json: /: lacks the member "$comment"|});
          Alcotest.test_case "a retry set without its verdict on no response"
            `Quick
            (refuses
               (decoded Tables.Retry_rules.decode)
               {|{"$comment":"c","boot":{"statuses":[503]},
                  "job":{"statuses":[429],"statusFrom":500},
                  "transport":{"statuses":[503],"idempotentMethods":["GET"]},
                  "refresh":{"statuses":[429],"statusFrom":500},
                  "follow":{"codes":["bus.timeout"]}}|}
               {|x.json: /refresh: lacks the member "noResponse"|});
        ] );
    ]
