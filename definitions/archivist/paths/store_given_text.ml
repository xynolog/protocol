open Xynolog_protocol_schema

let v =
  Author.path_item Archivist "store-given-text"
    {
      get = None;
      put = None;
      post =
        Some
          {
            operation_id = "storeGivenText";
            summary = "Store a text a model is given";
            description =
              "The gateway's `POST /conversations/given`, forwarded untouched, \
               with the principal the gateway verified. The Archivist keeps \
               instructions as they are sent and tool definitions as canonical \
               JSON, at the place its layout gives such a text, under a \
               resource id made of the text's checksum. The first upload of a \
               text records its resource, attributed to `Xynolog-Principal`. A \
               later one of the same text, whoever sends it, records nothing \
               and is answered with that resource.";
            tags = None;
            security = [ [ ("serviceAccount", []) ] ];
            parameters =
              Some
                [
                  Inline
                    {
                      name = "Xynolog-Principal";
                      in_ = Header;
                      required = true;
                      description =
                        Some
                          "The DID of the caller the gateway verified. The \
                           record attributes the resource to it, when this \
                           upload makes one. Believed because only one of the \
                           knowledge base's own services can call this route.";
                      schema = Author.schema ~type_:[ String ] ~min_length:1 ();
                    };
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
                ( "200",
                  Inline
                    {
                      description =
                        "The resource that holds the text: made by this \
                         upload, or by the first of it.";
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
                        "`Xynolog-Principal` is missing; the body is not \
                         multipart/form-data, or not a GivenTextUpload; the \
                         text is not UTF-8, or is empty; or tool definitions \
                         are not JSON. The message names what is wrong. \
                         Nothing is stored or recorded.";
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
                ("401", Ref (Author.file_ref Archivist_unauthorized.v));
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
              ];
            limits = None;
          };
    }
