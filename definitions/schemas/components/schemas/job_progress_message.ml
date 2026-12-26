open Xynolog_protocol_schema

let v =
  Author.component "JobProgressMessage"
    (Author.schema
       ~description:
         "What a running job is doing right now, as a code plus typed params — \
          never a prose sentence. The producer reports what happened; each \
          client renders it in the user's language (react-ui from its \
          translations, the Go launcher from its English map). One named \
          schema per code, discriminated on `code`, so generated clients get \
          typed variants and copy-map completeness is statically checkable. \
          The vocabulary is every report Xynolog's worker makes \
          (contract/WORKER-SERVICE.md, D16 to D19, Y8 and W11); extending it \
          means adding a named variant here and copy in every client, gated by \
          the locale-completeness check."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Job_progress_loading.v) ();
           Author.schema ~ref_:(Author.ref Job_progress_analyzing.v) ();
           Author.schema ~ref_:(Author.ref Job_progress_analyzing_tags.v) ();
           Author.schema
             ~ref_:(Author.ref Job_progress_generating_resource.v)
             ();
           Author.schema ~ref_:(Author.ref Job_progress_creating_resource.v) ();
           Author.schema ~ref_:(Author.ref Job_progress_complete_generated.v) ();
           Author.schema ~ref_:(Author.ref Job_progress_detecting_entities.v) ();
           Author.schema
             ~ref_:(Author.ref Job_progress_creating_annotations.v)
             ();
           Author.schema
             ~ref_:(Author.ref Job_progress_creating_tag_annotations.v)
             ();
           Author.schema ~ref_:(Author.ref Job_progress_complete_created.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [
                ("loading", Job_progress_loading.v);
                ("analyzing", Job_progress_analyzing.v);
                ("analyzing-tags", Job_progress_analyzing_tags.v);
                ("generating-resource", Job_progress_generating_resource.v);
                ("creating-resource", Job_progress_creating_resource.v);
                ("complete-generated", Job_progress_complete_generated.v);
                ("detecting-entities", Job_progress_detecting_entities.v);
                ("creating-annotations", Job_progress_creating_annotations.v);
                ( "creating-tag-annotations",
                  Job_progress_creating_tag_annotations.v );
                ("complete-created", Job_progress_complete_created.v);
              ]
            "code")
       ())
