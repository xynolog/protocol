open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Mcp_tools

let v =
  Author.table "mcp" "tools" ~stamp
    {
      comment =
        "The tools `xynolog mcp` serves: a curated set, named by Xynolog's \
         verbs, in the order tools/list gives them. Each tool names the client \
         methods it calls, as definitions/tables/client/surface.ml names them, \
         and its arguments and result by where the spec states them; each SDK \
         carries every tool resolved, its schemas self-contained. An argument \
         is a member of a component (`from` and `member`), required when the \
         component requires it, unless `optional` says why the tool leaves it \
         out; or, by `name` with `required`, a whole component (`schema`), a \
         list of a component or of a member of one (`listOf`), or the tool's \
         own (`own`: the MCP layer's schema, not the spec's). `kb` is the \
         argument added to every tool that calls a client method. A member \
         whose name starts with `_` is the gateway's \
         (protocol/contract/EVENT-BUS.md) and is never an argument. Nor is \
         `instrument` (protocol/contract/ARCHIVIST.md): a tool whose method \
         takes one says it was done with the application that called it, by \
         the `name` and the `version` of the `clientInfo` that application \
         gave, and with `xynolog mcp`, at its own version, for one that gave \
         no name. A result is a whole component (`component`), or an object of \
         members (`members`), each `required` or not and named as an argument \
         is; a tool with no result answers in text alone. `leftOut` is every \
         method of definitions/tables/client/surface.ml no tool calls, with \
         its reason: the compiler holds the tools and it to \
         definitions/tables/client/surface.ml both ways.";
      kb =
        Author.schema
          ~description:
            "The knowledge base the call is for, by the key knowledge_bases \
             gives it: `local:<did-key>`, or `codespace:<owner>/<name>`. It \
             may be left out when exactly one knowledge base is signed in."
          ~type_:[ String ] ();
      tools =
        [
          {
            name = "knowledge_bases";
            title = "Knowledge bases";
            description =
              "The knowledge bases this machine has a sign-in for, each with \
               the key every other tool takes as `kb`. Each says who is signed \
               in when their token named an address, whether that sign-in \
               renews itself, and, for a codespace's, whether its forward to \
               this machine is up.";
            calls = [];
            read_only = Some ();
            destructive = None;
            arguments = [];
            result =
              Some
                (Members
                   {
                     members =
                       [
                         ( "knowledgeBases",
                           Result_own
                             {
                               required = true;
                               own =
                                 Author.schema ~type_:[ Array ]
                                   ~items:
                                     (Author.schema ~type_:[ Object ]
                                        ~properties:
                                          [
                                            ( "kb",
                                              Author.schema
                                                ~description:
                                                  "The key a tool's `kb` names \
                                                   it by: `local:<did-key>` \
                                                   (the knowledge base's \
                                                   did:web domain, \
                                                   `local:example.org-my-kb` \
                                                   for \
                                                   `did:web:example.org:my-kb`), \
                                                   or \
                                                   `codespace:<owner>/<name>`."
                                                ~type_:[ String ] () );
                                            ( "did",
                                              Author.schema
                                                ~description:
                                                  "The knowledge base's \
                                                   did:web, when the launcher \
                                                   recorded it."
                                                ~type_:[ String ] () );
                                            ( "root",
                                              Author.schema
                                                ~description:
                                                  "A local knowledge base's \
                                                   directory."
                                                ~type_:[ String ] () );
                                            ( "repo",
                                              Author.schema
                                                ~description:
                                                  "A codespace knowledge \
                                                   base's repository."
                                                ~type_:[ String ] () );
                                            ( "signedInAs",
                                              Author.schema
                                                ~description:
                                                  "Whom `xynolog login` signed \
                                                   in: the address their token \
                                                   named. Absent when it named \
                                                   none."
                                                ~type_:[ String ] () );
                                            ( "renews",
                                              Author.schema
                                                ~description:
                                                  "Whether the sign-in renews \
                                                   itself. One that does not \
                                                   ends when its access token \
                                                   does."
                                                ~type_:[ Boolean ] () );
                                            ( "forwardUp",
                                              Author.schema
                                                ~description:
                                                  "A codespace knowledge \
                                                   base's: whether its forward \
                                                   to this machine is up. When \
                                                   it is down, `xynolog status \
                                                   --repo <repo>` \
                                                   re-establishes it."
                                                ~type_:[ Boolean ] () );
                                          ]
                                        ~required:[ "kb"; "renews" ]
                                        ~additional_properties:
                                          (Boolean_schema false) ())
                                   ();
                             } );
                       ];
                   });
          };
          {
            name = "match_resources";
            title = "Search resources";
            description =
              "Resources whose text or meaning matches a search, best first, a \
               page at a time: `limit` resources from `offset` on. The \
               answer's `total` says how many match.";
            calls = [ "match.resources" ];
            read_only = Some ();
            destructive = None;
            arguments =
              [
                Argument_member
                  {
                    from = "MatchResourcesRequest";
                    member = "search";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "MatchResourcesRequest";
                    member = "archived";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "MatchResourcesRequest";
                    member = "entityType";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "MatchResourcesRequest";
                    member = "limit";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "MatchResourcesRequest";
                    member = "offset";
                    optional = None;
                  };
              ];
            result = Some (Whole { component = "MatchResourcesResponse" });
          };
          {
            name = "browse_resources";
            title = "List resources";
            description =
              "The knowledge base's resources, newest first, a page at a time: \
               `limit` resources from `offset` on. The answer's `total` says \
               how many there are.";
            calls = [ "browse.resources" ];
            read_only = Some ();
            destructive = None;
            arguments =
              [
                Argument_member
                  {
                    from = "BrowseResourcesRequest";
                    member = "archived";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "BrowseResourcesRequest";
                    member = "entityType";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "BrowseResourcesRequest";
                    member = "limit";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "BrowseResourcesRequest";
                    member = "offset";
                    optional = None;
                  };
              ];
            result = Some (Whole { component = "ListResourcesResponse" });
          };
          {
            name = "browse_resource";
            title = "Read a resource";
            description =
              "A resource's descriptor, and its text when `withText` asks for \
               it.";
            calls = [ "browse.resource"; "browse.resourceContent" ];
            read_only = Some ();
            destructive = None;
            arguments =
              [
                Argument_member
                  {
                    from = "BrowseResourceRequest";
                    member = "resourceId";
                    optional = None;
                  };
                Own
                  {
                    name = "withText";
                    required = false;
                    own =
                      Author.schema
                        ~description:"Also give the resource's text."
                        ~type_:[ Boolean ] ();
                  };
              ];
            result =
              Some
                (Members
                   {
                     members =
                       [
                         ( "resource",
                           Result_component
                             { required = true; schema = "ResourceDescriptor" }
                         );
                         ( "text",
                           Result_own
                             {
                               required = false;
                               own =
                                 Author.schema
                                   ~description:
                                     "The resource's text, when `withText` \
                                      asked for it."
                                   ~type_:[ String ] ();
                             } );
                       ];
                   });
          };
          {
            name = "browse_annotations";
            title = "List a resource's annotations";
            description = "Every annotation on a resource, each in full.";
            calls = [ "browse.annotations" ];
            read_only = Some ();
            destructive = None;
            arguments =
              [
                Component
                  {
                    name = "resourceId";
                    required = true;
                    schema = "ResourceId";
                  };
              ];
            result =
              Some
                (Members
                   {
                     members =
                       [
                         ( "annotations",
                           Result_component_list
                             { required = true; list_of = String "Annotation" }
                         );
                       ];
                   });
          };
          {
            name = "gather_annotation";
            title = "Gather an annotation's context";
            description =
              "The context around one annotation: the passage it marks, what \
               surrounds it, and what it refers to, as a model is given it. \
               `options` says how much of the text around it, and whether the \
               source's and the target's contexts are included; whatever it \
               leaves out takes its default.";
            calls = [ "gather.annotation" ];
            read_only = Some ();
            destructive = None;
            arguments =
              [
                Argument_member
                  {
                    from = "GatherAnnotationRequest";
                    member = "resourceId";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "GatherAnnotationRequest";
                    member = "annotationId";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "GatherAnnotationRequest";
                    member = "options";
                    optional = None;
                  };
              ];
            result = Some (Whole { component = "GatherAnnotationComplete" });
          };
          {
            name = "gather_resource";
            title = "Gather a resource's context";
            description =
              "The context around a whole resource: the resource and what it \
               links to and what cites it, out to `options.depth` links.";
            calls = [ "gather.resource" ];
            read_only = Some ();
            destructive = None;
            arguments =
              [
                Argument_member
                  {
                    from = "GatherResourceRequest";
                    member = "resourceId";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "GatherResourceRequest";
                    member = "options";
                    optional =
                      Some
                        "Left out, the SDK's stated options apply (two links \
                         out, ten resources, their content, no summary: \
                         GatherResourceDefaults).";
                  };
              ];
            result =
              Some
                (Members
                   {
                     members =
                       [
                         ( "context",
                           Result_component
                             { required = true; schema = "GatheredContext" } );
                       ];
                   });
          };
          {
            name = "browse_related";
            title = "A resource's relations";
            description =
              "What a resource links to and is linked from, and the \
               annotations elsewhere that refer to it, newest first, a page at \
               a time: `limit` annotations from `offset` on. The answer's \
               `total` says how many refer to it.";
            calls = [ "browse.resourceGraph"; "gather.referencedBy" ];
            read_only = Some ();
            destructive = None;
            arguments =
              [
                Component
                  {
                    name = "resourceId";
                    required = true;
                    schema = "ResourceId";
                  };
                Argument_member
                  {
                    from = "GatherReferencedByRequest";
                    member = "limit";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "GatherReferencedByRequest";
                    member = "offset";
                    optional = None;
                  };
              ];
            result =
              Some
                (Members
                   {
                     members =
                       [
                         ( "graph",
                           Result_component
                             { required = true; schema = "GetResourceResponse" }
                         );
                         ( "referencedBy",
                           Result_member
                             {
                               from = "GetReferencedByResponse";
                               member = "referencedBy";
                               required = true;
                             } );
                         ( "total",
                           Result_member
                             {
                               from = "GetReferencedByResponse";
                               member = "total";
                               required = true;
                             } );
                         ( "offset",
                           Result_member
                             {
                               from = "GetReferencedByResponse";
                               member = "offset";
                               required = true;
                             } );
                         ( "limit",
                           Result_member
                             {
                               from = "GetReferencedByResponse";
                               member = "limit";
                               required = true;
                             } );
                       ];
                   });
          };
          {
            name = "mark_annotation";
            title = "Annotate a resource";
            description =
              "Create one annotation: a motivation, a target (the resource, \
               and where in it), and its body.";
            calls = [ "mark.annotation" ];
            read_only = None;
            destructive = None;
            arguments =
              [
                Argument_member
                  {
                    from = "CreateAnnotationRequest";
                    member = "motivation";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "CreateAnnotationRequest";
                    member = "target";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "CreateAnnotationRequest";
                    member = "body";
                    optional = None;
                  };
              ];
            result = Some (Whole { component = "MarkCreateOkResponse" });
          };
          {
            name = "mark_delete";
            title = "Delete an annotation";
            description = "Delete one annotation from a resource.";
            calls = [ "mark.delete" ];
            read_only = None;
            destructive = Some ();
            arguments =
              [
                Component
                  {
                    name = "resourceId";
                    required = true;
                    schema = "ResourceId";
                  };
                Argument_member
                  {
                    from = "MarkDeleteCommand";
                    member = "annotationId";
                    optional = None;
                  };
              ];
            result = None;
          };
          {
            name = "mark_archive";
            title = "Archive a resource";
            description =
              "Archive a resource: it leaves the lists that do not ask for \
               archived resources.";
            calls = [ "mark.archive" ];
            read_only = None;
            destructive = Some ();
            arguments =
              [
                Argument_member
                  {
                    from = "MarkArchiveCommand";
                    member = "resourceId";
                    optional = None;
                  };
              ];
            result = None;
          };
          {
            name = "mark_delegate";
            title = "Have the stack annotate a resource";
            description =
              "The stack's worker reads the whole resource and writes the \
               annotations `params` asks for, as a job. The call waits for the \
               job and answers its completion; cancelling the call cancels the \
               job.";
            calls = [ "mark.delegate" ];
            read_only = None;
            destructive = None;
            arguments =
              [
                Component
                  {
                    name = "resourceId";
                    required = true;
                    schema = "ResourceId";
                  };
                Component
                  { name = "params"; required = true; schema = "MarkJobParams" };
              ];
            result = Some (Whole { component = "MarkJobCompleteCommand" });
          };
          {
            name = "match_link_targets";
            title = "Find what a reference could link to";
            description =
              "The resources a reference annotation could link to, scored, \
               grounded in the annotation's gathered context, which `gather` \
               shapes as gather_annotation's `options` does.";
            calls = [ "gather.annotation"; "match.search" ];
            read_only = Some ();
            destructive = None;
            arguments =
              [
                Argument_member
                  {
                    from = "MatchSearchRequest";
                    member = "resourceId";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "MatchSearchRequest";
                    member = "referenceId";
                    optional = None;
                  };
                Component
                  {
                    name = "gather";
                    required = false;
                    schema = "GatherAnnotationOptions";
                  };
                Argument_member
                  {
                    from = "MatchSearchRequest";
                    member = "limit";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "MatchSearchRequest";
                    member = "useSemanticScoring";
                    optional = None;
                  };
              ];
            result = Some (Whole { component = "MatchSearchResult" });
          };
          {
            name = "bind_link";
            title = "Change an annotation's body";
            description =
              "Add, remove or replace items of an annotation's body: how a \
               reference is linked to the resource it names.";
            calls = [ "bind.body" ];
            read_only = None;
            destructive = None;
            arguments =
              [
                Argument_member
                  {
                    from = "BindUpdateBodyCommand";
                    member = "resourceId";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "BindUpdateBodyCommand";
                    member = "annotationId";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "BindUpdateBodyCommand";
                    member = "operations";
                    optional = None;
                  };
              ];
            result = None;
          };
          {
            name = "yield_resource";
            title = "Create a resource";
            description =
              "Create a resource from text the caller gives, in the media type \
               it names.";
            calls = [ "yield.resource" ];
            read_only = None;
            destructive = None;
            arguments =
              [
                Argument_member
                  { from = "ResourceUpload"; member = "name"; optional = None };
                Argument_member
                  { from = "ResourceUpload"; member = "file"; optional = None };
                Argument_member
                  {
                    from = "ResourceUpload";
                    member = "format";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "ResourceUpload";
                    member = "storageUri";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "ResourceUpload";
                    member = "language";
                    optional = None;
                  };
              ];
            result =
              Some
                (Members
                   {
                     members =
                       [
                         ( "resourceId",
                           Result_component
                             { required = true; schema = "ResourceId" } );
                       ];
                   });
          };
          {
            name = "yield_generate";
            title = "Have the stack generate a resource";
            description =
              "Gather an annotation's context, shaped by `gather` as \
               gather_annotation's `options` shapes it, then have the stack's \
               worker generate a resource from it, as a job. The call waits \
               for the job and answers its completion; cancelling the call \
               cancels the job.";
            calls = [ "gather.annotation"; "yield.delegate" ];
            read_only = None;
            destructive = None;
            arguments =
              [
                Argument_member
                  {
                    from = "GatherAnnotationRequest";
                    member = "resourceId";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "GatherAnnotationRequest";
                    member = "annotationId";
                    optional = None;
                  };
                Component
                  {
                    name = "gather";
                    required = false;
                    schema = "GatherAnnotationOptions";
                  };
                Argument_member
                  {
                    from = "GenerationJobRequest";
                    member = "title";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "GenerationJobRequest";
                    member = "storageUri";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "GenerationJobRequest";
                    member = "prompt";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "GenerationJobRequest";
                    member = "entityTypes";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "GenerationJobRequest";
                    member = "language";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "GenerationJobRequest";
                    member = "sourceLanguage";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "GenerationJobRequest";
                    member = "temperature";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "GenerationJobRequest";
                    member = "maxTokens";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "GenerationJobRequest";
                    member = "outputMediaType";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "GenerationJobRequest";
                    member = "task";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "GenerationJobRequest";
                    member = "structure";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "GenerationJobRequest";
                    member = "cite";
                    optional = None;
                  };
              ];
            result = Some (Whole { component = "YieldJobCompleteCommand" });
          };
          {
            name = "browse_vocabulary";
            title = "The vocabulary";
            description = "The knowledge base's entity types and tag schemas.";
            calls = [ "browse.entityTypes"; "browse.tagSchemas" ];
            read_only = Some ();
            destructive = None;
            arguments = [];
            result =
              Some
                (Members
                   {
                     members =
                       [
                         ( "entityTypes",
                           Result_own
                             {
                               required = true;
                               own =
                                 Author.schema ~type_:[ Array ]
                                   ~items:(Author.schema ~type_:[ String ] ())
                                   ();
                             } );
                         ( "tagSchemas",
                           Result_component_list
                             { required = true; list_of = String "TagSchema" }
                         );
                       ];
                   });
          };
          {
            name = "frame_entity_types";
            title = "Add entity types";
            description =
              "Add entity types to the knowledge base's vocabulary. The answer \
               says which were new (`added`), and which the vocabulary had \
               already (`alreadyThere`).";
            calls = [ "frame.addEntityTypes" ];
            read_only = None;
            destructive = None;
            arguments =
              [
                Component_list
                  {
                    name = "entityTypes";
                    required = true;
                    list_of =
                      Object
                        { from = "FrameAddEntityTypeCommand"; member = "tag" };
                  };
              ];
            result =
              Some
                (Members
                   {
                     members =
                       [
                         ( "added",
                           Result_component_list
                             {
                               required = true;
                               list_of =
                                 Object
                                   {
                                     from = "FrameAddEntityTypeCommand";
                                     member = "tag";
                                   };
                             } );
                         ( "alreadyThere",
                           Result_component_list
                             {
                               required = true;
                               list_of =
                                 Object
                                   {
                                     from = "FrameAddEntityTypeCommand";
                                     member = "tag";
                                   };
                             } );
                       ];
                   });
          };
          {
            name = "frame_tag_schema";
            title = "Add a tag schema";
            description =
              "Add a tag schema, its categories with it, to the knowledge \
               base's vocabulary, in place of the one with its id. The \
               answer's `changed` is false when the vocabulary had an equal \
               one already.";
            calls = [ "frame.addTagSchema" ];
            read_only = None;
            destructive = None;
            arguments =
              [
                Argument_member
                  {
                    from = "FrameAddTagSchemaCommand";
                    member = "schema";
                    optional = None;
                  };
              ];
            result = Some (Whole { component = "FrameAddOkResponse" });
          };
          {
            name = "job_status";
            title = "A job's status";
            description =
              "Where a job stands, as an MCP task would say it: working (with \
               its last progress), completed (with its result), or cancelled. \
               A job that failed answers as an error with the worker's words. \
               A job that is not the caller's, or that the queue no longer \
               keeps, is unknown.";
            calls = [ "job.status"; "auth.me" ];
            read_only = Some ();
            destructive = None;
            arguments =
              [
                Argument_member
                  {
                    from = "JobStatusRequest";
                    member = "jobId";
                    optional = None;
                  };
              ];
            result =
              Some
                (Members
                   {
                     members =
                       [
                         ( "jobId",
                           Result_component
                             { required = true; schema = "JobId" } );
                         ( "status",
                           Result_own
                             {
                               required = true;
                               own =
                                 Author.schema ~type_:[ String ]
                                   ~enum:
                                     [
                                       String_literal "working";
                                       String_literal "completed";
                                       String_literal "cancelled";
                                     ]
                                   ();
                             } );
                         ( "statusMessage",
                           Result_own
                             {
                               required = false;
                               own =
                                 Author.schema
                                   ~description:"The job's last progress."
                                   ~type_:[ String ] ();
                             } );
                         ( "result",
                           Result_component
                             { required = false; schema = "JobStoredResult" } );
                       ];
                   });
          };
          {
            name = "job_cancel";
            title = "Cancel a job";
            description =
              "Ask the queue to cancel a job: a pending one at once, a running \
               one when its worker stops. `cancelled` is whether the queue \
               accepted the ask, not whether the work stopped.";
            calls = [ "job.status"; "auth.me"; "job.cancel" ];
            read_only = None;
            destructive = None;
            arguments =
              [
                Argument_member
                  {
                    from = "JobCancelRequest";
                    member = "jobId";
                    optional = None;
                  };
              ];
            result =
              Some
                (Members
                   {
                     members =
                       [
                         ( "cancelled",
                           Result_own
                             {
                               required = true;
                               own = Author.schema ~type_:[ Boolean ] ();
                             } );
                       ];
                   });
          };
          {
            name = "beckon_attention";
            title = "Draw a person's attention";
            description =
              "Draw the attention of whoever is watching the knowledge base in \
               a Browser to a resource, or to one annotation on it. A beckon \
               at an annotation scrolls to it, and a Browser showing another \
               resource ignores it. A beckon at a resource alone brings that \
               resource forward, opened if it is not open, at its top. Answers \
               how many Browsers it reached, when the gateway counted them.";
            calls = [ "beckon.attention" ];
            read_only = None;
            destructive = None;
            arguments =
              [
                Argument_member
                  {
                    from = "BeckonFocusEvent";
                    member = "annotationId";
                    optional = None;
                  };
                Argument_member
                  {
                    from = "BeckonFocusEvent";
                    member = "resourceId";
                    optional = None;
                  };
              ];
            result =
              Some
                (Members
                   {
                     members =
                       [
                         ( "reached",
                           Result_own
                             {
                               required = false;
                               own =
                                 Author.schema
                                   ~description:
                                     "How many Browsers the beckon reached; \
                                      absent when the gateway kept no count."
                                   ~type_:[ Integer ] ~minimum:0.
                                   ~maximum:9007199254740991. ();
                             } );
                       ];
                   });
          };
        ];
      left_out =
        [
          ( "browse.annotation",
            "browse_annotations gives every annotation on a resource in full."
          );
          ("browse.conversations", "Not yet asked for.");
          ("browse.conversation", "Not yet asked for.");
          ("browse.conversationRun", "Not yet asked for.");
          ("browse.engines", "Not yet asked for.");
          ("browse.events", "Not yet asked for.");
          ("browse.resourceAnchoredText", "Not yet asked for.");
          ("browse.resourceRepresentation", "Not yet asked for.");
          ("browse.resourceRepresentationStream", "Not yet asked for.");
          ("browse.resourceEvents", "Not yet asked for.");
          ("browse.annotationHistory", "Not yet asked for.");
          ("browse.files", "Not yet asked for.");
          ( "browse.kb",
            "Not yet asked for: knowledge_bases states what the launcher \
             recorded, and asks no knowledge base." );
          ( "browse.click",
            "A signal: published on the client's own bus and nowhere else, an \
             application's own state." );
          ( "browse.openResource",
            "A signal: published on the client's own bus and nowhere else, an \
             application's own state." );
          ( "browse.resourceViewed",
            "A signal: tells the others that a person viewed a resource, which \
             an agent is not doing." );
          ( "frame.addEntityType",
            "frame_entity_types adds one entity type as it adds several." );
          ("mark.unarchive", "Not yet asked for.");
          ("mark.updateEntityTypes", "Not yet asked for.");
          ( "mark.nameConversation",
            "The application a conversation is held in records it, not the \
             model it asks." );
          ( "mark.request",
            "A signal: published on the client's own bus and nowhere else, an \
             application's own state." );
          ( "mark.submit",
            "A signal: published on the client's own bus and nowhere else, an \
             application's own state." );
          ( "mark.reportDeleteError",
            "A signal: published on the client's own bus and nowhere else, an \
             application's own state." );
          ( "bind.initiate",
            "A signal: published on the client's own bus and nowhere else, an \
             application's own state." );
          ( "bind.reportBodyError",
            "A signal: published on the client's own bus and nowhere else, an \
             application's own state." );
          ( "match.requestSearch",
            "A signal: published on the client's own bus and nowhere else, an \
             application's own state." );
          ("yield.representation", "Not yet asked for.");
          ("yield.anchoredText", "Not yet asked for.");
          ("yield.delegateAnchoredText", "Not yet asked for.");
          ( "yield.message",
            "The application a conversation is held in records it, not the \
             model it asks." );
          ( "yield.turn",
            "The application a conversation is held in records it, not the \
             model it asks." );
          ( "yield.givenText",
            "The application a conversation is held in records it, not the \
             model it asks." );
          ("yield.cloneToken", "The Browser's clone flow.");
          ("yield.fromToken", "The Browser's clone flow.");
          ("yield.createFromToken", "The Browser's clone flow.");
          ( "yield.clone",
            "A signal: published on the client's own bus and nowhere else, an \
             application's own state." );
          ("beckon.click", "Drives a person's Browser.");
          ("beckon.openResource", "Drives a person's Browser.");
          ("beckon.sparkleAll", "Drives a person's Browser.");
          ( "beckon.hover",
            "A signal: published on the client's own bus and nowhere else, an \
             application's own state." );
          ( "beckon.sparkle",
            "A signal: published on the client's own bus and nowhere else, an \
             application's own state." );
          ( "job.queued",
            "Events a follower reads: a delegating tool follows them itself." );
          ( "job.progress",
            "Events a follower reads: a delegating tool follows them itself." );
          ( "job.complete",
            "Events a follower reads: a delegating tool follows them itself." );
          ( "job.fail",
            "Events a follower reads: a delegating tool follows them itself." );
          ( "job.conclude",
            "Events a follower reads: a delegating tool follows them itself." );
          ( "job.announce",
            "Each change of every job, as it happens: a tool answers once." );
          ("job.list", "Not yet asked for.");
          ( "job.pollUntilComplete",
            "A delegating tool follows its job, and job_status reads one once."
          );
          ( "job.claim",
            "A worker's: a claim hands out a held job, whose lease assumes a \
             process that keeps reporting in, not a conversation. A worker \
             stays an SDK program." );
          ( "conversation.startRun",
            "The application a conversation is held in records it, not the \
             model it asks." );
          ( "conversation.callTools",
            "The application a conversation is held in records it, not the \
             model it asks." );
          ( "conversation.returnTool",
            "The application a conversation is held in records it, not the \
             model it asks." );
          ( "conversation.endRun",
            "The application a conversation is held in records it, not the \
             model it asks." );
          ("auth.mediaToken", "Plumbing an agent has no task for.");
          ( "auth.protectedResourceMetadata",
            "Plumbing an agent has no task for." );
          ("system.healthCheck", "Plumbing an agent has no task for.");
          ("system.status", "Not yet asked for.");
        ];
    }
