open Xynolog_protocol_schema

let v =
  Author.path_item Gateway "upload-resource"
    {
      get = None;
      put = None;
      post =
        Some
          {
            operation_id = "uploadResource";
            summary = "Create a resource";
            description =
              "Upload a representation's bytes with its metadata, as \
               multipart/form-data. The gateway forwards the upload untouched \
               to the Archivist, which holds the knowledge base's tree: it \
               stores the bytes and records the resource — as a clone of the \
               token's source when the upload carries `cloneToken` — for the \
               caller the gateway verified, and the new resource's id comes \
               back with 202. What follows from the resource's creation — \
               graph, views, vectors — settles afterwards, announced by \
               `yield:created` on the bus.\n\n\
               **Further files.** `file` is the resource's display. An upload \
               may carry more files of the same resource, each a \
               `representation` part that `representationFields` describes: a \
               drawing beside its picture. Each is added as `POST \
               /resources/{id}/representations` adds a file, by the same \
               rules, and the upload is answered once all of them are \
               recorded. One that is refused, or cannot be stored, refuses the \
               upload whole: no file of it is kept, and nothing is recorded.\n\n\
               **A key.** Every upload carries an `Idempotency-Key`: the \
               uploader's name for it, a new one for each upload and the same \
               on every attempt at it. The gateway passes it to the Archivist \
               with the upload, which holds it as long as the resource it \
               made. An upload with a key the Archivist holds makes no new \
               resource. With the display's fields and bytes the key was first \
               sent with, it is answered with that resource's id, once each \
               further file it carries that the resource does not hold is \
               added; with others, it is refused 422. One that arrives while \
               the first is still being recorded waits for it. A key is its \
               uploader's: another principal's key of the same text is another \
               key.\n\n\
               **A job.** An upload made for a job names it, as `jobId`, with \
               the `attempt` of it that the caller holds, and the resource the \
               job is made from. A job makes one resource, which a second \
               upload for it is answered with as one sent again under a key \
               is.\n\n\
               Bytes travel on this HTTP request, never on the bus.";
            tags = Some [ "Resources" ];
            security = [ [ ("bearerAuth", []) ] ];
            parameters =
              Some
                [
                  Inline
                    {
                      name = "Idempotency-Key";
                      in_ = Header;
                      required = true;
                      description =
                        Some
                          "The uploader's own name for this upload: a new one \
                           for each upload, and the same on every attempt at \
                           it, whether its credential was renewed or not. The \
                           Archivist answers a repeat by it (above).";
                      schema =
                        Author.schema ~type_:[ String ] ~min_length:1
                          ~max_length:255 ();
                    };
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
                                   Definitions_schemas.Resource_upload.v)
                              ();
                        } );
                    ];
                };
            responses =
              [
                ( "202",
                  Inline
                    {
                      description = "Resource accepted for creation";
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
                        "The upload is not multipart/form-data, or not a \
                         ResourceUpload (a field it requires is missing, or \
                         one is not what it must be); the format's base media \
                         type is not a SupportedMediaType; `storageUri` names \
                         no place an upload may; `entityTypes`, `instrument` \
                         or `originatedFrom` is not what it must be; \
                         `representationFields` is not, does not describe each \
                         `representation` part, or gives one a bad \
                         `instrument` or a place no file may be added at; the \
                         upload names one of `jobId` and `attempt` without the \
                         other, a job and no resource it was made from, or a \
                         job that is not for it; or the upload carries no \
                         `Idempotency-Key`, or one that is not 1 to 255 \
                         characters. The message names what is wrong.";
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
                ( "404",
                  Inline
                    {
                      description =
                        "The upload names an annotation it was made for, on a \
                         resource that the record does not hold. Nothing is \
                         stored or recorded. Final.";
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
                ( "409",
                  Inline
                    {
                      description =
                        "The upload's `storageUri`, or a `representation` \
                         part's, is where another file is, where a resource \
                         holds one that is gone, or where another of this \
                         upload is to be. Nothing is stored or recorded. \
                         Final.";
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
                ( "412",
                  Inline
                    {
                      description =
                        "The upload is for a job in an attempt that the caller \
                         does not hold, or that is over. Nothing is stored or \
                         recorded. Final.";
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
                ( "422",
                  Inline
                    {
                      description =
                        "The `Idempotency-Key` names an upload the Archivist \
                         recorded with other fields or other bytes of the \
                         display: a key used for two different uploads, or a \
                         job that has made its resource. Nothing is stored or \
                         recorded. Final.";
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
                ( "500",
                  Inline
                    {
                      description =
                        "The knowledge base could not store a file of the \
                         upload, or record the resource or a further file; the \
                         message says why. A resource recorded without a \
                         further file gets it when the upload is sent again \
                         under its key, unless the file's place is taken by \
                         then.";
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
                ("503", Ref (Author.file_ref Service_unavailable.v));
              ];
            limits = None;
          };
    }
