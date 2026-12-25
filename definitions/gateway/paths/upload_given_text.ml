open Xynolog_protocol_schema

let v =
  Author.path_item Gateway "upload-given-text"
    {
      get = None;
      put = None;
      post =
        Some
          {
            operation_id = "uploadGivenText";
            summary = "Keep a text a model is given";
            description =
              "Upload the instructions a model is given beside a conversation, \
               or the definitions of its tools, as multipart/form-data, before \
               the run that is given them starts. The gateway forwards the \
               upload untouched to the Archivist, and the id of the resource \
               that holds the text comes back with 202.\n\n\
               The same text is one resource, whoever sends it and for \
               whichever conversation: the resource's id is made of its \
               checksum. So an upload carries no `Idempotency-Key`, and one of \
               a text the knowledge base holds records nothing and is answered \
               with the resource that holds it.";
            tags = Some [ "Conversations" ];
            security = [ [ ("bearerAuth", []) ] ];
            parameters =
              Some
                [
                  Ref (Author.file_ref Traceparent.v);
                  Ref (Author.file_ref Tracestate.v);
                ];
            request_body =
              Some
                {
                  required = true;
                  content =
                    [
                      ( "multipart/form-data",
                        {
                          schema =
                            Author.schema
                              ~ref_:
                                (Author.ref
                                   Definitions_schemas.Given_text_upload.v)
                              ();
                        } );
                    ];
                };
            responses =
              [
                ( "202",
                  Inline
                    {
                      description = "The knowledge base holds the text";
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
                                         Definitions_schemas
                                         .Create_resource_response
                                         .v)
                                    ();
                              } );
                          ];
                    } );
                ( "400",
                  Inline
                    {
                      description =
                        "The body is not multipart/form-data, or not a \
                         GivenTextUpload; the text is not UTF-8, or is empty; \
                         or tool definitions are not JSON. The message names \
                         what is wrong. Nothing is stored or recorded.";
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
                ("401", Ref (Author.file_ref Unauthorized.v));
                ( "422",
                  Inline
                    {
                      description =
                        "The knowledge base holds this very text as the other \
                         kind: instructions as tool definitions, or the \
                         reverse. Nothing is recorded. Final.";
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
                ( "500",
                  Inline
                    {
                      description =
                        "The text could not be stored, or the record refused \
                         it; the message says why.";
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
                ("503", Ref (Author.file_ref Service_unavailable.v));
              ];
            limits = None;
          };
    }
