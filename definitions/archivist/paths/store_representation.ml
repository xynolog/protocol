open Xynolog_protocol_schema

let answers description schema :
    Xynolog_protocol_schema.Openapi.(response or_ref) =
  Inline
    {
      description;
      headers = None;
      content =
        Some
          [ ("application/json", { schema = Author.schema ~ref_:schema () }) ];
    }

let refuses description =
  answers description (Author.ref Definitions_schemas.Error_response.v)

let v =
  Author.path_item Archivist "store-representation"
    {
      get = None;
      put = None;
      post =
        Some
          {
            operation_id = "storeRepresentation";
            summary = "Store a file and add it to a resource";
            description =
              "The gateway's `POST /resources/{id}/representations`, forwarded \
               untouched, with the principal the gateway verified. The \
               Archivist stores the file at `storageUri` and records \
               `yield:representation-added` with its `mediaType`, `rel`, \
               `storageUri`, `language`, and the `checksum` and `byteSize` of \
               its bytes, attributed to `Xynolog-Principal`. It answers once \
               the representation is recorded. A file whose bytes the resource \
               holds is not stored or recorded again, and the answer is the \
               representation that holds them: so an upload sent again is \
               answered as the first was, whatever its key. An anchored text \
               names no `storageUri`: the Archivist chooses its place, writes \
               it over the one that its content has, and records its \
               `contentChecksum` and its `conformsTo` too. The Archivist adds \
               to one resource one file at a time.";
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
                      name = "Xynolog-Principal";
                      in_ = Header;
                      required = true;
                      description =
                        Some
                          "The DID of the caller the gateway verified. The \
                           record attributes the addition to it. Believed \
                           because only one of the knowledge base's own \
                           services can call this route.";
                      schema = Author.schema ~type_:[ String ] ~min_length:1 ();
                    };
                  Inline
                    {
                      name = "Xynolog-Roles";
                      in_ = Header;
                      required = false;
                      description =
                        Some
                          "That caller's roles, comma-separated; absent when \
                           it has none. A worker's `xynolog-worker` is what \
                           obliges an anchored text of its own to cite a job.";
                      schema = Author.schema ~type_:[ String ] ();
                    };
                  Inline
                    {
                      name = "Idempotency-Key";
                      in_ = Header;
                      required = true;
                      description =
                        Some
                          "The uploader's name for this upload, as the gateway \
                           received it: the same on every attempt at one \
                           upload. The Archivist keeps none of it: a repeat is \
                           told by its bytes.";
                      schema =
                        Author.schema ~type_:[ String ] ~min_length:1
                          ~max_length:255 ();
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
                                   Definitions_schemas.Representation_upload.v)
                              ();
                        } );
                    ];
                };
            responses =
              [
                ( "200",
                  answers
                    "The resource holds the file: added by this upload, or \
                     held before it."
                    (Author.ref
                       Definitions_schemas.Add_representation_response.v) );
                ( "400",
                  refuses
                    "`Xynolog-Principal` or `Idempotency-Key` is missing; the \
                     body is not multipart/form-data, or not a \
                     RepresentationUpload (`rel` `display` among them); \
                     `instrument` is not what it must be; the base media type \
                     is not supported; `storageUri` names no place a file may \
                     be added at; or an anchored text does not unpack, names a \
                     `storageUri`, is for a display whose text is not derived, \
                     or was read from bytes the display never had. The message \
                     names what is wrong." );
                ("401", Ref (Author.file_ref Archivist_unauthorized.v));
                ( "403",
                  refuses
                    "An anchored text of a worker's that cites no job, or one \
                     that cites a job that is not the caller's or does not \
                     give this resource its text. Nothing is stored or \
                     recorded." );
                ( "404",
                  refuses
                    "The record holds no such resource, or the path's `{id}` \
                     is not a `ResourceId` and so names none." );
                ( "409",
                  refuses
                    "Another file is at `storageUri`, one of the working \
                     tree's that the record does not hold among them, or a \
                     resource, this one or another, holds one there that is \
                     gone. Or the bytes an anchored text was read from have \
                     another than the one it `replaces`. Nothing is stored or \
                     recorded." );
                ( "500",
                  refuses
                    "The bytes could not be stored, or the representation \
                     recorded; the message says why." );
              ];
            limits = None;
          };
    }
