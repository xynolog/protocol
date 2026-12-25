open Xynolog_protocol_schema

let v =
  Author.document Archivist
    {
      info =
        {
          title = "Xynolog Archivist";
          version = "0.1.0";
          description =
            "The Archivist's HTTP surface: what the gateway (and only the \
             fleet's own services) call to store and read the knowledge base's \
             bytes, read its linked-data descriptions and the text extracted \
             from its content, and read the event log by position, to replay a \
             resource's events and to follow the record; and what the Smelter \
             calls to keep the anchored-text store. Everything else reaches \
             the Archivist over the bus.\n\n\
             **How long a caller waits.** A caller gives the Archivist \
             `x-xynolog-limits.connectSeconds` to take its connection, and \
             `readSeconds` for each part of an answer: for the answer to begin \
             once its request is sent whole, and for each next part of an \
             answer that streams. Past either, the call has failed. A \
             connection not taken within `connectSeconds` means the Archivist \
             cannot be reached: that call is not made again. No bound is put \
             on a whole answer, nor on sending a request: a large upload or a \
             large document takes as long as it takes, as long as it keeps \
             coming.\n\n\
             The waits nest, so the one inside ends first and is answered: \
             `readSeconds` is longer than the Archivist holds a read of \
             anchored text for the Smelter (`settleWaitSeconds` of `GET \
             /resources/{id}/anchored-text`), and `connectSeconds` and \
             `readSeconds` together, within which the answer to a read the \
             gateway makes begins from the read's first send, its retry \
             included, are shorter than a client's deadline on a request to \
             the gateway (`httpRequestTimeoutMs`, \
             definitions/tables/client/timing.ml), so a read the gateway makes \
             for a client has failed, and the gateway has answered, before the \
             client stops waiting. The compiler's protocol rules \
             (`compiler/lib/protocol_rules.ml`) hold the order.";
          license =
            {
              name = "Apache-2.0";
              url = "https://www.apache.org/licenses/LICENSE-2.0";
            };
        };
      servers =
        [
          {
            url = "http://{host}:{port}";
            description =
              "The address the gateway's configuration names \
               (`archivist.host`, `archivist.port`).";
            variables =
              [
                ("host", { default = "archivist" });
                ("port", { default = "24103" });
              ];
          };
        ];
      limits = [ ("connectSeconds", Count 5); ("readSeconds", Count 20) ];
      paths =
        [
          ("/health", Author.file_ref Get_health.v);
          ("/events", Author.file_ref List_streams.v);
          ( "/events/resources/{resourceId}",
            Author.file_ref Get_resource_events.v );
          ("/events/vocabulary", Author.file_ref Get_vocabulary_events.v);
          ( "/events/principals/{principalDid}",
            Author.file_ref Get_principal_events.v );
          ( "/events/conversations/{conversationId}",
            Author.file_ref Get_conversation_events.v );
          ("/resources", Author.file_ref Store_resource.v);
          ("/resources/{id}/content", Author.file_ref Get_resource_content.v);
          ( "/resources/{id}/representations",
            Author.file_ref Store_representation.v );
          ("/resources/{id}/jsonld", Author.file_ref Get_resource_json_ld.v);
          ( "/resources/{id}/annotations",
            Author.file_ref Get_resource_annotations.v );
          ( "/resources/{id}/anchored-text",
            Author.file_ref Resource_anchored_text.v );
          ("/conversations/{conversationId}", Author.file_ref Get_conversation.v);
          ( "/conversations/{conversationId}/turns/{turnId}",
            Author.file_ref Store_message.v );
          ( "/conversations/{conversationId}/runs/{runId}",
            Author.file_ref Get_conversation_run.v );
          ("/conversations/given", Author.file_ref Store_given_text.v);
          ( "/anchored-text/entries",
            Author.file_ref List_anchored_text_entries.v );
          ( "/resources/{id}/anchored-text/stored",
            Author.file_ref Get_stored_resource_anchored_text.v );
          ("/anchored-text/stamp", Author.file_ref Put_anchored_text_stamp.v);
        ];
      components =
        {
          security_schemes =
            [
              ( "serviceAccount",
                Http
                  {
                    scheme = "bearer";
                    bearer_format = "JWT";
                    description =
                      Some
                        "`Authorization: Bearer <JWT>` from the knowledge \
                         base's trusted issuer — the issuer and audience the \
                         `bearerAuth` scheme of the gateway's API names — \
                         carrying `xynolog-service` in its flat `roles` claim: \
                         the account of one of this knowledge base's own \
                         services. Neither a person nor a worker calls the \
                         Archivist; the gateway does, as itself, and so do the \
                         stack's other services: the Smelter keeps the \
                         anchored-text store here.";
                    limits = None;
                  } );
            ];
          parameters = None;
          responses = None;
          schemas =
            [
              ( "AddRepresentationResponse",
                Author.ref Definitions_schemas.Add_representation_response.v );
              ( "AnchoredTextAnswer",
                Author.ref Definitions_schemas.Anchored_text_answer.v );
              ( "AnchoredTextEntries",
                Author.ref Definitions_schemas.Anchored_text_entries.v );
              ( "AnchoredTextEntry",
                Author.ref Definitions_schemas.Anchored_text_entry.v );
              ( "AnchoredTextStamp",
                Author.ref Definitions_schemas.Anchored_text_stamp.v );
              ( "AnchoredTextWrite",
                Author.ref Definitions_schemas.Anchored_text_write.v );
              ( "ArchivistEventsResponse",
                Author.ref Definitions_schemas.Archivist_events_response.v );
              ( "ArchivistHealth",
                Author.ref Definitions_schemas.Archivist_health.v );
              ( "ArchivistStream",
                Author.ref Definitions_schemas.Archivist_stream.v );
              ( "ArchivistStreamName",
                Author.ref Definitions_schemas.Archivist_stream_name.v );
              ( "ArchivistStreamsResponse",
                Author.ref Definitions_schemas.Archivist_streams_response.v );
              ( "CreateResourceResponse",
                Author.ref Definitions_schemas.Create_resource_response.v );
              ("ErrorResponse", Author.ref Definitions_schemas.Error_response.v);
              ( "GetAnnotationsResponse",
                Author.ref Definitions_schemas.Get_annotations_response.v );
              ( "GetResourceResponse",
                Author.ref Definitions_schemas.Get_resource_response.v );
              ( "RepresentationNotFound",
                Author.ref Definitions_schemas.Representation_not_found.v );
              ( "AddedRepresentationRole",
                Author.ref Definitions_schemas.Added_representation_role.v );
              ( "RepresentationFields",
                Author.ref Definitions_schemas.Representation_fields.v );
              ( "AnchoredTextFields",
                Author.ref Definitions_schemas.Anchored_text_fields.v );
              ( "RepresentationUpload",
                Author.ref Definitions_schemas.Representation_upload.v );
              ("PrincipalDid", Author.ref Definitions_schemas.Principal_did.v);
              ("ResourceId", Author.ref Definitions_schemas.Resource_id.v);
              ( "ResourceUpload",
                Author.ref Definitions_schemas.Resource_upload.v );
              ( "StoredEventResponse",
                Author.ref Definitions_schemas.Stored_event_response.v );
              ("TurnId", Author.ref Definitions_schemas.Turn_id.v);
              ("RunId", Author.ref Definitions_schemas.Run_id.v);
              ("MessageUpload", Author.ref Definitions_schemas.Message_upload.v);
              ( "GivenTextUpload",
                Author.ref Definitions_schemas.Given_text_upload.v );
              ( "ConversationRunDetail",
                Author.ref Definitions_schemas.Conversation_run_detail.v );
              ( "ConversationId",
                Author.ref Definitions_schemas.Conversation_id.v );
              ("Conversation", Author.ref Definitions_schemas.Conversation.v);
            ];
        };
    }
