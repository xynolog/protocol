open Xynolog_protocol_schema

let v =
  Author.path_item Gateway "get-resource-anchored-text"
    {
      get =
        Some
          {
            operation_id = "getResourceAnchoredText";
            summary = "Get a resource's anchored text";
            description =
              "The text extracted from the resource's content, with where each \
               run of it is on a page: the Archivist's answer, passed through \
               as it arrives. It is always one of the members of \
               `AnchoredTextAnswer`, and `kind` says which: the text \
               (`extracted`), a stored decline (`declined`), or why there is \
               none (`not-yet`, `no-map`, `unknown`). An absence is an answer \
               and not an error: `not-yet` says to ask again, and the other \
               two do not.\n\n\
               This is a read of content, so it is here and not on the bus: an \
               anchored text is as large as its document, and bytes do not \
               ride the bus.";
            tags = Some [ "Resources" ];
            security = [ [ ("bearerAuth", []) ] ];
            parameters =
              Some
                [
                  Inline
                    {
                      name = "id";
                      in_ = Path;
                      required = true;
                      description = None;
                      schema =
                        Author.schema
                          ~ref_:(Author.ref Definitions_schemas.Resource_id.v)
                          ();
                    };
                  Ref (Author.file_ref Traceparent.v);
                  Ref (Author.file_ref Tracestate.v);
                ];
            request_body = None;
            responses =
              [
                ( "200",
                  Inline
                    {
                      description =
                        "The anchored text, a stored decline, or why there is \
                         none.";
                      headers =
                        Some
                          [
                            ( "Cache-Control",
                              {
                                description =
                                  "An answer of `not-yet` becomes the text \
                                   once the Smelter has read the content, so a \
                                   cache must revalidate.";
                                schema =
                                  Author.schema ~type_:[ String ]
                                    ~enum:[ String_literal "no-cache" ]
                                    ();
                              } );
                          ];
                      content =
                        Some
                          [
                            ( "application/json",
                              {
                                schema =
                                  Author.schema
                                    ~ref_:
                                      (Author.ref
                                         Definitions_schemas
                                         .Anchored_text_answer
                                         .v)
                                    ();
                              } );
                          ];
                    } );
                ("401", Ref (Author.file_ref Unauthorized.v));
                ( "404",
                  Inline
                    {
                      description =
                        "The path's `{id}` is not a `ResourceId` and so names \
                         no resource. A resource the knowledge base does not \
                         hold is not a 404 here: it is answered `unknown`.";
                      headers = None;
                      content =
                        Some
                          [
                            ( "application/json",
                              {
                                schema =
                                  Author.schema
                                    ~ref_:
                                      (Author.ref
                                         Definitions_schemas.Error_response.v)
                                    ();
                              } );
                          ];
                    } );
                ("429", Ref (Author.file_ref Too_many_requests.v));
                ("500", Ref (Author.file_ref Internal_error.v));
                ("503", Ref (Author.file_ref Service_unavailable.v));
              ];
            limits = None;
          };
      put = None;
      post = None;
    }
