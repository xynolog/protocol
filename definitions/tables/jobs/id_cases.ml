open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Jobs_id_cases

let v =
  Author.table "jobs" "id-cases" ~stamp
    {
      comment =
        "The id of a job somebody asks for with a `job:create`, as every \
         dispatcher must derive it (JOBS.md § job:create). It is worked out \
         from who asks, what the job is about and the key their client made \
         for the ask, so an ask that is sent twice is one job, and nobody can \
         ask under the id of somebody else's. THE RULE. Write three lines: the \
         asker's DID, the resource's id, and the key. Put one U+000A between \
         each two, and none after the last. The id is `job-` and the first 32 \
         of the 64 lowercase hexadecimal digits of the SHA-256 of that text's \
         UTF-8 bytes. A job a rule asks for has the id of \
         definitions/tables/steward/id_cases.ml, which is made of four lines, \
         so no two of the two kinds meet. The dispatcher runs every case, and \
         fails on a difference.";
      cases =
        [
          {
            why = "somebody asks for a job";
            requester = "did:web:example.org:users:ada%40example.org";
            resource_id = "res-1";
            key = "3c1f0a5e-7b2d-4c86-9e14-5a0b6d7f8c21";
            id = "job-9ca374a07f986a2f333d4b4b14500939";
          };
          {
            why =
              "the same person asks for another on the same resource, with a \
               key of its own";
            requester = "did:web:example.org:users:ada%40example.org";
            resource_id = "res-1";
            key = "b7e0d9c4-1a35-4f62-8d70-2c9e4b6a1f58";
            id = "job-4a248aded6f595ed88e3c193987494cf";
          };
          {
            why = "the same key on another resource";
            requester = "did:web:example.org:users:ada%40example.org";
            resource_id = "0b6f4a9d1c2e4f7a8b3d5e6f70819203";
            key = "3c1f0a5e-7b2d-4c86-9e14-5a0b6d7f8c21";
            id = "job-29423b6e34b77a53a49dbe5d2c7e3a12";
          };
          {
            why = "the same key from somebody else";
            requester = "did:web:example.org:users:grace%40example.org";
            resource_id = "res-1";
            key = "3c1f0a5e-7b2d-4c86-9e14-5a0b6d7f8c21";
            id = "job-6605827bb9f1fa789f70e728f24f335e";
          };
        ];
    }
