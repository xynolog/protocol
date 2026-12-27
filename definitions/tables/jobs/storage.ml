open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Jobs_storage

let v =
  Author.table "jobs" "storage" ~stamp
    {
      comment =
        "Where the job queue keeps its state on the broker: the names and \
         subjects every implementation of the queue must use, so that work \
         queued by one survives a switch to another. The queue is JetStream. A \
         job is published once, when it is created, on \
         `<subjectRoot>.<jobType>` into the work-queue stream `stream.name`, \
         which captures every subject under the root; the durable consumer \
         `consumer.durableName` delivers each message to the dispatcher that \
         holds it as the job's lease. The job itself lives in the KV bucket \
         `bucket.name`, one JobRecord per job keyed by the job's id, and every \
         change to a record is a compare-and-swap on its revision. What each \
         account said last of its workers lives in the KV bucket \
         `workers.name`, one JobWorkersRecord per account, keyed by the \
         SHA-256 of its DID's UTF-8 bytes in lowercase hex, which a DID \
         itself, with its colons, cannot be. The stream is a work queue; the \
         consumer acknowledges explicitly, delivers from the start, and never \
         gives a message up on its own count (the queue decides retries), nor \
         holds one back for want of an acknowledgement, since each waiting job \
         is a message the dispatcher has not acknowledged; each bucket keeps \
         one revision per key. The dispatcher creates the stream, the consumer \
         and the buckets when they are missing, and at each start changes a \
         consumer that is not as it would have made it. The stream and the \
         buckets it never updates, so a changed setting of either takes effect \
         only on a broker that has not seen it.";
      stream = { name = "JOBS"; subject_root = "jobs" };
      consumer = { durable_name = "dispatcher-leases"; max_ack_pending = -1 };
      bucket = { name = "jobs"; record = "JobRecord" };
      workers = { name = "workers"; record = "JobWorkersRecord" };
    }
