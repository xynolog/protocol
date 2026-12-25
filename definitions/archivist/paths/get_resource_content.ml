open Xynolog_protocol_schema

let content_type : Definitions_gateway.Get_resource_representation.headers =
  [
    ( "Content-Type",
      {
        description = "The media type the record stores.";
        schema = Author.schema ~type_:[ String ] ();
      } );
  ]

let not_whole =
  "A read that fails after the first byte closes the connection rather than \
   end a truncated body as if it were whole."

let v =
  Author.path_item Archivist "get-resource-content"
    {
      get =
        Some
          {
            operation_id = "getResourceContent";
            summary = "A resource's bytes";
            description =
              "The bytes of the resource's display, or of the representation \
               `checksum` names, streamed, with the media type the record \
               stores: the whole, or the range a `Range` asks for \
               (contract/TRANSPORT-HTTP.md § A range of a resource's bytes).";
            tags = None;
            security = [ [ ("serviceAccount", []) ] ];
            parameters =
              Some
                [
                  Inline
                    {
                      name = "id";
                      in_ = Path;
                      required = true;
                      description = Some "The resource, percent-encoded.";
                      schema =
                        Author.schema
                          ~ref_:(Author.ref Definitions_schemas.Resource_id.v)
                          ();
                    };
                  Inline
                    {
                      name = "checksum";
                      in_ = Query;
                      required = false;
                      description =
                        Some
                          "Which of the resource's representations to answer, \
                           by the `checksum` its description gives it. Absent, \
                           the display. One that is no representation's, or no \
                           checksum, names none.";
                      schema = Author.schema ~type_:[ String ] ();
                    };
                  Definitions_gateway.Get_resource_representation.range;
                  Definitions_gateway.Get_resource_representation.if_range;
                ];
            request_body = None;
            responses =
              [
                ( "200",
                  Definitions_gateway.Get_resource_representation.whole
                    content_type
                    ("The bytes, verbatim. " ^ not_whole) );
                ( "206",
                  Definitions_gateway.Get_resource_representation.(
                    part content_type (part_description ^ " " ^ not_whole)) );
                ("401", Ref (Author.file_ref Archivist_unauthorized.v));
                ( "404",
                  Inline
                    {
                      description =
                        "The record holds no such resource, or holds it but \
                         not its bytes, or no representation with that \
                         `checksum`; `code` says which.";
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
                                         .Representation_not_found
                                         .v)
                                    ();
                              } );
                          ];
                    } );
                ( "416",
                  Ref
                    (Author.file_ref Definitions_gateway.Range_not_satisfiable.v)
                );
                ( "500",
                  Inline
                    {
                      description = "The bytes could not be read.";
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
      put = None;
      post = None;
    }
