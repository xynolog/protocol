open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Steward_id_cases

let v =
  Author.table "steward" "id-cases" ~stamp
    {
      comment =
        "The id of a job a rule asks for, as every Steward must derive it \
         (STEWARD.md § The id of a job). It is not made at random: it is \
         worked out from what is asked for, so the same thing asked for twice \
         meets in the queue, and the record of a resource still says how the \
         job ended once the queue has let go of it. THE RULE. Write four \
         lines: the rule's name, the resource's id, the checksum of the \
         display's bytes, and the number in decimal digits, 1 for the first \
         time. Put one U+000A between each two, and none after the last. The \
         id is `job-` and the first 32 of the 64 lowercase hexadecimal digits \
         of the SHA-256 of that text's UTF-8 bytes. The id of a job somebody \
         asks for is definitions/tables/jobs/id_cases.ml's. The Steward runs \
         every case, and fails on a difference.";
      cases =
        [
          {
            why =
              "the first job a rule asks for, for a text of a resource's bytes";
            rule = "resource-text";
            resource_id = "res-1";
            checksum =
              "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef";
            number = 1;
            id = "job-87ea1ea3f001db981c2c4ea984ad2ad0";
          };
          {
            why = "the same thing asked for a second time";
            rule = "resource-text";
            resource_id = "res-1";
            checksum =
              "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef";
            number = 2;
            id = "job-946003dd98604d66de6487aebb2a8f0e";
          };
          {
            why = "a number of two digits, written as they are";
            rule = "resource-text";
            resource_id = "res-1";
            checksum =
              "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef";
            number = 12;
            id = "job-5199463d6fb0b0ed95c61e899eca71d6";
          };
          {
            why = "the same resource with other bytes";
            rule = "resource-text";
            resource_id = "res-1";
            checksum =
              "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855";
            number = 1;
            id = "job-6497e8857cc7f01a19709d0b514d52f3";
          };
          {
            why =
              "another resource with the same bytes, of an id made at random";
            rule = "resource-text";
            resource_id = "0b6f4a9d1c2e4f7a8b3d5e6f70819203";
            checksum =
              "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef";
            number = 1;
            id = "job-7b795df0f875205747dc089a7518b3bc";
          };
          {
            why =
              "the same thing asked for by another rule, the one of \
               definitions/tables/steward/rule_cases.ml";
            rule = "archived-text";
            resource_id = "res-1";
            checksum =
              "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef";
            number = 1;
            id = "job-dafa84d0ba72132c2dddf347b43921ea";
          };
        ];
    }
