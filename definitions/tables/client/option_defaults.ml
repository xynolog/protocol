open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Client_option_defaults

let v =
  Author.table "client" "option-defaults" ~stamp
    {
      comment =
        "What a public option of a Xynolog client is when its caller leaves it \
         out, where the client decides it: every SDK takes these values, and \
         generates them from this table. A default the service decides is not \
         here: the request's schema states it as its member's `default` \
         (BrowseResourcesRequest's page, MatchResourcesRequest's page, \
         GatherReferencedByRequest's page, MatchSearchRequest's \
         `useSemanticScoring`, GatherAnnotationOptions' context), and a client \
         sends nothing for a member its caller leaves out, so that the \
         service's default is the only one. A row names what takes the option \
         as definitions/tables/client/surface.ml does (`method`), its \
         `parameter`, and, where the parameter is an object of options, its \
         `option`. `value` is the default, of the option's schema: the \
         parameter's, or its option's, where \
         definitions/tables/client/surface.ml states the parameter's schema, \
         and the row's own `schema` where it does not. `sends` is where in the \
         request a call sends it, as a JSON Pointer into a surface case's \
         `sends`: a case that gives none of a method's defaulted parameters \
         sends each row's value there. A row without `sends` is an option a \
         call does not send, which only changes what the client does.";
      defaults =
        [
          {
            method_ = "browse.files";
            parameter = "dirPath";
            option = None;
            value = `String ".";
            schema = None;
            sends = Some "/path";
            docs = "The directory listed: the knowledge base's root.";
          };
          {
            method_ = "browse.files";
            parameter = "sort";
            option = None;
            value = `String "name";
            schema = None;
            sends = Some "/sort";
            docs = "How the listing is ordered: by name.";
          };
          {
            method_ = "gather.resource";
            parameter = "options";
            option = Some "depth";
            value = `Int 2;
            schema = None;
            sends = Some "/options/depth";
            docs = "How many links out from the resource the graph reaches.";
          };
          {
            method_ = "gather.resource";
            parameter = "options";
            option = Some "maxResources";
            value = `Int 10;
            schema = None;
            sends = Some "/options/maxResources";
            docs = "The most resources the context holds.";
          };
          {
            method_ = "gather.resource";
            parameter = "options";
            option = Some "includeContent";
            value = `Bool true;
            schema = None;
            sends = Some "/options/includeContent";
            docs = "Whether the context carries the resources' text.";
          };
          {
            method_ = "gather.resource";
            parameter = "options";
            option = Some "includeSummary";
            value = `Bool false;
            schema = None;
            sends = Some "/options/includeSummary";
            docs = "Whether the context carries a summary of the resource.";
          };
          {
            method_ = "match.search";
            parameter = "options";
            option = Some "limit";
            value = `Int 10;
            schema = None;
            sends = Some "/limit";
            docs = "The most candidates the search answers.";
          };
          {
            method_ = "keptSignIn.sessionFromKept";
            parameter = "validate";
            option = None;
            value = `Bool true;
            schema =
              Some
                (Scalar
                   {
                     type_ = Boolean;
                     minimum = None;
                     maximum = None;
                     format = None;
                     description =
                       "Whether the session asks the gateway who its token is.";
                   });
            sends = None;
            docs =
              "Whether a session opened over a kept sign-in asks the gateway \
               who its token is.";
          };
          {
            method_ = "testing.createTestSession";
            parameter = "options";
            option = Some "kb";
            value =
              `Assoc
                [
                  ("id", `String "test-kb");
                  ("label", `String "Test KB");
                  ( "endpoint",
                    `Assoc
                      [
                        ("kind", `String "http");
                        ("host", `String "localhost");
                        ("port", `Int 4000);
                        ("protocol", `String "http");
                      ] );
                ];
            schema =
              Some
                (Reference
                   {
                     ref = Author.ref Definitions_schemas.Kb_target.v;
                     type_arguments = None;
                   });
            sends = None;
            docs =
              "The knowledge base a test session is with: test-kb, at \
               http://localhost:4000.";
          };
        ];
    }
