open Xynolog_protocol_schema

let content_type : Definitions_gateway.Get_resource_representation.headers =
  [
    ( "Content-Type",
      {
        description = "The media type the record stores, or the description's.";
        required = true;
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
            summary = "A resource's bytes, or its description";
            description =
              "The bytes of the representation `checksum` names or, with none \
               named, of the one the read's `Accept` prefers \
               (contract/TRANSPORT-HTTP.md § Which representation is \
               answered), streamed, with the media type the record stores: the \
               whole, or the range a `Range` asks for (§ A range of a \
               resource's bytes). A read whose `Accept` names \
               `application/ld+json` is given the resource's description, \
               unless a representation weighs more.";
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
                           by the `checksum` its description gives it, \
                           whatever the read's `Accept`. Absent, the one its \
                           `Accept` prefers. One that is no representation's, \
                           or no checksum, names none.";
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
                    ("The bytes, verbatim, with a `Content-Location`; or the \
                      description, with none. " ^ not_whole) );
                ( "206",
                  Definitions_gateway.Get_resource_representation.(
                    part content_type (part_description ^ " " ^ not_whole)) );
                ("401", Ref (Author.file_ref Archivist_unauthorized.v));
                ( "404",
                  Inline
                    {
                      description =
                        "The record holds no such resource, or holds it but \
                         not its bytes, and the read's `Accept` does not name \
                         the description's type, or no representation with \
                         that `checksum`; `code` says which.";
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
                ( "406",
                  Definitions_gateway.Get_resource_representation.not_acceptable
                );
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
